import type {
  ClientStatus,
  CmsClient,
  CmsClientAuth,
  CmsClientDetail,
  CmsClientLinkedMerchant,
  CmsPage,
} from '@/features/cms-app/domain/cms'
import { CMS_PAGE_SIZE } from '@/features/cms-app/domain/cms'
import { mockClients } from '@/features/cms-app/services/cmsData'
import { callEdgeFunction } from '@/lib/callEdgeFunction'

type Result<T> = { data: T | null; error: Error | null }

export type ClientQuery = {
  search?: string
  status?: ClientStatus | 'all'
  page?: number
  pageSize?: number
}

function isMockMode(): boolean {
  return import.meta.env.VITE_CMS_CATALOG_MOCK === '1'
}

function matches(client: CmsClient, search: string): boolean {
  const hay =
    `${client.displayName} ${client.firstName ?? ''} ${client.lastName ?? ''} ${client.email ?? ''} ${client.phone ?? ''} ${client.city} ${client.id}`.toLowerCase()
  return hay.includes(search)
}

function asBool(raw: unknown, fallback = false): boolean {
  return typeof raw === 'boolean' ? raw : fallback
}

function enrichMock(client: CmsClient): CmsClient {
  return {
    ...client,
    firstName: client.firstName ?? null,
    lastName: client.lastName ?? null,
    dateOfBirth: client.dateOfBirth ?? null,
    photoUrl: client.photoUrl ?? null,
    hasClientRole: client.hasClientRole ?? true,
    hasMerchantRole: client.hasMerchantRole ?? false,
    primaryRole: client.primaryRole ?? 'client',
    merchantId: client.merchantId ?? null,
    onboardingClient: client.onboardingClient ?? 'not_started',
    onboardingMerchant: client.onboardingMerchant ?? 'not_started',
  }
}

export function mapClient(raw: Record<string, unknown>): CmsClient | null {
  const id = typeof raw.id === 'string' ? raw.id : ''
  if (!id) return null
  const statusRaw = typeof raw.status === 'string' ? raw.status : 'active'
  const status = (['active', 'blocked', 'deleted'] as ClientStatus[]).includes(
    statusRaw as ClientStatus,
  )
    ? (statusRaw as ClientStatus)
    : 'active'
  const primaryRaw =
    typeof raw.primaryRole === 'string' ? raw.primaryRole.toLowerCase() : null
  const primaryRole =
    primaryRaw === 'merchant' || primaryRaw === 'client' ? primaryRaw : null

  return {
    id,
    displayName:
      typeof raw.displayName === 'string' && raw.displayName.trim()
        ? raw.displayName.trim()
        : 'Client sans nom',
    firstName: typeof raw.firstName === 'string' ? raw.firstName : null,
    lastName: typeof raw.lastName === 'string' ? raw.lastName : null,
    email: typeof raw.email === 'string' ? raw.email : null,
    phone: typeof raw.phone === 'string' ? raw.phone : null,
    city: typeof raw.city === 'string' ? raw.city : '',
    dateOfBirth:
      typeof raw.dateOfBirth === 'string' ? raw.dateOfBirth : null,
    photoUrl: typeof raw.photoUrl === 'string' ? raw.photoUrl : null,
    status,
    createdAt:
      typeof raw.createdAt === 'string' && raw.createdAt
        ? raw.createdAt
        : new Date(0).toISOString(),
    salesCrmLeadId:
      typeof raw.salesCrmLeadId === 'string' ? raw.salesCrmLeadId : null,
    hasClientRole: asBool(raw.hasClientRole, true),
    hasMerchantRole: asBool(raw.hasMerchantRole, false),
    primaryRole,
    merchantId: typeof raw.merchantId === 'string' ? raw.merchantId : null,
    onboardingClient:
      typeof raw.onboardingClient === 'string' ? raw.onboardingClient : null,
    onboardingMerchant:
      typeof raw.onboardingMerchant === 'string'
        ? raw.onboardingMerchant
        : null,
  }
}

function mapAuth(raw: unknown): CmsClientAuth | null {
  if (!raw || typeof raw !== 'object') return null
  const a = raw as Record<string, unknown>
  return {
    disabled: asBool(a.disabled),
    emailVerified: asBool(a.emailVerified),
    lastSignInTime:
      typeof a.lastSignInTime === 'string' ? a.lastSignInTime : null,
    creationTime: typeof a.creationTime === 'string' ? a.creationTime : null,
    providers: Array.isArray(a.providers)
      ? a.providers.filter((p): p is string => typeof p === 'string')
      : [],
  }
}

function mapMerchant(raw: unknown): CmsClientLinkedMerchant | null {
  if (!raw || typeof raw !== 'object') return null
  const m = raw as Record<string, unknown>
  if (typeof m.id !== 'string') return null
  return {
    id: m.id,
    displayName:
      typeof m.displayName === 'string' ? m.displayName : 'Boutique',
    city: typeof m.city === 'string' ? m.city : '',
    status: typeof m.status === 'string' ? m.status : null,
  }
}

