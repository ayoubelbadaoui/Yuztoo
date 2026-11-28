import type {
  CmsMerchant,
  CmsMerchantDetail,
  CmsMerchantOwner,
  CmsPage,
  MerchantStatus,
} from '@/features/cms-app/domain/cms'
import { CMS_PAGE_SIZE } from '@/features/cms-app/domain/cms'
import { mockMerchants } from '@/features/cms-app/services/cmsData'
import { callEdgeFunction } from '@/lib/callEdgeFunction'

type Result<T> = { data: T | null; error: Error | null }

export type MerchantQuery = {
  search?: string
  status?: MerchantStatus | 'all'
  page?: number
  pageSize?: number
}

function isMockMode(): boolean {
  return import.meta.env.VITE_CMS_CATALOG_MOCK === '1'
}

function matches(merchant: CmsMerchant, search: string): boolean {
  const hay =
    `${merchant.displayName} ${merchant.name} ${merchant.city} ${merchant.email ?? ''} ${merchant.phone ?? ''} ${merchant.id}`.toLowerCase()
  return hay.includes(search)
}

function enrich(m: CmsMerchant): CmsMerchant {
  return {
    ...m,
    name: m.name || m.displayName,
    address: m.address ?? null,
    description: m.description ?? null,
    websiteUrl: m.websiteUrl ?? null,
    logoUrl: m.logoUrl ?? null,
    bannerUrl: m.bannerUrl ?? null,
    ownerUid: m.ownerUid ?? null,
  }
}

export function mapMerchant(raw: Record<string, unknown>): CmsMerchant | null {
  const id = typeof raw.id === 'string' ? raw.id : ''
  if (!id) return null
  const statusRaw = typeof raw.status === 'string' ? raw.status : 'unpublished'
  const status = (
    ['draft', 'published', 'unpublished', 'deleted'] as MerchantStatus[]
  ).includes(statusRaw as MerchantStatus)
    ? (statusRaw as MerchantStatus)
    : 'unpublished'
  const name =
    typeof raw.name === 'string' && raw.name.trim()
      ? raw.name.trim()
      : typeof raw.displayName === 'string'
        ? raw.displayName.trim()
        : 'Boutique sans nom'
  return {
    id,
    name,
    displayName:
      typeof raw.displayName === 'string' && raw.displayName.trim()
        ? raw.displayName.trim()
        : name,
    city: typeof raw.city === 'string' ? raw.city : '',
    email: typeof raw.email === 'string' ? raw.email : null,
    phone: typeof raw.phone === 'string' ? raw.phone : null,
    address: typeof raw.address === 'string' ? raw.address : null,
    description: typeof raw.description === 'string' ? raw.description : null,
    websiteUrl: typeof raw.websiteUrl === 'string' ? raw.websiteUrl : null,
    logoUrl: typeof raw.logoUrl === 'string' ? raw.logoUrl : null,
    bannerUrl: typeof raw.bannerUrl === 'string' ? raw.bannerUrl : null,
    ownerUid: typeof raw.ownerUid === 'string' ? raw.ownerUid : null,
    status,
    updatedAt:
      typeof raw.updatedAt === 'string' && raw.updatedAt
        ? raw.updatedAt
        : new Date(0).toISOString(),
    salesCrmLeadId:
      typeof raw.salesCrmLeadId === 'string' ? raw.salesCrmLeadId : null,
  }
}

function mapOwner(raw: unknown): CmsMerchantOwner | null {
  if (!raw || typeof raw !== 'object') return null
  const o = raw as Record<string, unknown>
  if (typeof o.id !== 'string') return null
  const primaryRaw =
    typeof o.primaryRole === 'string' ? o.primaryRole.toLowerCase() : null
  return {
    id: o.id,
    displayName:
      typeof o.displayName === 'string' ? o.displayName : 'Propriétaire',
    email: typeof o.email === 'string' ? o.email : null,
    phone: typeof o.phone === 'string' ? o.phone : null,
    hasClientRole: o.hasClientRole === true,
    hasMerchantRole: o.hasMerchantRole === true,
    primaryRole:
      primaryRaw === 'merchant' || primaryRaw === 'client' ? primaryRaw : null,
  }
}

