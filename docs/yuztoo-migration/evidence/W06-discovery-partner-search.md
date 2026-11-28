# W06 — Discovery and partner search: evidence ledger

- Branch: `migration-code`
- Base: `81da6e2b` (end of W05)
- Commit: `7f4fa554`, plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0

## What changed

| Area | Before | After |
|---|---|---|
| Partner / association search | `searchMerchantsProvider(q)` in **application** queried `FirebaseFirestore.instance` (200 docs) and returned `List<Map<String, dynamic>>`; both UIs cast keys | `MerchantSearch` interface + `MerchantSearchHit` + pure `rankMerchantSearchCandidates` (merchant_partners/domain), `FirestoreMerchantSearch` adapter (infrastructure), `merchantSearchProvider` (injected `firebaseFirestoreProvider`) |
| Search consumers | `partner_invite_sheet.dart`, `association_detail_screen.dart` read `m['id']`, `m['name']`, `m['display_name']`, `m['logo_url']`… | typed fields; same display (`name`, not `display_name`), same exclusion of existing members + founder |
| `partner_merchant_id` decoding | discovery **domain** (`partnerMerchantIdFromFirestore`, imported `cloud_firestore`): trimmed string or DocumentReference; partner **DTO** used `fsString` → `''` for references, untrimmed strings | one decoder at the adapter: `MerchantPartnerDto.partnerMerchantIdFromWire` (trimmed string, DocumentReference → id, else `''`) |
| Discovery recommendations | raw `FirebaseFirestore.instance…partners.get()` in application | `IMerchantPartnerRepository.listMerchantPartners` (new one-shot read, document-id order as before); same pending / empty-id / self / followed / blocked filters and trimmed fallback name |
| City expansion | `CityAgglomerationExpander` (domain) took the concrete `CityCatalogRepository` (HTTP, SharedPreferences) | `CityAreaLookup` port in `core/domain`; the repository implements it; the parameter is still `catalog:` |
| Search vocabulary | discovery domain imported the onboarding category catalogs from **presentation/widgets** | catalogs (pure data) moved to `merchant_onboarding/domain/catalog/`; old paths re-export them, so the 5 UI importers are unchanged |
| Partner repository wiring | `FirebaseFirestore.instance` | `firebaseFirestoreProvider` |

## Per-defect register

| ID | Failure mode | Named check | Baseline (old code) | After |
|---|---|---|---|---|
| W06-A1 | Domain imports Firestore SDK, infrastructure and presentation | `test/architecture/discovery_domain_independence_test.dart` — `W06-A1 …domain imports are SDK- and UI-free` (discovery, merchant_partners, merchant_onboarding domain; no `cloud_firestore`, `/infrastructure/`, `/presentation/`, `package:flutter/`) | FAIL, 4 violations: `discovery_recommended_partners.dart:1` (Firestore SDK), `discovery_merchant_search.dart:3,4` (presentation catalogs), `city_agglomeration_expander.dart:2` (infrastructure) | PASS |
| W06-D1 | Partners screen decodes a legacy DocumentReference id as `''` | `W06-D1 DocumentReference id is decoded to the referenced doc id` (real `FirestoreMerchantPartnerRepository`, fake Firestore) | FAIL: `Expected: 'p-ref' Actual: ''` | PASS |
| W06-D1b | Partners screen keeps untrimmed string ids | `W06-D1b string id is trimmed` | FAIL: `Expected: 'p-str' Actual: '  p-str  '` | PASS |
| W06-C1/C2 | plain string id; missing / non-id → `''` | same file | PASS | PASS |
| (moved) | former domain decoder cases (string, trimmed, missing/empty, reference) | `MerchantPartnerDto.partnerMerchantIdFromWire` group (moved from `discovery_recommended_partners_test.dart`) | — | PASS |

## Search: ranking preserved (golden master)

The old ranking cannot run in a unit test (hard-wired singleton). A temporary
probe ran the **verbatim** old algorithm on 11 fixture documents and 12
queries (accent folding `patisserie`/`PÂTISSERIE`, catalog labels via
`category_id`, 2-letter `ca`, category id words `bouche`, no match, blank
query, type filters `b2b`/`b2c`, ties by lower-cased name, missing name,
`display_name` ignored for the result name, raw `category_id` as category
fallback, trimmed categories, non-string entries dropped). Its exact outputs
are committed as `test/feature/merchant_partners/fixtures/merchant_search_golden.json`.