export async function listClients(
  query: ClientQuery = {},
): Promise<Result<CmsPage<CmsClient>>> {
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
      const filtered = mockClients
        .map(enrichMock)
        .filter((c) => (status === 'all' ? true : c.status === status))
        .filter((c) => (needle ? matches(c, needle) : true))
        .sort((a, b) => b.createdAt.localeCompare(a.createdAt))

      const total = filtered.length
      const totalPages = Math.max(1, Math.ceil(total / pageSize))
      const page = Math.min(Math.max(1, rawPage), totalPages)
      const start = (page - 1) * pageSize

      return {
        data: {
          items: filtered.slice(start, start + pageSize).map((c) => ({ ...c })),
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
    action: 'listClients',
    search: search.trim() || undefined,
    status: status === 'all' ? undefined : status,
    page: rawPage,
    pageSize,
  })
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }

  const items = (data.items ?? [])
    .map(mapClient)
    .filter((c): c is CmsClient => c != null)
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

export async function getClient(id: string): Promise<Result<CmsClientDetail>> {
  if (isMockMode()) {
    const client = mockClients.map(enrichMock).find((c) => c.id === id)
    if (!client) return { data: null, error: new Error('Client introuvable') }
    return {
      data: {
        client: { ...client },
        auth: {
          disabled: client.status === 'blocked',
          emailVerified: true,
          lastSignInTime: null,
          creationTime: client.createdAt,
          providers: ['password'],
        },
        merchant: client.merchantId
          ? {
              id: client.merchantId,
              displayName: 'Boutique mock',
              city: client.city,
              status: 'active',
            }
          : null,
      },
      error: null,
    }
  }

  const { data, error } = await callEdgeFunction<Record<string, unknown>>(
    'cms-catalog',
    { action: 'getClient', id },
  )
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }
  const clientRaw =
    data.client && typeof data.client === 'object'
      ? (data.client as Record<string, unknown>)
      : data
  const client = mapClient(clientRaw)
  if (!client) return { data: null, error: new Error('Réponse invalide') }
  return {
    data: {
      client,
      auth: mapAuth(data.auth),
      merchant: mapMerchant(data.merchant),
    },
    error: null,
  }
}

export type ClientPatch = {
  firstName?: string
  lastName?: string
  displayName?: string
  city?: string
  dateOfBirth?: string | null
  photoUrl?: string | null
  roles?: { client: boolean; merchant: boolean }
  primaryRole?: 'client' | 'merchant'
}

export async function updateClient(
  id: string,
  patch: ClientPatch,
): Promise<Result<CmsClientDetail>> {
  if (isMockMode()) {
    try {
      const client = mockClients.find((c) => c.id === id)
      if (!client) throw new Error('Client introuvable')
      Object.assign(client, {
        firstName: patch.firstName ?? client.firstName,
        lastName: patch.lastName ?? client.lastName,
        displayName: patch.displayName?.trim() || client.displayName,
        city: patch.city?.trim() ?? client.city,
        dateOfBirth:
          patch.dateOfBirth === undefined
            ? client.dateOfBirth
            : patch.dateOfBirth,
        photoUrl:
          patch.photoUrl === undefined ? client.photoUrl : patch.photoUrl,
        hasClientRole: patch.roles?.client ?? client.hasClientRole,
        hasMerchantRole: patch.roles?.merchant ?? client.hasMerchantRole,
        primaryRole: patch.primaryRole ?? client.primaryRole,
      })
      return getClient(id)
    } catch (error) {
      return { data: null, error: error as Error }
    }
  }

  const { data, error } = await callEdgeFunction<Record<string, unknown>>(
    'cms-catalog',
    { action: 'updateClient', id, patch },
  )
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }
  const clientRaw =
    data.client && typeof data.client === 'object'
      ? (data.client as Record<string, unknown>)
      : data
  const client = mapClient(clientRaw)
  if (!client) return { data: null, error: new Error('Réponse invalide') }
  return {
    data: {
      client,
      auth: mapAuth(data.auth),
      merchant: mapMerchant(data.merchant),
    },
    error: null,
  }
}

export async function setClientStatus(
  id: string,
  status: ClientStatus,
): Promise<Result<CmsClient>> {
  if (status !== 'active' && status !== 'blocked') {
    return { data: null, error: new Error('Statut invalide') }
  }

  if (isMockMode()) {
    try {
      const client = mockClients.find((c) => c.id === id)
      if (!client) throw new Error('Client introuvable')
      client.status = status
      return { data: enrichMock({ ...client }), error: null }
    } catch (error) {
      return { data: null, error: error as Error }
    }
  }

  const { data, error } = await callEdgeFunction<Record<string, unknown>>(
    'cms-catalog',
    { action: 'setClientStatus', id, status },
  )
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }
  const mapped = mapClient(data)
  if (!mapped) return { data: null, error: new Error('Réponse invalide') }
  return { data: mapped, error: null }
}