export async function listMerchants(
  query: MerchantQuery = {},
): Promise<Result<CmsPage<CmsMerchant>>> {
  const {
    search = '',
    status = 'all',
    page: rawPage = 1,
    pageSize: rawSize = CMS_PAGE_SIZE,
  } = query
  const pageSize = Math.min(100, Math.max(1, rawSize))

  if (isMockMode()) {
    try {
      const needle = search.trim().toLowerCase()
      const filtered = mockMerchants
        .map(enrich)
        .filter((m) => (status === 'all' ? true : m.status === status))
        .filter((m) => (needle ? matches(m, needle) : true))
        .sort((a, b) => b.updatedAt.localeCompare(a.updatedAt))

      const total = filtered.length
      const totalPages = Math.max(1, Math.ceil(total / pageSize))
      const page = Math.min(Math.max(1, rawPage), totalPages)
      const start = (page - 1) * pageSize

      return {
        data: {
          items: filtered.slice(start, start + pageSize).map((m) => ({ ...m })),
          total,
          page,
          pageSize,
          totalPages,
        },
        error: null,
      }
    } catch (error) {
      return { data: null, error: error as Error }
    }
  }

  const { data, error } = await callEdgeFunction<{
    items?: Record<string, unknown>[]
    total?: number
    page?: number
    pageSize?: number
    totalPages?: number
  }>('cms-catalog', {
    action: 'listMerchants',
    search: search.trim() || undefined,
    status: status === 'all' ? undefined : status,
    page: rawPage,
    pageSize,
  })
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }

  const items = (data.items ?? [])
    .map(mapMerchant)
    .filter((m): m is CmsMerchant => m != null)
  const total = typeof data.total === 'number' ? data.total : items.length
  const totalPages =
    typeof data.totalPages === 'number'
      ? data.totalPages
      : Math.max(1, Math.ceil(total / pageSize))
  const page =
    typeof data.page === 'number'
      ? data.page
      : Math.min(Math.max(1, rawPage), totalPages)

  return {
    data: { items, total, page, pageSize, totalPages },
    error: null,
  }
}

export async function getMerchant(
  id: string,
): Promise<Result<CmsMerchantDetail>> {
  if (isMockMode()) {
    const merchant = mockMerchants.map(enrich).find((m) => m.id === id)
    if (!merchant) return { data: null, error: new Error('Boutique introuvable') }
    return {
      data: {
        merchant: { ...merchant },
        owner: merchant.ownerUid
          ? {
              id: merchant.ownerUid,
              displayName: 'Propriétaire mock',
              email: merchant.email,
              phone: merchant.phone,
              hasClientRole: true,
              hasMerchantRole: true,
              primaryRole: 'merchant',
            }
          : null,
      },
      error: null,
    }
  }

  const { data, error } = await callEdgeFunction<Record<string, unknown>>(
    'cms-catalog',
    { action: 'getMerchant', id },
  )
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }
  const merchantRaw =
    data.merchant && typeof data.merchant === 'object'
      ? (data.merchant as Record<string, unknown>)
      : data
  const merchant = mapMerchant(merchantRaw)
  if (!merchant) return { data: null, error: new Error('Réponse invalide') }
  return {
    data: { merchant, owner: mapOwner(data.owner) },
    error: null,
  }
}

export type MerchantPatch = Partial<
  Pick<
    CmsMerchant,
    | 'name'
    | 'displayName'
    | 'city'
    | 'email'
    | 'phone'
    | 'address'
    | 'description'
    | 'websiteUrl'
    | 'logoUrl'
    | 'bannerUrl'
  >
>

export async function updateMerchant(
  id: string,
  patch: MerchantPatch,
): Promise<Result<CmsMerchantDetail>> {
  if (isMockMode()) {
    try {
      const merchant = mockMerchants.find((m) => m.id === id)
      if (!merchant) throw new Error('Boutique introuvable')
      Object.assign(merchant, {
        ...patch,
        name: patch.name?.trim() || merchant.name || merchant.displayName,
        displayName: patch.displayName?.trim() || merchant.displayName,
        city: patch.city?.trim() ?? merchant.city,
        email:
          patch.email === undefined ? merchant.email : patch.email?.trim() || null,
        phone:
          patch.phone === undefined ? merchant.phone : patch.phone?.trim() || null,
        updatedAt: new Date().toISOString(),
      })
      return getMerchant(id)
    } catch (error) {
      return { data: null, error: error as Error }
    }
  }

  const { data, error } = await callEdgeFunction<Record<string, unknown>>(
    'cms-catalog',
    { action: 'updateMerchant', id, patch },
  )
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }
  const merchantRaw =
    data.merchant && typeof data.merchant === 'object'
      ? (data.merchant as Record<string, unknown>)
      : data
  const merchant = mapMerchant(merchantRaw)
  if (!merchant) return { data: null, error: new Error('Réponse invalide') }
  return {
    data: { merchant, owner: mapOwner(data.owner) },
    error: null,
  }
}

export async function setMerchantStatus(
  id: string,
  status: MerchantStatus,
): Promise<Result<CmsMerchant>> {
  if (status !== 'published' && status !== 'unpublished') {
    return { data: null, error: new Error('Statut invalide') }
  }

  if (isMockMode()) {
    try {
      const merchant = mockMerchants.find((m) => m.id === id)
      if (!merchant) throw new Error('Boutique introuvable')
      merchant.status = status
      merchant.updatedAt = new Date().toISOString()
      return { data: enrich({ ...merchant }), error: null }
    } catch (error) {
      return { data: null, error: error as Error }
    }
  }

  const { data, error } = await callEdgeFunction<Record<string, unknown>>(
    'cms-catalog',
    { action: 'setMerchantStatus', id, status },
  )
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }
  const merchantRaw =
    data.merchant && typeof data.merchant === 'object'
      ? (data.merchant as Record<string, unknown>)
      : data
  const mapped = mapMerchant(merchantRaw)
  if (!mapped) return { data: null, error: new Error('Réponse invalide') }
  return { data: mapped, error: null }
}
