import type { CmsOverview } from '@/features/cms-app/domain/cms'
import { mockClients, mockMerchants } from '@/features/cms-app/services/cmsData'
import { callEdgeFunction } from '@/lib/callEdgeFunction'

type Result<T> = { data: T | null; error: Error | null }

/** Offline UI only — default is live Edge → Firebase. */
function isMockMode(): boolean {
  return import.meta.env.VITE_CMS_CATALOG_MOCK === '1'
}

function asCount(raw: unknown): number {
  return typeof raw === 'number' && Number.isFinite(raw) ? raw : 0
}

/**
 * Live: Edge `cms-catalog` → `crmBridgeCmsCatalog` getOverview.
 * Mirrors Firebase `adminGetOverview` counts.
 */
export async function getCmsOverview(): Promise<Result<CmsOverview>> {
  if (isMockMode()) {
    try {
      return {
        data: {
          merchantsTotal: mockMerchants.filter((m) => m.status !== 'deleted')
            .length,
          merchantsPublished: mockMerchants.filter(
            (m) => m.status === 'published',
          ).length,
          merchantsDeleted: mockMerchants.filter((m) => m.status === 'deleted')
            .length,
          clientsTotal: mockClients.filter((c) => c.status !== 'deleted')
            .length,
          clientsBlocked: mockClients.filter((c) => c.status === 'blocked')
            .length,
          clientsDeleted: mockClients.filter((c) => c.status === 'deleted')
            .length,
        },
        error: null,
      }
    } catch (error) {
      return { data: null, error: error as Error }
    }
  }

  const { data, error } = await callEdgeFunction<Record<string, unknown>>(
    'cms-catalog',
    { action: 'getOverview' },
  )
  if (error) return { data: null, error }
  if (!data) return { data: null, error: new Error('Réponse vide') }

  return {
    data: {
      merchantsTotal: asCount(data.merchantsTotal),
      merchantsPublished: asCount(data.merchantsPublished),
      merchantsDeleted: asCount(data.merchantsDeleted),
      clientsTotal: asCount(data.clientsTotal),
      clientsBlocked: asCount(data.clientsBlocked),
      clientsDeleted: asCount(data.clientsDeleted),
    },
    error: null,
  }
}
