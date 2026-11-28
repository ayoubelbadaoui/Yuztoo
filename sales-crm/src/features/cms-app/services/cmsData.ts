import type { CmsClient, CmsMerchant, ClientStatus, MerchantStatus } from '@/features/cms-app/domain/cms'

const day = 24 * 60 * 60 * 1000

function ago(days: number): string {
  return new Date(Date.now() - days * day).toISOString()
}


function mockMerchant(
  partial: Partial<CmsMerchant> &
    Pick<CmsMerchant, 'id' | 'displayName' | 'city' | 'status' | 'updatedAt'>,
): CmsMerchant {
  return {
    name: partial.displayName,
    email: null,
    phone: null,
    address: null,
    description: null,
    websiteUrl: null,
    logoUrl: null,
    bannerUrl: null,
    ownerUid: null,
    salesCrmLeadId: null,
    ...partial,
    name: partial.name ?? partial.displayName,
  }
}

const seedMerchants: CmsMerchant[] = [
  mockMerchant({
    id: 'm_boulangerie_marche',
    displayName: 'Boulangerie du Marché',
    city: 'Paris',
    email: 'contact@boulangeriedumarche.fr',
    phone: '+33612440011',
    status: 'published',
    updatedAt: ago(1),
  }),
  mockMerchant({
    id: 'm_studio_nadia',
    displayName: 'Studio Coiffure Nadia',
    city: 'Lyon',
    email: 'nadia@studio-coiffure.fr',
    phone: '+33629147603',
    status: 'published',
    updatedAt: ago(2),
    salesCrmLeadId: 'LD-1041',
    ownerUid: 'u_nadia',
  }),
  mockMerchant({
    id: 'm_patisserie_zohra',
    displayName: 'Pâtisserie Zohra',
    city: 'Lille',
    email: 'zohra@patisserie.fr',
    phone: '+33603875541',
    status: 'unpublished',
    updatedAt: ago(5),
    salesCrmLeadId: 'LD-1035',
  }),
  mockMerchant({
    id: 'm_garage_tazi',
    displayName: 'Garage Tazi Auto',
    city: 'Paris',
    email: 'mehdi@tazi-auto.fr',
    phone: '+33655421860',
    status: 'draft',
    updatedAt: ago(3),
    salesCrmLeadId: 'LD-1034',
  }),
  mockMerchant({
    id: 'm_fleurs_co',
    displayName: 'Fleurs & Co',
    city: 'Belfort',
    email: 'claire@fleursco.fr',
    phone: '+33612448790',
    status: 'published',
    updatedAt: ago(0),
    salesCrmLeadId: 'LD-1043',
  }),
  mockMerchant({
    id: 'm_anthracite',
    displayName: 'Anthracite Tattoo',
    city: 'Belfort',
    email: 'piercingbysankaflex@gmail.com',
    phone: '+33753884943',
    status: 'published',
    updatedAt: ago(4),
  }),
  mockMerchant({
    id: 'm_levain',
    displayName: 'Au Levain Doré',
    city: 'Montbéliard',
    email: 'aulevaindore@outlook.fr',
    phone: '+33673253991',
    status: 'draft',
    updatedAt: ago(8),
  }),
  mockMerchant({
    id: 'm_deleted_demo',
    displayName: 'Ancienne Boutique Demo',
    city: 'Nantes',
    status: 'deleted',
    updatedAt: ago(20),
  }),
]

const merchantCities = [
  'Paris',
  'Lyon',
  'Marseille',
  'Lille',
  'Nantes',
  'Bordeaux',
  'Toulouse',
  'Strasbourg',
]
const merchantStatuses: MerchantStatus[] = [
  'published',
  'published',
  'draft',
  'unpublished',
  'published',
]


const extraMerchants: CmsMerchant[] = Array.from({ length: 28 }, (_, i) => {
  const n = i + 1
  return mockMerchant({
    id: `m_extra_${String(n).padStart(2, '0')}`,
    displayName: `Boutique démo ${n}`,
    city: merchantCities[i % merchantCities.length]!,
    email: `boutique${n}@yuztoo.com`,
    phone: `+336${String(10000000 + n).slice(0, 8)}`,
    status: merchantStatuses[i % merchantStatuses.length]!,
    updatedAt: ago(n),
    salesCrmLeadId: n % 5 === 0 ? `LD-9${String(n).padStart(3, '0')}` : null,
  })
})

