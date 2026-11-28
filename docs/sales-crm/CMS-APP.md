# CMS App Yuztoo

Product-ops surface rebuilt **inside** Sales CRM (`sales-crm/`), same React + CSS tokens. Replaces the old Firebase `admin/` UI for day-to-day boutique / client ops in the SPA — without importing Firebase in the browser.

## Entry

1. In Sales CRM, open the workspace switcher.
2. Choose **CMS App Yuztoo** → `window.open(.../?cms=1)`.
3. `App.tsx` gates on `?cms=1` (after public devis / contrat params) and renders `CmsApp` with its own shell (no Sales nav).
4. Nav syncs the URL like Sales: `?cms=1` (dashboard) or `?cms=1&page=stores|clients|images|actu`. Back/forward works via `popstate`.

## Page map (canonical)

Source of truth in code: `sales-crm/src/features/cms-app/domain/cmsSitemap.ts` (shell nav + breadcrumbs read this).

**Kind split (mandatory):** CMS never mixes the two. **Commerçant** = Firebase boutique / vitrine. **Client** = Firebase app buyer. Sales CRM leads stay in the Sales window (optional `salesCrmLeadId` only).

| Nav id | Title | Kind | Status | Container | Data |
|--------|-------|------|--------|-----------|------|
| `dashboard` | Tableau de bord | both | **Live** | `CmsDashboardPage` | Edge `cms-catalog` `getOverview` |
| `stores` | Commerçants | merchant | **Live** (support fiche + publish + city picker) | `MerchantsPage` | Edge `listMerchants` / `getMerchant` / `updateMerchant` / `setMerchantStatus` |
| `clients` | Clients | client | **Live** (support fiche: profil app + dual roles + readiness + block) | `ClientsPage` | Edge `listClients` / `getClient` / `updateClient` / `setClientStatus` |
| `images` | Images app | n/a | **Partial** (local catalog + gate) | `CmsImagesPage` | localStorage → Edge media later |
| `actu` | Actu Yuztoo | client | **Live** | `CmsActuPage` | Edge `cms-yuztoo-news` → Firebase |
| `force-update` | Force update | n/a | **Planned** (Flutter live) | — | `app_config/force_update` |
| `stats` | Statistiques | both | **Planned** V2 | — | — |
| `audit` | Journal d'audit | n/a | **Planned** V2 | — | — |
| `settings` | Paramètres | n/a | **Planned** V2 | — | — |

```
?cms=1
└── CmsAppShell
    ├── dashboard     → KPIs commerçants | clients
    ├── stores        → Boutiques (commerçants) · edit panel
    ├── clients       → Comptes clients · edit panel
    ├── images        → Slots média + publish gate
    ├── actu          → Fil éditorial + publish gate
    ├── force-update  (planned)
    ├── stats / audit / settings  (V2)
```

## Images app (design-safe catalog)

Fixed slots in `domain/mediaSlot.ts` — not free-form uploads:

| Slot | Profile | Aspect | Recommended | Max | Notes |
|------|---------|--------|-------------|-----|-------|
| `brand.logo` | brand | 1:1 | 1024×1024 | 1.5 Mo | `AppLogo` / bundle |
| `onboarding.*.hero_*` | hero | 1:1 | 512×512 | 1.5 Mo | Step avatars |
| `onboarding.category.*` (**16**) | **icon** | **1:1** | **256×256** | **200 Ko** | Fills category card **banner placeholder** (not the small icon circle); WebP preferred |
| `empty.*` | illustration | 4:3 | 800×600 | 1.5 Mo | Empty-state illustrations |

**Safety:** aspect-locked crop, MIME whitelist (PNG/JPEG/WebP), per-profile max bytes, preview frames (square / circle / 4:3).

**Deferred:** ~191 subcategory business icons — not in catalog yet.

### Publication gate (mandatory test account)

Workflow enforced in CMS (`domain/mediaRelease.ts` + `cmsMediaReleaseService`):

1. **Brouillon** — edit slots; not “online”.
2. **Select test account** — one client or boutique from the CMS lists (required).
3. **Aperçu test** — only that account should see new images once Flutter is wired.
4. **En ligne (tous)** — blocked until step 3 succeeded (`status === preview` + `testAccountId` + `previewActivatedAt`). Confirm dialog before publish.
5. Editing slots while **live** demotes back to **brouillon** (must re-preview before another full publish).

**Out of scope:** user/merchant photos, storefront banners, Play/App Store launcher icons (release build only).

**Flutter (wired):** `lib/feature/app_media` + `ResolvedAppImage` / `AppLogo`. Reads Firebase only:

| Doc / object | Role |
|--------------|------|
| `app_config/app_media_release` | draft / preview / live + `testAccountId` (1 read) |
| `app_config/app_media_catalog` | all slot HTTPS URLs in one doc (0–1 read; denied unless live or preview test UID) |
| Storage `app_media/{slotId}/current` | one overwritten binary per slot |

Writers: Admin callables `adminUpsertAppMediaSlot`, `adminClearAppMediaSlot`, `adminSetAppMediaRelease` only. CMS Images UI still uses localStorage until Supabase Edge bridges those callables / Admin SDK.

Phase 2 media: Edge `cms-upsert-app-media` → same Firebase docs/Storage (no secrets in `VITE_*`).

## Actu Yuztoo

CMS nav **Actu Yuztoo** (`CmsActuPage`) authors the editorial feed Flutter shows in Alertes.

