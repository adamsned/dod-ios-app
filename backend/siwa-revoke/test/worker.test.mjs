// Runs the shipped Worker itself (src/*.ts, types stripped by Node) with Apple's
// endpoints stubbed; the sibling suites only test copies of this code.
//   node --test backend/siwa-revoke/test/worker.test.mjs
import assert from "node:assert/strict"
import { afterEach, beforeEach, mock, test } from "node:test"
import worker from "../src/index.ts"
import {
  APPLE_ISSUER, SESSION_TTL_SECONDS, isOwnerSub, mintSessionJwt, verifyAppleIdentityToken, verifySessionJwt,
} from "../src/ownerSession.ts"

const b64url = (v) => Buffer.from(v).toString("base64url")
const enc = (o) => b64url(JSON.stringify(o))
const fromB64 = (s) => JSON.parse(Buffer.from(s, "base64url"))

const ec = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"])
const pem = `-----BEGIN PRIVATE KEY-----\n${Buffer.from(await crypto.subtle.exportKey("pkcs8", ec.privateKey))
  .toString("base64")}\n-----END PRIVATE KEY-----\n`
const env = {
  APPLE_KEY_ID: "KEY1234567", APPLE_TEAM_ID: "TEAM123456", APPLE_CLIENT_ID: "com.example.app",
  APPLE_PRIVATE_KEY: pem, APP_SHARED_SECRET: "shared-secret",
}

let replies, calls, logged
beforeEach(() => {
  replies = []
  calls = []
  logged = mock.method(console, "error", () => {})
  mock.method(globalThis, "fetch", async (url, init) => {
    calls.push({ url, init, form: Object.fromEntries(new URLSearchParams(init.body)) })
    const r = replies.shift()
    assert.ok(r !== undefined, "unexpected call to Apple")
    if (r === "throw") throw new DOMException("timed out", "TimeoutError")
    return r
  })
})
afterEach(() => mock.restoreAll())

const reply = (status, body = "") => new Response(typeof body === "string" ? body : JSON.stringify(body), { status })

async function call(path, body, { key = "shared-secret", method = "POST", e = env } = {}) {
  const headers = key === null ? {} : { "X-DOD-App-Key": key }
  const init = { method, headers }
  if (method === "POST") init.body = typeof body === "string" ? body : JSON.stringify(body ?? {})
  const res = await worker.fetch(new Request(`https://worker.test${path}`, init), e)
  return { status: res.status, body: await res.json() }
}

test("non-POST is refused before anything else", async () => {
  assert.deepEqual(await call("/revoke", null, { method: "GET" }), { status: 405, body: { error: "method_not_allowed" } })
})

test("a missing or wrong app key is refused without calling Apple", async () => {
  for (const key of [null, "shared-secreT", ""]) {
    assert.deepEqual(await call("/revoke", { refreshToken: "t" }, { key }), { status: 401, body: { error: "unauthorized" } })
  }
  assert.equal(calls.length, 0)
})

test("unknown path is 404", async () => {
  assert.deepEqual(await call("/nope"), { status: 404, body: { error: "not_found" } })
})

test("a bad private key yields a generic 500 and logs the detail server-side", async () => {
  const res = await call("/revoke", { refreshToken: "t" }, { e: { ...env, APPLE_PRIVATE_KEY: "!!not-a-key!!" } })
  assert.deepEqual(res, { status: 500, body: { error: "server_error" } })
  assert.equal(logged.mock.callCount(), 1)
  assert.equal(calls.length, 0)
})

test("exchange and revoke require their field, including on a non-JSON body", async () => {
  assert.deepEqual(await call("/exchange", "not json"), { status: 400, body: { error: "missing_code" } })
  assert.deepEqual(await call("/revoke", "not json"), { status: 400, body: { error: "missing_refresh_token" } })
  assert.equal(calls.length, 0)
})

test("exchange sends a verifiable client_secret and returns the refresh token", async () => {
  replies = [reply(200, { refresh_token: "refresh-1" })]
  assert.deepEqual(await call("/exchange", { code: "abc" }), { status: 200, body: { refreshToken: "refresh-1" } })
  const { url, init, form } = calls[0]
  assert.equal(url, "https://appleid.apple.com/auth/token")
  assert.equal(init.method, "POST")
  assert.ok(init.signal instanceof AbortSignal, "Apple calls carry a timeout")
  assert.equal(form.code, "abc")
  assert.equal(form.grant_type, "authorization_code")
  assert.equal(form.client_id, env.APPLE_CLIENT_ID)
  const [h, p, s] = form.client_secret.split(".")
  assert.deepEqual(fromB64(h), { alg: "ES256", kid: env.APPLE_KEY_ID, typ: "JWT" })
  const claims = fromB64(p)
  assert.equal(claims.iss, env.APPLE_TEAM_ID)
  assert.equal(claims.sub, env.APPLE_CLIENT_ID)
  assert.equal(claims.aud, "https://appleid.apple.com")
  assert.equal(claims.exp - claims.iat, 300)
  assert.ok(await crypto.subtle.verify({ name: "ECDSA", hash: "SHA-256" }, ec.publicKey,
    Buffer.from(s, "base64url"), new TextEncoder().encode(`${h}.${p}`)))
})