function mockClient(
  partial: Partial<CmsClient> &
    Pick<CmsClient, 'id' | 'displayName' | 'city' | 'status' | 'createdAt'>,
): CmsClient {
  return {
    firstName: null,
    lastName: null,
    email: null,
    phone: null,
    dateOfBirth: null,
    photoUrl: null,
    salesCrmLeadId: null,
    hasClientRole: true,
    hasMerchantRole: false,
    primaryRole: 'client',
    merchantId: null,
    onboardingClient: 'completed',
    onboardingMerchant: 'not_started',
    ...partial,
  }
}

const seedClients: CmsClient[] = [
  mockClient({
    id: 'u_karim',
    displayName: 'Karim Belhaj',
    firstName: 'Karim',
    lastName: 'Belhaj',
    email: 'karim.belhaj@email.fr',
    phone: '+33611112222',
    city: 'Paris',
    status: 'active',
    createdAt: ago(40),
    dateOfBirth: '1990-03-12',
  }),
  mockClient({
    id: 'u_sara',
    displayName: 'Sara Benali',
    firstName: 'Sara',
    lastName: 'Benali',
    email: 'sara.benali@email.fr',
    phone: '+33633334444',
    city: 'Lyon',
    status: 'active',
    createdAt: ago(25),
    dateOfBirth: '1988-11-02',
  }),
  mockClient({
    id: 'u_nadia',
    displayName: 'Nadia Coiffure',
    firstName: 'Nadia',
    lastName: 'Coiffure',
    email: 'nadia@studio-coiffure.fr',
    phone: '+33629147603',
    city: 'Lyon',
    status: 'active',
    createdAt: ago(60),
    dateOfBirth: '1985-07-20',
    hasMerchantRole: true,
    primaryRole: 'merchant',
    merchantId: 'm_studio_nadia',
    onboardingMerchant: 'completed',
  }),
  mockClient({
    id: 'u_blocked',
    displayName: 'Compte bloqué démo',
    firstName: 'Compte',
    lastName: 'Bloqué',
    email: 'blocked@yuztoo.com',
    city: 'Nantes',
    status: 'blocked',
    createdAt: ago(90),
    dateOfBirth: '1995-01-01',
  }),
  mockClient({
    id: 'u_deleted',
    displayName: 'Compte supprimé démo',
    city: 'Lille',
    status: 'deleted',
    createdAt: ago(120),
  }),
]

const clientCities = ['Paris', 'Lyon', 'Nice', 'Rennes', 'Dijon', 'Reims']
const clientStatuses: ClientStatus[] = ['active', 'active', 'active', 'blocked']

const extraClients: CmsClient[] = Array.from({ length: 30 }, (_, i) => {
  const n = i + 1
  return mockClient({
    id: `u_extra_${String(n).padStart(2, '0')}`,
    displayName: `Client démo ${n}`,
    firstName: 'Client',
    lastName: `Démo ${n}`,
    email: `client${n}@yuztoo.com`,
    phone: n % 3 === 0 ? null : `+336${String(20000000 + n).slice(0, 8)}`,
    city: clientCities[i % clientCities.length]!,
    status: clientStatuses[i % clientStatuses.length]!,
    createdAt: ago(n + 3),
    salesCrmLeadId: n % 7 === 0 ? `LD-8${String(n).padStart(3, '0')}` : null,
    dateOfBirth: n % 4 === 0 ? null : '1992-06-01',
    hasMerchantRole: n % 11 === 0,
    primaryRole: n % 11 === 0 ? 'merchant' : 'client',
    merchantId: n % 11 === 0 ? `m_extra_${String(n).padStart(2, '0')}` : null,
  })
})

/**
 * Phase-1 mocks shaped like admin callables. Replace via Edge → Firebase
 * (`adminListMerchants`, `adminListUsers`, …) without changing UI contracts.
 */
export const mockMerchants: CmsMerchant[] = [...seedMerchants, ...extraMerchants]

export const mockClients: CmsClient[] = [...seedClients, ...extraClients]
