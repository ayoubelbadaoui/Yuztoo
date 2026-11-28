/**
 * Mirrors Flutter `ClientProfileReadiness` / `computeMissingClientProfileFields`.
 * Used by CMS tech-support UI to detect incomplete profiles.
 */

export type ClientProfileGap =
  | 'firstName'
  | 'lastName'
  | 'dateOfBirth'
  | 'city'
  | 'photo'

export const clientProfileGapLabels: Record<ClientProfileGap, string> = {
  firstName: 'Prénom',
  lastName: 'Nom',
  dateOfBirth: 'Date de naissance',
  city: 'Ville',
  photo: 'Photo de profil',
}

/** Hard-required by client onboarding finish (photo/city optional). */
export const clientRequiredGaps: readonly ClientProfileGap[] = [
  'firstName',
  'lastName',
  'dateOfBirth',
]

export type ClientProfileSnapshot = {
  firstName: string | null
  lastName: string | null
  dateOfBirth: string | null
  city: string | null
  photoUrl: string | null
  hasClientRole: boolean
  hasMerchantRole: boolean
  onboardingClient: string | null
  onboardingMerchant: string | null
}

export function computeClientGaps(
  snap: Pick<
    ClientProfileSnapshot,
    'firstName' | 'lastName' | 'dateOfBirth' | 'city' | 'photoUrl'
  >,
): ClientProfileGap[] {
  const gaps: ClientProfileGap[] = []
  if (!snap.firstName?.trim()) gaps.push('firstName')
  if (!snap.lastName?.trim()) gaps.push('lastName')
  if (!snap.dateOfBirth?.trim()) gaps.push('dateOfBirth')
  if (!snap.city?.trim()) gaps.push('city')
  if (!snap.photoUrl?.trim()) gaps.push('photo')
  return gaps
}

export function computeClientReadiness(snap: ClientProfileSnapshot) {
  const gaps = computeClientGaps(snap)
  const missingRequired = gaps.filter((g) =>
    (clientRequiredGaps as readonly string[]).includes(g),
  )
  const dualProfile = snap.hasClientRole && snap.hasMerchantRole
  const canEnterClientHome =
    snap.hasClientRole && missingRequired.length === 0

  let health: 'ok' | 'warn' | 'bad' = 'ok'
  if (missingRequired.length > 0) health = 'bad'
  else if (gaps.length > 0) health = 'warn'

  return {
    gaps,
    missingRequired,
    dualProfile,
    canEnterClientHome,
    health,
    onboardingClientDone:
      (snap.onboardingClient ?? '').toLowerCase() === 'completed',
    onboardingMerchantDone:
      (snap.onboardingMerchant ?? '').toLowerCase() === 'completed',
  }
}