test("exchange reports Apple's error, a missing token, or a non-JSON reply as 502", async () => {
  replies = [reply(400, { error: "invalid_grant" }), reply(200, {}), reply(500, "<html>")]
  assert.deepEqual(await call("/exchange", { code: "a" }), { status: 502, body: { error: "exchange_failed", apple: "invalid_grant" } })
  assert.deepEqual(await call("/exchange", { code: "a" }), { status: 502, body: { error: "exchange_failed", apple: null } })
  assert.deepEqual(await call("/exchange", { code: "a" }), { status: 502, body: { error: "exchange_failed", apple: null } })
  assert.equal(calls.length, 3, "a one-time code is never retried")
})

test("an exchange timeout is a single-shot 504", async () => {
  replies = ["throw"]
  assert.deepEqual(await call("/exchange", { code: "a" }), { status: 504, body: { error: "upstream_timeout" } })
  assert.equal(calls.length, 1)
})

const REVOKED = { status: 200, body: { revoked: true } }
const cases = [
  ["first-try success", [200], REVOKED, 1],
  ["5xx then success", [503, 200], REVOKED, 2],
  ["timeout then success", ["throw", 200], REVOKED, 2],
  ["4xx is permanent", [400], { status: 502, body: { revoked: false, appleStatus: 400 } }, 1],
  ["persistent 5xx", [500, 503], { status: 502, body: { revoked: false, appleStatus: 503 } }, 2],
  ["timeout then 5xx stops at two calls", ["throw", 503], { status: 502, body: { revoked: false, appleStatus: 503 } }, 2],
  ["two timeouts", ["throw", "throw"], { status: 504, body: { error: "upstream_timeout" } }, 2],
  ["5xx then timeout", [500, "throw"], { status: 504, body: { error: "upstream_timeout" } }, 2],
]
for (const [name, script, expected, count] of cases) {
  test(`revoke: ${name}`, async () => {
    replies = script.map((s) => (s === "throw" ? s : reply(s)))
    assert.deepEqual(await call("/revoke", { refreshToken: "rt" }), expected)
    assert.equal(calls.length, count)
    for (const c of calls) {
      assert.equal(c.url, "https://appleid.apple.com/auth/revoke")
      assert.equal(c.form.token, "rt")
      assert.equal(c.form.token_type_hint, "refresh_token")
    }
  })
}

const rsa = await crypto.subtle.generateKey(
  { name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" },
  true, ["sign", "verify"])
const { n, e } = await crypto.subtle.exportKey("jwk", rsa.publicKey)
const jwks = [{ kid: "k1", kty: "RSA", n, e }]
const NOW = 1_800_000_000
const good = { iss: APPLE_ISSUER, aud: "aud", exp: NOW + 600, sub: "001.abc" }

async function idToken(payload, header = { alg: "RS256", kid: "k1" }) {
  const input = `${enc(header)}.${enc(payload)}`
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", rsa.privateKey, new TextEncoder().encode(input))
  return `${input}.${b64url(new Uint8Array(sig))}`
}

test("identity token: only a signed, unexpired, on-audience Apple token yields a sub", async () => {
  const check = (t) => verifyAppleIdentityToken(t, jwks, "aud", NOW)
  assert.equal(await check(await idToken(good)), "001.abc")
  const [h, , s] = (await idToken(good)).split(".")
  const bad = [
    "a.b",
    "%%%.b.c",
    `${h}.${enc({ ...good, sub: "attacker" })}.${s}`,
    await idToken(good, { alg: "none", kid: "k1" }),
    await idToken(good, { alg: "RS256", kid: "other" }),
    await idToken({ ...good, iss: "https://evil" }),
    await idToken({ ...good, aud: "other" }),
    await idToken({ ...good, exp: NOW }),
    await idToken({ ...good, exp: undefined }),
    await idToken({ ...good, sub: "" }),
    await idToken({ ...good, sub: 7 }),
  ]
  for (const token of bad) assert.equal(await check(token), null, token.slice(0, 40))
})

test("session token: round-trips, expires, honours grace and rejects forgeries", async () => {
  const { token, exp } = await mintSessionJwt("s", "u1", false, NOW)
  assert.equal(exp, NOW + SESSION_TTL_SECONDS)
  assert.deepEqual(await verifySessionJwt("s", token, NOW), { sub: "u1", isOwner: false, exp })
  assert.equal(await verifySessionJwt("s", token, exp), null)
  assert.equal((await verifySessionJwt("s", token, exp, 60)).sub, "u1")
  assert.equal(await verifySessionJwt("other", token, NOW), null)
  assert.equal(await verifySessionJwt("s", "a.b", NOW), null)
  assert.equal(await verifySessionJwt("s", "a.b.%%%", NOW), null)
  const [h, , sig] = token.split(".")
  assert.equal(await verifySessionJwt("s", `${h}.${enc({ sub: "u1", isOwner: true, exp })}.${sig}`, NOW), null)
  for (const claims of [{ sub: 1, isOwner: true, exp }, { sub: "u", isOwner: "yes", exp }, { sub: "u", isOwner: true }]) {
    const input = `${h}.${enc(claims)}`
    const key = await crypto.subtle.importKey("raw", new TextEncoder().encode("s"), { name: "HMAC", hash: "SHA-256" }, false, ["sign"])
    const mac = b64url(new Uint8Array(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(input))))
    assert.equal(await verifySessionJwt("s", `${input}.${mac}`, NOW), null)
  }
})

test("owner allowlist is exact, trimmed, and empty means nobody", () => {
  assert.equal(isOwnerSub("b", " a , b ,"), true)
  assert.equal(isOwnerSub("", "a,,b"), false)
  assert.equal(isOwnerSub("c", "a,b"), false)
  assert.equal(isOwnerSub("a", undefined), false)
})
