import type { CmsMerchant } from '@/features/cms-app/domain/cms'

export type MerchantProfileGap =
  | 'name'
  | 'city'
  | 'email'
  | 'phone'
  | 'logo'
  | 'online'

export const merchantProfileGapLabels: Record<MerchantProfileGap, string> = {
  name: 'Nom',
  city: 'Ville',
  email: 'E-mail',
  phone: 'Téléphone',
  logo: 'Logo',
  online: 'En ligne (Découvrir)',
}

export function computeMerchantGaps(merchant: CmsMerchant): MerchantProfileGap[] {
  const gaps: MerchantProfileGap[] = []
  if (!merchant.name.trim() && !merchant.displayName.trim()) gaps.push('name')
  if (!merchant.city.trim()) gaps.push('city')
  if (!merchant.email?.trim()) gaps.push('email')
  if (!merchant.phone?.trim()) gaps.push('phone')
  if (!merchant.logoUrl?.trim()) gaps.push('logo')
  if (merchant.status !== 'published') gaps.push('online')
  return gaps
}

export function computeMerchantReadiness(merchant: CmsMerchant) {
  const gaps = computeMerchantGaps(merchant)
  const required: MerchantProfileGap[] = ['name', 'city']
  const missingRequired = gaps.filter((g) => required.includes(g))
  let health: 'ok' | 'warn' | 'bad' = 'ok'
  if (missingRequired.length > 0) health = 'bad'
  else if (gaps.length > 0) health = 'warn'
  return { gaps, missingRequired, health }
}