| Field | Notes |
|-------|--------|
| `title` / `body` | Required (max 200 / 8000) |
| `publish_on` | ISO; app shows only when ≤ now |
| `active` | Soft hide (not enough for clients — see gate) |
| `image_url` | Optional HTTPS (banner 46×46 + detail full-width). Upload/crop = Phase B |
| Button (`cta_*`) | Editor picks one: **Sans bouton** / **Ouvrir une boutique** (`cta_merchant_id`, picked by name; `cta_merchant_label` = CMS display only) / **Ouvrir un lien** (`cta_url`, external browser). No target ⇒ `cta_label` dropped (CMS + bridge) |
| `release_status` | **Per actu:** `draft` → `preview` → `live` (legacy missing ≡ `live`) |
| `test_account_id` / `test_account_label` | Required before preview |
| `preview_activated_at` / `live_at` | Stamps for the gate |

### Live path (CMS → app)

```
CmsActuPage → yuztooNewsService → Edge cms-yuztoo-news
  → HTTPS crmBridgeYuztooNews (X-CRM-Bridge-Secret)
  → Firestore yuztoo_news → Flutter dual-query
```

- No Firebase in the SPA. Secrets: `CRM_BRIDGE_SECRET`, `FIREBASE_PROJECT_ID` (Edge + CF env).
- Offline UI only: `VITE_CMS_ACTU_MOCK=1` (localStorage).
- Bridge actions: `list | upsert | setActive | setRelease | delete` + read-only `findClient` (exact email / phone / uid → masked contact) and `searchMerchants` (`name_lowercase` prefix, or `id`). Edge `ACTIONS` must list every action.
- Deploy: CF `crmBridgeYuztooNews` first (**run `npm run build` in `functions/` — no predeploy hook, `lib/` is what ships**), then Edge `cms-yuztoo-news`.

### Publication gate (mandatory test account)

Same UX rule as Images, but **per news document**:

1. **Brouillon** — new saves always start as draft (even if `active` is checked).
2. **Client test** — one real Firebase client found by exact email / phone (`findClient`). The bridge refuses a `test_account_id` that is not an existing `users/{uid}`. Audience = clients only (banner lives in the client Alertes tab).
3. **Aperçu test** — only that Firebase UID can read the doc (`release_status=preview`).
4. **En ligne · tous les clients** — blocked until step 3. Confirm before publish. Test/publish buttons are disabled while the editor has unsaved edits.
5. Content edit while **live** demotes to **brouillon** (must re-preview).

**Flutter:** dual listeners (live + own preview). Rules: draft unreadable; live public; preview = test UID only.

### Pictures (Phase B — planned)

App surfaces today: Alertes thumb **46×46 cover**; detail hero **full width cover**. One optional hero per actu (no gallery).

| Spec | Value |
|------|--------|
| Crop profile | `actu.hero` **16:9**, recommend **1200×675** |
| Max size | **1.5 Mo** |
| MIME | PNG / JPEG / WebP |
| Storage | `yuztoo_news/{newsId}/hero` via Edge upload → set `image_url` |
| Publish | Image is content; live edit still demotes to draft |

Until Phase B ships, paste an HTTPS `image_url` only.

## Code layout

```
sales-crm/src/features/cms-app/
  domain/cms.ts, mediaSlot.ts, mediaRelease.ts, yuztooNews.ts
  services/          # overview, merchant, client, cmsMedia*, yuztooNews* + mocks
  hooks/
  components/
  containers/        # CmsApp, shell, Dashboard / Merchants / Clients / Images / Actu
```

- UI and hooks call **services only** → `{ data, error }`.
- No `supabase` / Firebase imports in this feature for phase 1.
- List default page size: `CMS_PAGE_SIZE = 25` (same rule as Sales lists).

## Backend phasing

| Phase | Behaviour |
|-------|-----------|
| **1** | In-memory mocks in `cmsData.ts` (set `VITE_CMS_CATALOG_MOCK=1`). Media overrides still in `localStorage`. |
| **2 (reads — now)** | Dashboard / Boutiques / Clients: Edge `cms-catalog` → HTTPS `crmBridgeCmsCatalog` (`CRM_BRIDGE_SECRET`). Offline: `VITE_CMS_CATALOG_MOCK=1`. |
| **2 (clients writes — now)** | `updateClient` (displayName, city) + `setClientStatus` (active/blocked + Auth disabled). E-mail/phone read-only. Deploy CF `crmBridgeCmsCatalog` then Edge `cms-catalog`. |
| **2 (boutiques writes — now)** | `getMerchant` / `updateMerchant` / `setMerchantStatus`. City combobox = Flutter `frenchCities`. |
| **2 (media writes — later)** | `cms-upsert-app-media`. Secrets never in `VITE_*`. |

Keep legacy `admin/` until CMS App is verified against live Firebase; then deprecate.

## Related

- [PROJECT_STRUCTURE.md](./PROJECT_STRUCTURE.md)
- [10-firebase-bridge.md](./supabase/10-firebase-bridge.md)
- [CRM-HOLLY-BOOK.md](./CRM-HOLLY-BOOK.md)
- Flutter/Firebase contract: [CRM-HANDOFF-FORCE-UPDATE-AND-ACTU.md](./CRM-HANDOFF-FORCE-UPDATE-AND-ACTU.md)
  (callables: `adminGetForceUpdate`, `adminSetForceUpdate`, `adminListYuztooNews`, `adminUpsertYuztooNews`, `adminSetYuztooNewsRelease`, `adminSetYuztooNewsActive`, `adminDeleteYuztooNews` — region `europe-west1`)
