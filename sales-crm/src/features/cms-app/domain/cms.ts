export const CMS_PARAM = 'cms'
export const CMS_PAGE_SIZE = 25
export const CMS_PAGE_SIZE_OPTIONS = [25, 50, 100] as const

export type CmsViewId =
  | 'dashboard'
  | 'stores'
  | 'clients'
  | 'images'
  | 'actu'

/**
 * Product-ops account kinds in CMS (Firebase).
 * Distinct from Sales CRM `LeadType` — same vocabulary, separate systems.
 */
export type CmsAccountKind = 'merchant' | 'client'

export const cmsAccountKindLabels: Record<CmsAccountKind, string> = {
  merchant: 'Commerçant',
  client: 'Client',
}

export const cmsAccountKindHints: Record<CmsAccountKind, string> = {
  merchant: 'Boutique / vitrine produit',
  client: 'Compte acheteur / app client',
}

export type MerchantStatus = 'draft' | 'published' | 'unpublished' | 'deleted'

export type ClientStatus = 'active' | 'blocked' | 'deleted'

export type CmsMerchant = {
  id: string
  name: string
  displayName: string
  city: string
  email: string | null
  phone: string | null
  address: string | null
  description: string | null
  websiteUrl: string | null
  logoUrl: string | null
  bannerUrl: string | null
  ownerUid: string | null
  status: MerchantStatus
  updatedAt: string
  salesCrmLeadId: string | null
}

export type CmsMerchantOwner = {
  id: string
  displayName: string
  email: string | null
  phone: string | null
  hasClientRole: boolean
  hasMerchantRole: boolean
  primaryRole: 'client' | 'merchant' | null
}

export type CmsMerchantDetail = {
  merchant: CmsMerchant
  owner: CmsMerchantOwner | null
}

export type CmsClient = {
  id: string
  displayName: string
  firstName: string | null
  lastName: string | null
  email: string | null
  phone: string | null
  city: string
  dateOfBirth: string | null
  photoUrl: string | null
  status: ClientStatus
  createdAt: string
  salesCrmLeadId: string | null
  hasClientRole: boolean
  hasMerchantRole: boolean
  primaryRole: 'client' | 'merchant' | null
  merchantId: string | null
  onboardingClient: string | null
  onboardingMerchant: string | null
}

export type CmsClientAuth = {
  disabled: boolean
  emailVerified: boolean
  lastSignInTime: string | null
  creationTime: string | null
  providers: string[]
}

export type CmsClientLinkedMerchant = {
  id: string
  displayName: string
  city: string
  status: string | null
}

/** Full support payload from `getClient`. */
export type CmsClientDetail = {
  client: CmsClient
  auth: CmsClientAuth | null
  merchant: CmsClientLinkedMerchant | null
}

export type CmsOverview = {
  merchantsTotal: number
  merchantsPublished: number
  merchantsDeleted: number
  clientsTotal: number
  clientsBlocked: number
  clientsDeleted: number
}

export const merchantStatusLabels: Record<MerchantStatus, string> = {
  draft: 'Brouillon',
  published: 'Publiée',
  unpublished: 'Hors ligne',
  deleted: 'Supprimée',
}

export const clientStatusLabels: Record<ClientStatus, string> = {
  active: 'Actif',
  blocked: 'Bloqué',
  deleted: 'Supprimé',
}

export type CmsPage<T> = {
  items: T[]
  total: number
  page: number
  pageSize: number
  totalPages: number
}

export function openCmsAppWindow(): void {
  const url = new URL(window.location.href)
  url.search = ''
  url.searchParams.set(CMS_PARAM, '1')
  window.open(url.toString(), '_blank', 'noopener,noreferrer')
}
