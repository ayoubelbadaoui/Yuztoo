import type { CmsViewId } from '@/features/cms-app/domain/cms'

/** Nav ids that exist in the shell but are not shipped yet. */
export type CmsPlannedViewId = 'stats' | 'audit' | 'settings' | 'force-update'

export type CmsSitemapStatus = 'live' | 'partial' | 'planned'

export type CmsSitemapPage = {
  id: CmsViewId | CmsPlannedViewId
  /** Sidebar / header title */
  title: string
  /** One-line purpose */
  purpose: string
  /** Kind focus when relevant */
  kind?: 'merchant' | 'client' | 'both' | 'n/a'
  status: CmsSitemapStatus
  /** Container component under containers/ */
  container?: string
  /** Primary data path */
  data?: string
  /** In-page surfaces (panels, subflows) */
  surfaces?: string[]
}

/**
 * Canonical CMS App map (`?cms=1`).
 * Keep shell nav + docs in sync with this list.
 */
export const cmsSitemap: readonly CmsSitemapPage[] = [
  {
    id: 'dashboard',
    title: 'Tableau de bord',
    purpose: 'KPIs séparés commerçants vs clients',
    kind: 'both',
    status: 'live',
    container: 'CmsDashboardPage',
    data: 'Edge cms-catalog → getOverview',
    surfaces: ['Pillier Boutiques', 'Pillier Clients', 'Raccourcis listes'],
  },
  {
    id: 'stores',
    title: 'Commerçants',
    purpose: 'Boutiques / vitrines produit Firebase',
    kind: 'merchant',
    status: 'live',
    container: 'MerchantsPage',
    data: 'Edge cms-catalog → list/get/update/setMerchantStatus',
    surfaces: [
      'Liste + complétude + recherche nom/email/id',
      'Fiche support (owner dual + city combobox)',
      'Publier / Hors ligne',
    ],
  },
  {
    id: 'clients',
    title: 'Clients',
    purpose: 'Comptes acheteurs app Firebase',
    kind: 'client',
    status: 'live',
    container: 'ClientsPage',
    data: 'Edge cms-catalog → listClients / updateClient / setClientStatus',
    surfaces: [
      'Liste + badges complétude / double profil',
      'Recherche exacte e-mail / téléphone / UID',
      'Fiche support (profil app + rôles + Auth + boutique)',
      'Bloquer / Débloquer (Auth + Firestore)',
    ],
  },
  {
    id: 'images',
    title: 'Images app',
    purpose: 'Catalogue média design-safe (slots fixes)',
    kind: 'n/a',
    status: 'partial',
    container: 'CmsImagesPage',
    data: 'localStorage catalog + release gate (Edge media bridge later)',
    surfaces: [
      'Slots logo / heroes / 16 catégories / empty',
      'Crop + publish gate test → live',
    ],
  },
  {
    id: 'actu',
    title: 'Actu Yuztoo',
    purpose: 'Fil éditorial in-app (Alertes clients)',
    kind: 'client',
    status: 'live',
    container: 'CmsActuPage',
    data: 'Edge cms-yuztoo-news → crmBridgeYuztooNews → Firestore',
    surfaces: [
      'Liste + éditeur',
      'CTA boutique / lien',
      'Gate draft → preview → live',
    ],
  },
  {
    id: 'force-update',
    title: 'Force update',
    purpose: 'Seuil de build minimum app',
    kind: 'n/a',
    status: 'planned',
    data: 'Firebase app_config/force_update (Flutter live; CMS UI pending)',
  },
  {
    id: 'stats',
    title: 'Statistiques',
    purpose: 'Graphiques produit',
    kind: 'both',
    status: 'planned',
  },
  {
    id: 'audit',
    title: "Journal d'audit",
    purpose: 'Trace des actions CMS',
    kind: 'n/a',
    status: 'planned',
  },
  {
    id: 'settings',
    title: 'Paramètres',
    purpose: 'Config CMS / ops',
    kind: 'n/a',
    status: 'planned',
  },
] as const

export const cmsEnabledViewIds: readonly CmsViewId[] = [
  'dashboard',
  'stores',
  'clients',
  'images',
  'actu',
]

export function cmsPageById(
  id: string,
): CmsSitemapPage | undefined {
  return cmsSitemap.find((page) => page.id === id)
}

export function cmsPageTitle(id: string): string {
  return cmsPageById(id)?.title ?? 'CMS App Yuztoo'
}
