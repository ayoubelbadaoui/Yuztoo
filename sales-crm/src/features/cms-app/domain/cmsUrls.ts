/**
 * Normalize optional http(s) fields before bridge write.
 * Bare domains (`www.shop.fr`, `Frédérique.fr`) → `https://…`.
 * Returns null for empty / junk (no scheme and no dot).
 */
export function normalizeOptionalHttpUrl(
  value: string | null | undefined,
  opts?: { httpsOnly?: boolean },
): string | null {
  const raw = (value ?? '').trim()
  if (!raw) return null
  if (/^https:\/\//i.test(raw)) return raw
  if (!opts?.httpsOnly && /^http:\/\//i.test(raw)) return raw
  if (!/\s/.test(raw) && !raw.includes('://') && raw.includes('.') && raw.length >= 3) {
    return `https://${raw}`
  }
  return null
}

export function normalizeOptionalDob(
  value: string | null | undefined,
): string | null {
  let raw = (value ?? '').trim()
  if (!raw) return null
  if (raw.includes('T')) raw = raw.slice(0, 10)
  return /^\d{4}-\d{2}-\d{2}$/.test(raw) ? raw : null
}
