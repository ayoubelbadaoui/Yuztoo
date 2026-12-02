/**
 * Pure input guards shared by the Edge functions. No Deno / npm imports so
 * the CRM's Vitest suite can test them directly.
 */

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

/** Graph object ids are digits, FB comments `<post>_<comment>`. */
const META_ID = /^\d{1,40}(_\d{1,40})?$/

export function isUuid(value: unknown): value is string {
  return typeof value === 'string' && UUID.test(value)
}

/**
 * Ids we paste into a Graph URL path. Anything else (`me/accounts`, `?x=`,
 * `../`) would let a caller reach another Graph object with the page token.
 */
export function isMetaId(value: unknown): value is string {
  return typeof value === 'string' && META_ID.test(value)
}

/**
 * Only same-site paths: `/x` passes, `//evil.com` and `/\evil.com` (which
 * browsers read as another host) do not.
 */
export function safeReturnPath(value: unknown, fallback: string): string {
  if (typeof value !== 'string') return fallback
  if (!value.startsWith('/') || value.startsWith('//') || value.startsWith('/\\')) {
    return fallback
  }
  // Control characters (newlines, tabs…) never belong in a return path.
  for (const char of value) {
    const code = char.charCodeAt(0)
    if (code < 0x20 || code === 0x7f) return fallback
  }
  return value
}

/** Constant-time string compare for secrets and signatures. */
export function safeEqual(a: string, b: string): boolean {
  const left = new TextEncoder().encode(a)
  const right = new TextEncoder().encode(b)
  let diff = left.length ^ right.length
  const length = Math.max(left.length, right.length)
  for (let i = 0; i < length; i++) diff |= (left[i] ?? 0) ^ (right[i] ?? 0)
  return diff === 0
}
