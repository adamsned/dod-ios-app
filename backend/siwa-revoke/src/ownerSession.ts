// Owner session helpers (DUT-861). Pure + stateless; index.ts wires them in.
export interface AppleJwk {
  kid: string
  kty: string
  n: string
  e: string
}

export const APPLE_ISSUER = "https://appleid.apple.com"

export function b64urlToBytes(s: string): Uint8Array {
  const pad = "=".repeat((4 - (s.length % 4)) % 4)
  const bin = atob(s.replace(/-/g, "+").replace(/_/g, "/") + pad)
  return Uint8Array.from(bin, (c) => c.charCodeAt(0))
}

// Returns the VERIFIED `sub`, or null for anything forged/expired/wrong-audience.
// Never trusts a client-asserted sub: the sub comes only from a signature-valid token.
export async function verifyAppleIdentityToken(
  token: string,
  jwks: AppleJwk[],
  audience: string,
  nowSeconds: number
): Promise<string | null> {
  const parts = token.split(".")
  if (parts.length !== 3) return null
  try {
    const dec = new TextDecoder()
    const header = JSON.parse(dec.decode(b64urlToBytes(parts[0])))
    if (header.alg !== "RS256") return null
    const jwk = jwks.find((k) => k.kid === header.kid)
    if (!jwk) return null
    const key = await crypto.subtle.importKey(
      "jwk",
      { kty: "RSA", n: jwk.n, e: jwk.e, alg: "RS256", ext: true },
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
      false,
      ["verify"]
    )
    const ok = await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      key,
      b64urlToBytes(parts[2]),
      new TextEncoder().encode(`${parts[0]}.${parts[1]}`)
    )
    if (!ok) return null
    const payload = JSON.parse(dec.decode(b64urlToBytes(parts[1])))
    if (payload.iss !== APPLE_ISSUER) return null
    if (payload.aud !== audience) return null
    if (typeof payload.exp !== "number" || payload.exp <= nowSeconds) return null
    if (typeof payload.sub !== "string" || payload.sub.length === 0) return null
    return payload.sub
  } catch {
    return null
  }
}

export interface SessionClaims {
  sub: string
  isOwner: boolean
  exp: number
}

export const SESSION_TTL_SECONDS = 7 * 24 * 3600
export const REFRESH_GRACE_SECONDS = 30 * 24 * 3600

const hmacKey = (secret: string, usages: KeyUsage[]) =>
  crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    usages
  )

function b64urlEncode(bytes: Uint8Array): string {
  let bin = ""
  for (const b of bytes) bin += String.fromCharCode(b)
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "")
}

// Comma-separated allowlist (the OWNER_SUBS Worker secret). Empty => nobody.
export function isOwnerSub(sub: string, allowlist: string | undefined): boolean {
  if (!allowlist) return false
  return allowlist
    .split(",")
    .map((s) => s.trim())
    .filter((s) => s.length > 0)
    .includes(sub)
}

export async function mintSessionJwt(
  secret: string,
  sub: string,
  isOwner: boolean,
  nowSeconds: number
): Promise<{ token: string; exp: number }> {
  const enc = new TextEncoder()
  const exp = nowSeconds + SESSION_TTL_SECONDS
  const head = b64urlEncode(enc.encode(JSON.stringify({ alg: "HS256", typ: "JWT" })))
  const body = b64urlEncode(enc.encode(JSON.stringify({ sub, isOwner, exp })))
  const sig = await crypto.subtle.sign("HMAC", await hmacKey(secret, ["sign"]), enc.encode(`${head}.${body}`))
  return { token: `${head}.${body}.${b64urlEncode(new Uint8Array(sig))}`, exp }
}

// graceSeconds > 0 accepts a recently-expired token (used only by refresh).
export async function verifySessionJwt(
  secret: string,
  token: string,
  nowSeconds: number,
  graceSeconds = 0
): Promise<SessionClaims | null> {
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
