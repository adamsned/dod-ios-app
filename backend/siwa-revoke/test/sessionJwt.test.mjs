// Guards the Worker session JWT (HS256) and the owner allowlist (DUT-861 / DUT-2401).
//   node --test backend/siwa-revoke/test/sessionJwt.test.mjs
//
// Like the sibling tests, this replicates the code in src/ownerSession.ts verbatim.
import assert from "node:assert/strict"
import { test } from "node:test"

// --- verbatim copy of src/ownerSession.ts (types stripped) ----------------
function b64urlToBytes(s) {
  const pad = "=".repeat((4 - (s.length % 4)) % 4)
  const bin = atob(s.replace(/-/g, "+").replace(/_/g, "/") + pad)
  return Uint8Array.from(bin, (c) => c.charCodeAt(0))
}

const SESSION_TTL_SECONDS = 7 * 24 * 3600

const hmacKey = (secret, usages) =>
  crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    usages
  )

function b64urlEncode(bytes) {
  let bin = ""
  for (const b of bytes) bin += String.fromCharCode(b)
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "")
}

function isOwnerSub(sub, allowlist) {
  if (!allowlist) return false
  return allowlist
    .split(",")
    .map((s) => s.trim())
    .filter((s) => s.length > 0)
    .includes(sub)
}

async function mintSessionJwt(secret, sub, isOwner, nowSeconds) {
  const enc = new TextEncoder()
  const exp = nowSeconds + SESSION_TTL_SECONDS
  const head = b64urlEncode(enc.encode(JSON.stringify({ alg: "HS256", typ: "JWT" })))
  const body = b64urlEncode(enc.encode(JSON.stringify({ sub, isOwner, exp })))
  const sig = await crypto.subtle.sign("HMAC", await hmacKey(secret, ["sign"]), enc.encode(`${head}.${body}`))
  return { token: `${head}.${body}.${b64urlEncode(new Uint8Array(sig))}`, exp }
}

async function verifySessionJwt(secret, token, nowSeconds, graceSeconds = 0) {
  const parts = token.split(".")
  if (parts.length !== 3) return null
  try {
    const ok = await crypto.subtle.verify(
      "HMAC",
      await hmacKey(secret, ["verify"]),
      b64urlToBytes(parts[2]),
      new TextEncoder().encode(`${parts[0]}.${parts[1]}`)
    )
    if (!ok) return null
    const c = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[1])))
    if (typeof c.sub !== "string" || typeof c.isOwner !== "boolean") return null
    if (typeof c.exp !== "number" || c.exp + graceSeconds <= nowSeconds) return null
    return { sub: c.sub, isOwner: c.isOwner, exp: c.exp }
  } catch {
    return null
  }
}
// -------------------------------------------------------------------------

const SECRET = "test-secret"
const NOW = 1_800_000_000

test("a minted token verifies with the same sub and isOwner", async () => {
  const { token, exp } = await mintSessionJwt(SECRET, "user-1", false, NOW)
  assert.deepEqual(await verifySessionJwt(SECRET, token, NOW), { sub: "user-1", isOwner: false, exp })
})

test("a token verified with a different secret is rejected", async () => {
  const { token } = await mintSessionJwt(SECRET, "user-1", true, NOW)
  assert.equal(await verifySessionJwt("other-secret", token, NOW), null)
})

test("a tampered payload (isOwner flipped to true) is rejected", async () => {
  const { token, exp } = await mintSessionJwt(SECRET, "user-1", false, NOW)
  const [head, , sig] = token.split(".")
  const forged = b64urlEncode(new TextEncoder().encode(JSON.stringify({ sub: "user-1", isOwner: true, exp })))
  assert.equal(await verifySessionJwt(SECRET, `${head}.${forged}.${sig}`, NOW), null)
})

test("an expired token is rejected unless graceSeconds covers it", async () => {
  const { token } = await mintSessionJwt(SECRET, "user-1", true, NOW)
  const later = NOW + SESSION_TTL_SECONDS + 60
  assert.equal(await verifySessionJwt(SECRET, token, later), null)
  const claims = await verifySessionJwt(SECRET, token, later, 3600)
  assert.equal(claims?.sub, "user-1")
  assert.equal(claims?.isOwner, true)
})

test("isOwnerSub matches a trimmed allowlist entry", () => {
  assert.equal(isOwnerSub("a", "a, b"), true)
})

test("isOwnerSub rejects unlisted subs and empty allowlists", () => {
  assert.equal(isOwnerSub("c", "a,b"), false)
  assert.equal(isOwnerSub("a", ""), false)
  assert.equal(isOwnerSub("a", undefined), false)
})