| ID | Check (`merchant_search_test.dart`, real adapter on fake Firestore) | Result |
|---|---|---|
| W06-C3 ×12 | `[query|type] reproduces the old ranking and rows` | 12/12 identical to golden |
| W06-C3a | golden covers every fixture query | PASS |
| W06-C4 | only 200 merchants are candidates (201st not read) | PASS |
| W06-C5 | type filter runs before the 20-result limit (25 b2c + 3 b2b → `b2b` returns 3) | PASS |
| W06-C6 | wrongly typed fields read as missing; search still works | PASS |
| W06-C6b | empty / blank query returns nothing (no read) | PASS |

Consumers (`search_consumers_test.dart`, real widgets, fake `MerchantSearch`):

| ID | Check | Result |
|---|---|---|
| W06-C7 | partner invite sheet: debounced query, typed hit shown, tap returns `MerchantPartner` with id/name/city/logo/type | PASS |
| W06-C8 | association add-member sheet (founder view): typed hits, existing member `mA` and founder `v1` excluded | PASS |

City port (`city_area_lookup_port_test.dart`, pure fake, no HTTP): W06-C9
EPCI peers from the port, originals first; W06-C10 offline lookup keeps the
original label; W06-C11 same-name commune in another département not
allowed. Existing HTTP-mocked expander and homonym tests unchanged and passing.

## Commands and results

| Command | Result |
|---|---|
| architecture test on old code | FAIL (4 violations above) |
| partner-id probes on old code | 2 failed (D1, D1b), 2 passed |
| golden probe on old algorithm | outputs captured (12 queries) |
| `flutter test --no-pub test/feature/merchant_partners/ test/feature/discovery/ test/architecture/` | 80 passed |
| `search_consumers_test.dart` | 2/2 passed |
| `city_area_lookup_port_test.dart` | 3/3 passed |
| `flutter analyze --no-pub` | 0 errors, 11 warnings (unchanged), 247 infos (+1: project-wide `material.dart` deprecation in the new widget test) |
| `flutter test --no-pub` (full suite) | exit 0, 1,591 passed, 1 skipped (W05: 1,563) |

## Intentional behaviour differences (documented)

1. **Partners screen:** reference-stored partners now show their real id, and
   string ids are trimmed (D1/D1b, bug fix).
2. **Search decoding is tolerant:** a document with a wrongly typed field
   (e.g. `name: 42`) used to throw inside the loop and empty the whole search
   (the UI caught it and showed nothing); now that field reads as missing.
3. **Discovery partner reads** go through `mapSkippingInvalid`: one corrupt
   partner row is skipped instead of failing the whole Recommandés list.

Not changed: ranking, candidate window (200), result limit (20), geographic
scope, Découvrir's own search (`filterDiscoverySearchMerchants`,
`discoverySearchResultRow`).

## Public API changes

- Removed: `searchMerchantsProvider` (function), `partnerMerchantIdFromFirestore`,
  `discoverySearchLabelsFromFirestore`.
- New: `MerchantSearch`, `MerchantSearchHit`, `MerchantSearchCandidate`,
  `rankMerchantSearchCandidates`, `merchantSearchCandidateCap`,
  `merchantSearchResultLimit`, `FirestoreMerchantSearch`,
  `merchantSearchProvider`, `discoverySearchLabelsForFields`,
  `MerchantPartnerDto.partnerMerchantIdFromWire`,
  `IMerchantPartnerRepository.listMerchantPartners`, `CityAreaLookup`.
- Moved: `MerchantCategoryCatalog`, `MerchantSubcategoryCatalog` →
  `merchant_onboarding/domain/catalog/` (re-exported at old paths).
- `CityAgglomerationExpander({required CityAreaLookup catalog})` (was
  `CityCatalogRepository`; callers unchanged).

## Unverified / residual

1. **No device run.** Recommendations now read partners through the
   repository; covered by adapter and unit tests, not exercised on a phone
   (would need a dev account following merchants with partners).
2. `fake_cloud_firestore` applies `limit` in insertion order, real Firestore
   by document id; W06-C4 checks the cap without relying on order.
3. The 5 UI files still import the catalogs through the re-export shims; a
   later cleanup (W10) can point them at the domain path.
4. Cross-feature application import `discovery → merchant_partners/application`
   (for `merchantPartnerRepositoryProvider`) is composition-level; W10 owns
   import rules.
