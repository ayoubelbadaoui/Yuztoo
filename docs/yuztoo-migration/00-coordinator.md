# Yuztoo migration coordinator

You are the implementation coordinator for /Users/ayoub/Pascal/flutter_yuztoo. Execute this migration end to end using actual child agents in separate task threads. The user expressly authorizes parallel subagents for THIS migration as a scoped exception to .cursor/rules/no-subagents.mdc. Keep that rule intact for other work. This single prompt supplies every worker brief and the full audit below. The previous read-only audit is the input; this task authorizes local implementation, tests, code generation and integration in a dedicated migration branch.

## Start and ownership

1. Read the entire attached audit, README.md, applicable repo rules, architecture docs, manifests, lockfile and CI. Verify current revision, dirty files, SDK, generated files and failure examples. November 28 measurements are comparison points. Preserve local edits including the lockfile and SwiftPM files. Use a dedicated local integration worktree and clean worker worktrees based on the correct integration SHA. Explicitly account for any relevant dirty change in an isolated baseline with provenance. Never reset/stash away the user's changes or copy signing material into worker branches. Keep source tree, platform accounts and live backend safe from test writes. External publishing, deployment and pushing require separate user authorization.
2. Build a checklist keyed to every actionable finding, every step in each decomposition, each model decision, and the four traced flows. Record item, owner, files, dependencies, acceptance test and status. Distinguish mandatory fixes from evidence-based retain decisions and scan-only leads. A prior failing probe defines the bug: replace its old expected result with the corrected contract. Preserve a reproducible before/after observation. Seek product input only if live evidence conflicts with the stated defaults and the choice would materially change behavior; continue independent work.
3. Spawn real worker tasks using the briefs below. Give each the shared worker contract, relevant audit text, assigned worktree path/base SHA, exact file ownership and accepted upstream interfaces. Ask each for an initial caller and file list; resolve ownership collisions before edits. Parallelize by available agent slots; queue/reuse slots instead of simulating parallel review. If spawning is genuinely unavailable, report that limitation explicitly. A single coordinator owns integration, merge decisions and shared-manifest sequencing. Workers may exchange contracts through the coordinator. No two workers edit the same file, owning Dart library, generated output or package graph concurrently. Test/build caches live in their respective worktrees.

## Execution order

- Launch W12 Backend reliability and W01 Toolchain concurrently in separate worktrees. Start W02 Delivery and W03 Force-update in the same wave as capacity permits. Reserve a slot for W12 from the outset; its Functions work proceeds independently of the Flutter toolchain. Later workers can prepare read-only inventories/fixtures concurrently. Land the build baseline first for Flutter. W12 owns the scoped backend files and index manifest; W01 owns shared CI edits and wires W12’s checks into CI. Keep transient baseline diagnostics separate from regressions.
- On the accepted toolchain, launch Models, Loyalty/Merchant, Discovery, and Persistence as slots permit. Integrate Delivery against the final Promotion API; serialize edits to publishing callers. Freeze public interfaces against regression tests before downstream extraction.
- Start Foundations' graph inventory early. Land its code in slices coordinated with the feature owners. Store profile and Shell can run concurrently on integrated prerequisite APIs. Serialize shell changes by lifecycle and store-profile changes by step. Assign leftover diagnostics and verified boundary violations explicitly. Preserve feature-facing APIs temporarily when needed; remove migration shims once all callers move.
- Land small local commits onto the integration branch after each worker's focused tests. Resolve semantic conflicts with both owners, run the combined affected tests, and send back failures until fixed. Run Independent review on the integrated SHA. Continue until each row has implementation and verification or a precise externally blocked disposition. A plan, a set of unmerged branches or a green worker-only test run is incomplete.

## Product decisions for this run

- A successful publish remains published. Report delivery separately, including zero audience, failed audience lookup, partial confirmed writes and unknown results. Retry only when prior deliveries can be excluded or the write is demonstrably idempotent.
- Force update initially fails open on unavailable config. A previously verified mandatory minimum stays effective through a transient error in the current session; a fresh config or sufficient installed version releases the gate. Verify against actual product documentation before implementing.
- Implement Freezed in a real production model. For Promotion, distinguish omission (retain) from an intentional explicit clear of a nullable model field. Audit every call site, DTO and persisted update so accidental nulls do not delete data. Preserve existing persisted behavior unless an actual editor action explicitly requests clearing. Report changes to equality and mutation semantics. Honor strong reasons to retain other manual models.
- Migrate every confirmed finding. Report counts of residual direct cross-feature edges honestly. The audit calls for gradual enforcement for inherited scan-only references; an allowlisted edge remains debt, not a completed migration. Any newly verified violation gets an owner and a fix. Preserve legitimate composition, local controllers/animations and existing public entry points.

## Required regression evidence for every high-confidence finding

Apply this gate to every high-confidence finding in audit §3, regardless of severity, and to newly confirmed defects. Split a finding into independently observable failure modes. Before editing, assign each mode a stable ID, owner, production entry point, root cause, expected behavior and named automated check. The following worker-specific checks are a minimum. Extend the register when tracing exposes another cause.

For a behavior defect, write or strengthen a focused unit test against the real owning implementation. Inject failure at its external dependency. Run the corrected expectation on the original behavior and record the specific failing assertion. Fix the cause where the incorrect value, decision or side effect originates. Run the same test unchanged against the fix and again on the integrated SHA. Retain the test in the repository's normal verification path. One uniquely identifiable test case per distinct defect is required; a parameterized case with its own name qualifies. Reuse an existing test only if it demonstrably detects that exact regression. Mocking the method under test, sleeping through a race, adding a silent fallback, or weakening the assertion fails this gate.

Where the defect exists at a different boundary, add the check that actually detects it: a production widget interaction for discarded UI outcomes or lost state, an import/contract check for architectural coupling, and a locked build for packaging. Add unit coverage for independently testable decisions within those flows. For a working invariant or preventive edge case, record a characterization test that passes before and after; never invent a failing production scenario. For dead code, verify reachability and exercise the surviving production flow. If an API extraction prevents the final test from compiling on the baseline, use a baseline-compatible characterization/probe or a temporary isolated reintroduction of the original fault and show the expected assertion fails. A missing symbol alone proves a structural contract only when that is the subject of the check.

Completion requires a per-ID evidence ledger: failing assertion or justified baseline characterization, exact test path/name and commands, production fix and commit, integrated result, and residual limitations. The coordinator and W11 must reconcile the ledger against every §3 finding and both W12 defects (BE-01 and BE-02). A suite pass count alone cannot close a row.

## Completion gate

Return the integration branch/worktree, base/final SHAs, worker tasks/commits, findings-to-tests checklist, before/after dependency and model counts, total sizes of both library owners, remaining exceptions and their rationale. Record exact commands and exit results for fresh lockfile resolution, two-pass generation, analyzer, full Flutter tests, both integration paths and prod release packaging. Run regression checks on the merged result; compare with the audit's 1,428 passes/one skip and 40 diagnostics without treating counts as proof. Distinguish local build from store upload, test enqueue from device receipt, and simulated lifecycle tests from device confirmation. Preserve the user's working tree. Never report completion of an unrun check or unmerged work.

## Shared worker contract

Implement your assigned migration in the coordinator-assigned worktree on its assigned base. Read README.md, applicable rules, the attached audit and your dependency handoffs. Verify symbols and callers against live code. Own only assigned files and tests; request a handoff for other files. Establish behavior before editing. Exercise production entry points and failure paths. Preserve localized UI, provider overrides, lifetimes, persisted formats and callers except for explicitly specified corrections. Make small verifiable commits. Return base and tip SHAs, owned files, public API changes, tests and outcomes, unverified items and integration notes. Report a real blocker immediately while continuing independent work. Do not delegate recursively, push, deploy or publish.

## Worker briefs

### W01 — Toolchain and verification

Own CI, manifests, lock reconciliation, integration-test packaging and test-driver setup. Compare committed and dirty lockfiles and preserve intentional user deltas. Select a tested Flutter pin compatible with the resolved graph, keep effective Dart 3.3 language semantics unless an actual dependency requires a decision, and correct stale comments. Verify clean locked resolution, analyze, both integration entry points, default suite and Android prod release packaging without integration plugin leakage. Use an available test device/emulator for integration runs; report compile and runtime results separately. Coordinate generator constraints with Models. Make CI exercise the full suite. Coordinate existing analyzer diagnostics back to their file owners; own residual diagnostics only after explicit file assignment. No analyzer exclusions or weakened assertions to manufacture green CI.

**Required regression evidence.** Separate the incompatible SDK/lockfile failure from the missing integration plugin setup. Prove locked clean resolution, analyzer coverage of both entry points and driver, and production packaging without release plugin leakage. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W02 — Publication and notification delivery

Own publication orchestration, promotion management UI, notification application and delivery outcome tests. Leave Promotion, its DTO and generated files to Models. Trace every entry point that makes a promotion online, including creation. Characterize the current two silent failures: follower lookup Left -> Right(0), and a discarded async delivery result. Await the workflow, retain confirmed publication when audience lookup or delivery fails, return separate outcomes for no eligible recipients, lookup failure, full dispatch and partial dispatch, and render actionable localized feedback. Inspect what is actually acknowledged (record creation, queue acceptance, device receipt); report only what is known. Preserve ownership checks, segment/mute eligibility, idempotency and existing storage semantics. No automatic rebroadcast after partial success or unknown acknowledgement. Test duplicate taps, offline toggles, permission denial, zero recipients, partial enqueue, widget disposal and retry without republication or duplicate sends. If reliable retry needs new server state, report the limitation instead of inventing a success count.

**Required regression evidence.** Give the failed follower lookup and the discarded delivery result separate regression IDs. For the former, inject a failed reader into the real use case and assert a failure plus zero writes; use a genuinely empty audience as a passing control. For the latter, inject a delayed delivery failure into the production publication flow and assert the visible outcome and exactly one publish. Cover partial or uncertain acknowledgement separately. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W03 — Force-update gate

Own force_update and its tests. Reproduce initial error and confirmed-required -> error through the actual Firestore stream adapter, decision provider and gate. Proposed default unless stronger existing product evidence conflicts: unknown initial state fails open; keep the last confirmed mandatory decision for the current installation/session across transient failure or refresh; a fresh valid disabled/missing config or sufficient installed build releases it. Clearly model stale/error vs known config, allow recovery/resume and preserve store URL and copy. Retain a confirmed nonmandatory decision when appropriate. Put installed-version reads behind an injectable boundary, preserve provider lifetime and remove the redundant boolean provider after checking consumers. Test missing config, stream error before data, required -> error, error -> recovery, resume, changed installed build and disposal/re-subscription. Avoid a permanent persisted lockout.

**Required regression evidence.** Use separate cases for an error before any config and an error after a confirmed mandatory config. Drive the real stream adapter and gate through recovery. For the redundant provider, verify consumer reachability and preserve the live decision-provider behavior. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W04 — Freezed and model compatibility

Deliver working Freezed adoption in production. Start with Promotion and its current DTO/editor/repository callers. Capture constructor defaults, equality/hash and listeners, omitted vs explicit-null copyWith, source-list aliasing, snapshot stability, nullable segment/zone/target/image behavior, local imagePath and actual Firestore update semantics. Search callers that pass nullable variables meaning “keep”; migrate them before enabling explicit clear. Distinguish an in-memory clear from an omitted, deleted or null persisted field. Preserve identity equality unless a tested caller inventory justifies changing it. Retain old public constructors/const call sites or migrate all callers coherently, with generated files owned only by you. Keep Firestore decoding, date fallback, enum/wire names and old-document fixtures in the DTO. Re-run generation twice from a clean checkout and verify zero second-pass diff. Independently assess Merchant.copyWith and implement a separate compatibility-tested migration where equivalent; record a specific keep-manual decision if generated behavior cannot preserve its contracts. Review the audit model ledger by role and record migrate/retain reasons for remaining manual patterns. Keep ID-based equality, validated types, useful sealed outcomes, mutable BLE observations and UI-only types where the existing behavior is warranted. Check release validation paths for EmailAddress. Give before/after counts with the same denominator rules. Coordinate caller edits with Delivery, Store profile and Merchant contracts.

**Required regression evidence.** Name distinct cases for omitted versus intentionally cleared nullable fields, caller-owned list mutation, and persisted clear versus omitted wire key. Characterize current equality and existing Firestore decoding separately. Test each actual defect at the model, mapper or editor that introduces it. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W05 — Loyalty codec and merchant contracts

Own ActiveValidationRequest transport extraction, Firestore active-validation adapter and MerchantRepository capability segregation, with scoped repository tests. Move both write codecs and the read mapper into infrastructure; preserve legacy defaults, timestamp sentinel, omitted fields, BLE metadata, recycled doc identity, snapshots and stale-session replacement. Keep session behavior/policy in domain. Introduce the minimal update capability used by UpdateStorefront; audit creation/onboarding clients and migrate appropriate capabilities without breaking consumers. Compare adapter and doubles for nullable lookup, real failure, order of first requested IDs, duplicates and missing docs. Make update-only fakes implement only what they consume. Preserve full contract for clients requiring it. Hand off mapper/queue interfaces to Shell and Store profile; leave Merchant model to Models.

**Required regression evidence.** Make the update-only client compile and run with a fake implementing only its narrow update contract; exercise update failure. Verify the real Firestore-backed bulk reader with input [B, A, B, missing] returns [B, A]. This is a defensive contract case: the seven audited production call sites already supply unique IDs. Check missing merchant versus repository failure separately. For the moved validation codec, verify read compatibility and both write payloads, including server timestamps and omitted optional fields. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W06 — Discovery and partner search

Own discovery policies/read providers, merchant partner search, partner invite and association detail consumers and corresponding tests; claim only the catalog symbols needed from onboarding. Remove Firestore DocumentReference/string decoding and concrete catalog I/O from domain. Move shared vocabulary out of UI catalogs, inject a lookup port for city expansion, keep pure recommendation and homonym logic. Implement typed MerchantSearchHit and search contract. Preserve document and missing-field decoding, accent folding, score/name ties, 200-candidate cap, type filter before 20-result limit, existing-member exclusion, blocked/followed/own filters and fallback partner display. Test both UI consumers and discovery recommendations, old reference IDs and string IDs, offline city lookup and same-name cities. Remove runtime singleton queries from application. Do not silently change discovery ranking or geographic scope.

**Required regression evidence.** Test the real decoding boundary separately for string and document-reference IDs. Exercise both search consumers with typed results. Verify ranking, limits, exclusions and offline city lookup with fixtures; enforce domain independence from Firestore, concrete catalog I/O and presentation imports. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W07 — Privacy and onboarding persistence

Own privacy screen/controller/repository, client and merchant onboarding draft stores, and compatibility tests. Move Firestore consent read/merge write, export-request persistence and file I/O to infrastructure. Keep platform sharing/navigation interactions in UI behind appropriate inputs. Expose unknown/loading/denied, saved and optimistic pending/failure states, guard stale completions on user switch. Preserve download/export format, account deletion and existing retry behavior. Move both draft preference adapters behind injected ports while retaining per-account keys, legacy optional dates/communes, resume step and stale-photo handling. Characterize old JSON and restore through the actual controller. Test denied consent read, failed save rollback, overlapping saves, sign-out and account switching. Keep role cache and deferred-link storage separate. Coordinate draft entry points with Shell.

**Required regression evidence.** Give unknown/denied consent load and failed optimistic save separate cases. Trigger account switch with an outstanding save. Test each onboarding adapter against pre-migration serialized data, account isolation and missing photo handling. Assert architecture ownership of SDK and preference writes. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W08 — Store-profile decomposition

Own the entire store_profile_screen.dart library, its three parts, new feature-local widgets/actions and screen regression tests. One writer for the whole library. Implement all five store-profile steps in audit §4 as separate verified changes: status/chrome and tabs; engagement and safety; unreachable passage chain; follow/view/scan actions; final body, detail and coachmark composition. Confirm absence of callers before removing _openRecordPassageSheet and its exclusive sheet. Keep welcome sheet and debug-only outcomes. Preserve public navigation callbacks, stable tab/scroll/key/overlay state, skeleton and retry, owner/offline preview, viewer/merchant engagement keys, rollback, latest-heart-save token, undo, one-shot analytics and deep links. Test scan while follow state loads, rebuild twice, stale/other merchant promotion intent, rapid reversed heart completions, report/dismiss, guest flow, manual passage and dispose while coachmark visible. Exercise real screen with provider overrides; independent widgets get explicit inputs and actions. Move business work out of State, and measure the combined owning library before/after.

**Required regression evidence.** Verify removal of the dead private passage chain with a reachability check and live scan coverage. Use separately named production screen cases for pending-follow rebuilds, out-of-order heart saves, wrong-merchant deep links and disposal with an active coachmark. Classify preserved behavior separately from proven bugs. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W09 — App-shell decomposition

Own main.dart, main_shell_state.part.dart, screen/role navigation contracts, new shell files and production shell tests. Implement all five shell steps in audit §4 in order. First add a production seam test for mid-OTP authentication, same typed code/verifying state and SafeArea reparenting; retain the existing positive and negative harness. Extract shell frame, typed navigation/back/chrome policy and exhaustive screen builder, then platform intent/TTL store and subscriptions, then session route resolver, then BLE/merchant validation coordinator. Preserve global key lifetime, per-screen keys, overlay order, back/edge swipe, role switching, 24h/negative-age rules, cold/warm links and 400/1200 ms retries, auth routing hints and clear-before-sign-out. Replace the concrete role-cache export with an injected port and coordinate auth providers with Foundations. Pair NFC method handler installation with owner-safe removal. Test cancellation/disposal, repeated same-uid auth emissions, uid switch mid-retry, resume, duplicate push+queue, recycled sessions, sheet sequencing and BLE reconnection. State owns framework lifecycles and navigation; SDK conversion/storage belong in adapters. Measure owner library total after extraction.

**Required regression evidence.** Test stable OTP state in production shell composition. Separately exercise native handler teardown and owner replacement, stale auth completion after uid change, duplicate push/queue delivery, and system-back policy. Use controlled events rather than wall-clock sleeps. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W10 — Shared boundaries and Dart 3

Own core imports/barrels and architecture checks, auth signup outcome dispatch and Either projections; agree exact file ownership before implementation with Shell and Discovery. Rebuild dependency matrix resolving parts, exports, package/relative imports and core paths. Trace every report-flagged edge to a caller. Remove verified hidden coupling including bottom nav/storefront colors, shared time-slot picker ownership, core NFC -> loyalty analytics, UI barrels and concrete role cache (Shell owns the port migration). Place feature composition in an explicit composition point; use narrow shared contracts. Make OAuthSignupController._start exhaustive while preserving Apple cancellation -> idle, existing-user refresh and pending-flag ordering. Replace repeated Either casts with exhaustive patterns preserving signatures. Retain useful records and sealed scan outcomes. Add reproducible architecture checks covering direct and indirect imports/exports, generated exclusions and declared wiring exceptions. Ratchet inherited scan-only edges with a named exact baseline; remove resolved entries and reject new ones. Classify remaining edges and disclose residual debt; prohibit directory renames or core re-export façades to game counts. Coordinate approved additional migration slices through parent. Address verified SOLID and duplication findings by client behavior, not quotas.

**Required regression evidence.** Give verified import violations and concrete exports identifiable architecture checks using resolved imports, exports and part ownership. For OAuth, test cancellation, error and completion effects independently. Characterize Either projections. Report inherited scan-only edges separately from confirmed failures. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

### W11 — Independent integration review

Review the assembled migration from a clean checkout, independently of worker reports. Recreate baseline failure cases on the final code; verify corrective expectations and that tests would fail if regressions returned. Check generated Freezed reproducibility, partial dispatch, gate recovery, OTP reparent, both large-file decompositions, role/draft/link lifetimes, dependency guard bypass via barrels/parts, SDK isolation and JSON/wire compatibility. Inspect production callers, changes and test doubles. Run locked resolution, full analysis, full Flutter suite and skips, integration entries/driver and prod AAB packaging; run emulator/real-device checks where available. Diff graph, model ledger, library sizes and diagnostics against baseline. Return prioritized defects with evidence and acceptance matrix. Send fixes back to named owners; re-review integrated fixes. A blocked device or environment is explicitly unverified.

**Required regression evidence.** Independently reconcile every high-confidence finding and its distinct failure modes against the ledger. Verify that each behavioral test detects the original defect or an isolated reintroduction; rerun the exact test on integrated code. Challenge tests that mock the failing behavior away. Reopen unsupported rows. Apply the coordinator’s per-defect regression gate and return named tests with baseline and integrated evidence.

Independently rerun the two named W12 regressions on the integrated SHA. For BE-01 inspect actual residual merchant documents after erasure, including a former follow and an unrelated user. For BE-02 verify the deployed recovery query matches the versioned index and exercise interruption on both sides of fan-out. Distinguish emulator evidence, manifest verification and live index readiness in the closing ledger.

### W12 — Backend reliability

Own the account-erasure and scheduled-notification recovery paths in functions/src, their Functions tests and the necessary entries in firestore.indexes.json. Work concurrently with Flutter. Coordinate with W02 on delivery semantics and W01 on CI. Keep this slice limited to the two incidents below. First record the Git baseline and identify the source revision or read-only deployed bundle for each handler. The November 28 production scheduler included recovery logic absent from develop at 7cfcebb. Reconcile that delta narrowly, preserving retry limits and post-fan-out safeguards. If provenance cannot be verified, continue the independent erasure work and flag the scheduler integration risk.

**BE-01 — Account-deletion cleanup.** The deployed onAuthUserDeleted cascade attempted collection-group queries on FieldPath.documentId() using a bare UID. The SDK rejects that query, and cleanup based on present follows misses former merchants. Trace all shared erasure entry points and four groups (loyalty_clients, pending_clients, active_validations, clients). Implement bounded, resumable discovery/deletion that covers historical rows, even when user, follow or lookup fields are already gone. Verify how legacy rows will be located before relying on a new index. Preserve ownership checks and unrelated users’ data. Surface incomplete required steps durably, allow idempotent replay, and report completion only after cleanup succeeds.

**Dedicated BE-01 regression — erasure removes historical merchant rows after unfollow.** In an isolated Firestore emulator, seed legacy rows keyed by UID across all four groups under a formerly followed merchant; omit the user and follow documents. Include another user as a control. Invoke the real shared deletion path with external Auth/Storage isolated. Show the old handler leaves residual rows, then assert all four target rows disappear and controls survive on the fix. Add failure-injection coverage for incomplete cleanup followed by replay. Verify actual stored documents, not just return values.

**BE-02 — Scheduled-job recovery.** Production logged 130 missing-index errors for the processing sweep. Its query is collectionGroup('scheduled_notifications').where('status', '==', 'processing'); the due-pending query also filters scheduled_at and can succeed independently. Version the required single-field ASCENDING index with COLLECTION_GROUP scope and retain the existing due-pending composite and unrelated overrides. Preserve fresh claims, recover stale pre-fan-out claims within the retry cap and mark interrupted post-fan-out work for reconciliation without rebroadcast. Ensure a recovery failure is observable even on a tick with zero pending work.

**Dedicated BE-02 regression — recovery query has its production index.** Add an automated contract check tied to the real recovery query and repository index manifest. Removing only the required single-field group index from an isolated fixture must fail the named test even when the due-pending composite remains. Restore it and demonstrate green. An emulator accepting the query does not establish hosted index readiness. Also drive the real recovery worker against isolated fixtures for fresh, stale pre-fan-out and stale post-fan-out claims; run a second tick and assert no duplicate inbox writes.

Deliver separate BE-01 and BE-02 evidence rows with test paths, exact red/green commands and integrated results. Run the Functions build and Jest suite with the project's Node runtime. Provide an index-first release and verification sequence for yuztoo-dev and yuztoo under the repository’s dual-environment deployment instructions: wait for index readiness, run the exact read-only recovery query in each environment, and verify subsequent scheduler ticks. Record live steps as pending until separately authorized and observed. Use synthetic fixtures for erasure and recovery tests; this task grants no authority to purge customer records, dispatch campaigns or deploy.

## Attached audit — source evidence and detailed migration steps

# Yuztoo architecture audit
28 November 2026 · develop · 63924a28c5f84a209967ab125c0a9b3e24e60b2a · local working tree

## 1. Executive verdict

The feature layout is real. The boundaries hold best on the inward leg of a repository call. For example, an Apple sign-in cancellation crosses the adapter as UserCancelledFailure and reaches signup as an idle form. They hold least well where features collaborate, writes trigger follow-up work, or a stream fails after its first value. A passing widget or repository test can cover either side of those seams and miss the defect between them.

Domain is mostly independent of frameworks but imports Firestore, concrete lookup infrastructure and presentation catalogs in verified paths. Application includes well-factored use cases alongside Firestore queries, preferences stores and UI exports. Infrastructure usually maps documents into typed values, but some mappers live in entities and some stream contracts lose errors. Presentation owns important UI state correctly, yet also owns privacy storage, notification dispatch and session recovery. Cross-feature import isolation fails broadly. Single responsibility, interface segregation and dependency inversion have concrete costs. Substitution needs stronger behavioral tests. Open/closed problems concentrate in route dispatch and non-exhaustive outcome handling.

Freezed adoption is 0 of 199 model classes in the classified inventory. The project already uses Equatable, sealed outcomes, patterns, records and manual DTOs. Preserve those working boundaries. Remove unreachable UI and redundant transport knowledge first. A broad Freezed conversion would change equality and nullable updates without fixing the lost errors.

## 2. Architecture matrix

README.md lines 20–47 is the contract. Counts below are internal import/export directives by library owner, including references through core when the path has a named layer. Columns are destinations. Other includes root and unlabeled shared code. Parts share the parent’s imports. Counts are edges to inspect, not counts of confirmed faults.

| Source | Presentation | Application | Domain | Infrastructure | Other | Rule and observed status |
|---|---:|---:|---:|---:|---:|---|
| Presentation | 185 | 240 | 157 | 30 | 288 | Render and forward events to application. Domain values in display inputs are reasonable. Direct consent reads/writes at data_privacy_screen.dart:54,78 violate SDK ownership. |
| Application | 48 | 227 | 444 | 88 | 18 | Coordinate through contracts. Most relevant counterexample is searchMerchantsProvider at merchant_partners/application/providers.dart:31. Some of the 88 are legitimate provider construction. Some of the 48 are screen/widget exports. |
| Domain | 2 | 0 | 101 | 3 | 6 | Pure Dart data, policies and contracts. Both presentation edges import category catalogs into discovery search. Two infrastructure edges belong to ActiveValidationRequest and the third to CityAgglomerationExpander. External Firebase imports are additional to this matrix. |
| Infrastructure | 0 | 3 | 157 | 102 | 21 | Own SDKs, storage and mapping. Force-update mapping and auth cancellation follow this direction. core/infrastructure/nfc_service.dart imports loyalty application analytics in the reverse direction. |
| Other | 11 | 48 | 8 | 13 | 40 | Composition, theme, root types, navigation and shared widgets need different treatment. Inspect each caller. |

**Cross-feature and core.** Across 36 top-level features there are 439 direct cross-feature imports and 32 exports, spanning 143 directed feature pairs. Auth/core, auth/login and auth/signup count as one top-level feature. Nine core-to-feature directives include bootstrap and debug wiring. Two verified non-wiring paths are core/shared/widgets/bottom_nav.dart:4 → storefront/application/widgets.dart:2 → storefront/presentation/widgets/storefront_colors.dart (used at bottom_nav.dart:149), and core/infrastructure/nfc_service.dart → loyalty/application/analytics/nfc_analytics.dart. The first makes shared navigation depend on a feature palette. The second couples platform instrumentation to one feature. Core’s Either, Result and text normalization are genuinely shared. Introduce a small cross-feature interface or move a genuinely shared token with its consumers. Relocating entire features into core would keep these dependencies intact.

**Composition.** main.dart:108–134 installs crash handling, registers background FCM, and overrides authControllerProvider under ProviderScope. AppBootstrap.build watches firebaseInitializationProvider, starts auth/debug listeners, renders loading and exposes retry. Actual initialization is core/infrastructure/firebase_providers.dart:23. The README names bootstrap; docs/yuztoo-holy-book.md explicitly permits providers that wire concrete adapters, and also tolerates some existing reach-ins. Treat construction at a composition point as an intended exception. Runtime queries in use cases or widgets are a separate dependency. main.dart also hosts YuztooApp, theme/localization and the shell; lib/types.dart owns ScreenId and UserRole. Root behavior does not acquire a composition exemption simply because it is a part of main.dart. docs/flutter-presentation-part-split-guide.md recommends parts for private UI. That explains the layout and the analyzer’s protected-member warnings on some sibling extensions. Neither the guide nor flutter_lints enforces the README’s import rules. A separate composition directory and a one-way import check are judgment calls.

**Four traced paths.**

1. **Write, store profile → loyalty.** StoreProfileScreen.build → _buildContent → _handleVitrineScanArrival (store_profile_screen.part.dart:2311) waits for a known follow state, consumes a scan once after the frame, then reads processVitrineScanVisitProvider. ProcessVitrineScanVisit.call → RequestActiveValidation.call → ActiveValidationRepository.createForClient → FirestoreActiveValidationRepository.createForClient at line 120 builds a payload, handles a stale session and writes it. Result<void> becomes ScanVisitAwaitingMerchant or ScanVisitError; _applyScanVisitResult at 2368 dispatches the outcome. The live client session drives the banner. Debug-only forced outcomes explain apparently redundant switch arms. Keep the post-frame and mounted checks.
2. **Stream, force update.** YuztooApp’s ForceUpdateGate.build watches forceUpdateDecisionProvider. forceUpdateConfigProvider watches IForceUpdateRepository.watchConfig; FirestoreForceUpdateRepository.watchConfig subscribes to app_config/force_update, maps a missing document to disabled and normalizes build floors. The provider combines this with InstalledAppVersionReader.read and evaluateForceUpdate. The gate displays the child or ForceUpdateScreen. The repository and pure decision are good reusable patterns. The concrete package-info reader and stream error path are exceptions. Resume invalidates both inputs.
3. **Cancellation, auth signup.** signup_screen.part.dart:405 → oauthSignupControllerProvider.notifier.startApple → OAuthSignupController._start → StartOAuthSignup.apple → SignInWithApple.call → AuthRepository.signInWithApple → FirebaseAuthRepository in firebase_auth_repository.creds.part.dart:327. The adapter maps dismissal to Left(UserCancelledFailure) at 471. StartOAuthSignup marks the failure as cancelled, the controller clears the pending flag and routing hints and emits OAuthSignupIdle. The form stays available without an error banner. Preserve the distinction from credential failure and the order of clearing routing hints. No new cancellation wrapper is needed.
4. **Write followed by a second operation, promotions.** PromotionsManagementScreen’s _onToggle at line 198 → updatePromotionProvider → UpdatePromotion.call → PromotionRepository.update → FirestorePromotionRepository.update at 204/266 → Result<Promotion> → UI fold, error snackbar or invalidation. On successful publication the widget separately resolves the owner and calls NotifyFollowersOfPromotion. FollowedMerchantsRepository.getFollowerIds returns Left on query failure. The use case turns it into an empty audience; the widget discards the returned Future and Result. This path explains why the promotion can be visible even when delivery failed.

## 3. Prioritized findings

**High · high confidence · publishing can silently lose notification delivery.** client_notification/application/use_cases/notify_followers_of_promotion.dart:67–76 folds a failed follower query into Right(0); followed_merchants/infrastructure/firestore_followed_merchants_repository.dart:307,330 returns the distinguishable failure. promotions/presentation/promotions_management_screen.dart:219–234 starts dispatch inside a then callback with no result handler. Two verified loss points on one path. Preserve successful publication, propagate lookup failure, and return a distinct published/delivery-failed result from the application workflow. Test zero followers, permission failure and partial delivery separately. Never automatically repeat the publication or blindly retry a partially delivered broadcast.

**High · high confidence in mechanics, policy needs confirmation · force-update stream swallows errors.** force_update/infrastructure/firestore_force_update_repository.dart:32–44 uses handleError with a void logging callback. It consumes the error and emits neither disabled nor an error. A first-event failure leaves no config value. After a required value, a failing listener can leave the old block in place until another value or refresh. Application/providers.dart:25–35 describes both fail-open reads and keeping a confirmed block. Decide which wins after a confirmed block. Express that choice as stream values or explicit stale/error state. Test missing document, first-event error, required → error, recovery, and resume. One verified stream. The existing config mapping and decision tests do not exercise error delivery.

**High · high confidence · build verification and declared support disagree.** .github/workflows/qa.yml pins Flutter 3.41.0, while both the committed and locally modified pubspec.lock require Flutter ≥3.44.0. Pub may resolve a different graph or fail under CI. No CI run was observed. Separately, pubspec.yaml:73 intentionally disables integration_test for release Android packaging; two integration clients and the driver still import it and fail analysis locally. Select a tested SDK/lock pair and validate integration dependencies in a way that preserves the release plugin boundary. Verify CI pub get with enforced lockfile, full analysis, both integration entry points and a prod release build. Avoid “fixing” this solely by excluding the files.

**Medium · high confidence · SDK assumptions have crossed domain boundaries.** Two direct Firestore imports in domain. ActiveValidationRequest.fromFirestoreMap/toFirestoreCreate/toFirestoreBleCreate at loyalty/domain/entities/active_validation_request.dart:74,111,133 encode timestamps, defaults, wire names and absent optional fields. Four verified uses in firestore_active_validation_repository.dart:58,133,165,242. Move these factories/writers into an infrastructure mapper and keep status, staleness and session identity on the entity. Discovery’s partnerMerchantIdFromFirestore at discovery/domain/discovery_recommended_partners.dart:21 understands DocumentReference; normalize strings/references at the adapter. Also move CityAgglomerationExpander’s async catalog resolution (city_agglomeration_expander.dart:25,60) behind a lookup port, preserving homonym/department matching. Test legacy/absent fields, unknown source/status, server timestamp, BLE extras, and string/reference partner IDs.

**Medium · high confidence · two search consumers cast transport-shaped rows.** merchant_partners/application/providers.dart:31–end queries 200 merchant docs using a singleton, returns Future<List<Map<String,dynamic>>> and imports discovery’s label logic. partner_invite_sheet.dart:70,83 and association_detail_screen.dart:38,42 consume keys and cast IDs. discovery/application/providers.dart:160–168 independently reads partners; discovery/domain/discovery_merchant_search.dart imports two UI catalogs. Give the search clients a MerchantSearchHit value and a search interface; let the adapter decode rows. Extract the shared label vocabulary from the presentation catalogs. Preserve accent matching, score/name ordering, 200-candidate cap, optional type filtering, 20-result limit, and exclusion of existing members by the association UI. Test both clients with identical labels and missing fields. Changing candidate selection is a separate product decision.

**Medium · high confidence · privacy persistence and draft storage have UI/application owners.** merchant_settings/presentation/data_privacy_screen.dart:54,78,162 owns consent read, merge write and export-request write. A failed consent load only clears loading, making “unknown” look like a preference value. The toggle optimistically updates and rolls back on error. Two onboarding stores also read SharedPreferences from application (*_onboarding_draft.dart, ClientOnboardingDraftStore and MerchantOnboardingDraftStore). Start with one consent repository plus controller exposing loading/value/save failure; leave the share interaction and switch in presentation. Move each draft adapter behind existing save/load entry points, preserving per-account keys, text and date fields, optional commune and stale local photo handling. Verify denied reads, failed saves, sign-out/account switch and restoration from old JSON.

**Medium · high confidence · two oversized libraries bind unrelated lifecycles.** main_shell_state.part.dart:105,290,936,1491,2342 and store_profile_screen.part.dart:227,972,1904,2311,3652 show unrelated session, storage, route and widget responsibilities. The Android method handler installed at shell:238 captures the State and has no matching unregister in dispose:290, although callbacks do check mounted. Verify detach/reattach without stale callbacks and that cleanup cannot unregister a newer owner. Follow the ordered plans below.

**Medium · high confidence · MerchantRepository taxes unrelated clients and doubles.** merchant/domain/repositories/merchant_repository.dart:13 has ten operations. UpdateStorefront calls updateMerchant; CompleteMerchantOnboarding calls createMerchantAndLinkUser; CreateMerchantUseCase needs existence plus create. The update fake in test/feature/merchant/application/use_cases/update_storefront_test.dart:37 must supply reads and creation, including Right([]) for getMerchantsByIds regardless of input. The real query (firestore_merchant_repository.queries.part.dart:175) preserves first requested order, omits missing documents and de-duplicates. The stub is valid for an update-only fixture but unsuitable as a general substitute. Introduce an update capability first, with the current adapter implementing both interfaces during migration. Check ordered IDs including duplicates/missing docs, null lookup vs failure, and update failure. Use shared contract tests only for doubles claiming read behavior.

**Maintenance · high confidence · one legacy modal chain is unreachable from the inspected library.** _openRecordPassageSheet at store_profile_screen.part.dart:2247 is the only constructor caller of _RecordLoyaltyPassageSheet and itself has no invocation across lib. Its visit-only and request buttons still implement a second follow/validation workflow at 599/672. The live scan routes through ProcessVitrineScanVisit. Remove that private opener and the exclusively owned sheet after checking debug inputs and welcome-sheet callers. Retain _WelcomeGiftSheet and ScanVisitVisitRecorded/ScanVisitCooldownBlocked while reachable. Compare guest, non-follower, existing follower, manual validation and debug outcomes. This avoids building a controller for dead code.

**Maintenance · high confidence · coordinated changes and barrel leakage.** lib/types.dart:3, shell:1907,2212,2317,2587 spread navigation over string commands, back policy, chrome and ScreenId construction. A new destination can render while tab/back behavior is missing. Add one typed destination-to-policy mapping and an exhaustive switch for screen construction. auth/core/application/providers.dart also exports the concrete RoleCacheService; shell consumes it during role selection. Expose session-role operations through an injected port before retiring that export. Keep direct SDK use in composition measurable separately. Add a failing import test for new reach-ins and a route/back test per affected destination.

**Maintenance · high confidence · redundant provider.** force_update/application/providers.dart:56 computes forceUpdateRequiredProvider from forceUpdateDecisionProvider. A whole-tree symbol scan found the declaration only. ForceUpdateGate consumes the richer decision directly because it needs the message and store URL. Remove the unused boolean after checking external consumers, preserve the decision and resume invalidation, and run the gate sequence tests.

**SOLID assessment.** SRP and DIP fail most visibly in privacy and shell orchestration. OCP is strongest in the sealed scan dispatch and weakest in the string route commands. ISP is visible in the update fake’s unused methods. LSP is principally a behavioral contract risk: the merchant adapter promises useful input ordering, while the update-only double cannot demonstrate it. The force-update adapter and the expected error policy also diverge. These examples justify scoped contract tests, not a claim that all fakes violate substitution.

## 4. Two file-decomposition plans

Physical lines include comments, blanks and the last unterminated line. All paths below are under lib/.

| Rank | Lines | Hand-written source |
|---:|---:|---|
| 1 | 3,862 | feature/store_profile/presentation/store_profile_screen.part.dart |
| 2 | 3,150 | main_shell_state.part.dart |
| 3 | 2,606 | feature/merchant_onboarding/presentation/onboarding_flow_screen.part.dart |
| 4 | 2,487 | feature/storefront/presentation/storefront_edit_profile_screen.part.dart |
| 5 | 1,760 | feature/client_list/presentation/client_list_screen.part.dart |
| 6 | 1,709 | feature/loyalty/presentation/loyalty_cards_screen.part.dart |
| 7 | 1,604 | feature/notifications/presentation/notifications_screen.part.dart |
| 8 | 1,554 | feature/loyalty/presentation/client_ble_broadcast_screen.dart |
| 9 | 1,407 | feature/client_home/presentation/client_home_screen.part.dart |
| 10 | 1,331 | feature/merchant/presentation/merchant_ble_scan_screen.dart |

**Store profile · 4,870 lines of one Dart library.** store_profile_screen.dart (533) declares the public screen and State; the main part (3,862), follow coachmark (358) and top bar (117) share imports and private identifiers. Its production caller is _RootShellState._buildScreen at shell:2894. Preserve the public navigation callbacks. The parent owns skeleton animation, page provider/retry, owner preview, current tab, scroll controller, follow CTA GlobalKey and OverlayEntry, heart save token, local count delta and one-shot view/scan/promotion keys. dispose removes the overlay and controller. Moving the extension to more parts leaves all of this state accessible to every method.

1. **Profile chrome and tabs.** Extract _StoreProfileErrorBack, _StoreProfileOffline, _SectionLabel (7–226), then _AccueilTab, _ClientAssociationSection, _InfoTile, _HoraireTab, _ActualiteTab and pills (2766–3504) into feature/store_profile/presentation/widgets/store_profile_status.dart and store_profile_tabs.dart. Make only the consumed widgets library-public, leave helpers private. Inputs are display name, business hours, merchant or typed section data, promotions, busy/selection flags and back/retry/promo/contact callbacks. Move the sibling top bar with its two buttons into widgets/store_profile_top_bar.dart or pass a header widget until both callers move. Local phone/map/web launch interactions at 2727–2765 belong to explicit tap callbacks. Verify inactive customer, loading owner, owner preview, retry invalidation, scroll offset after switching tabs, and existing business_hours tests.
2. **Engagement and safety.** _PromotionsList/State (227–562) owns optimistic entries and pending IDs keyed by viewer/merchant, reconciles snapshots and disables duplicate taps. Move together to widgets/store_promotions_list.dart; inputs promotions, viewer identity, live engagements and an async toggle callback. Keep the same widget position/key across rebuilds. Isolate _MuteBellButton (2668–2726) with its subscription. Move _SafetyMenuSheet/_ReportSheet (3505–3862) into widgets/store_safety_sheet.dart, taking reason options and a typed submit callback. Keep text controller disposal, pending submit and modal pop in that widget. Route _confirmAndBlock/_confirmAndUnblock (1263–1408) through an application action with the existing UserSafetyRepository injected. Verify rollback on like failure, a second tap during an in-flight like, empty/oversized report and successful dismiss using firestore_user_safety_repository_test plus a sheet test.
3. **Retire legacy passage entry.** Inspect/remove _openRecordPassageSheet (2247–2281) and the exclusive _RecordLoyaltyPassageSheet/State (563–847). Keep welcome feedback (848–971, 2194–2246), the coachmark fallback and debug branches. Run process_vitrine_scan_visit_test and vitrine_scan_intent_test; explicitly exercise a scan after following. No replacement API needed.
4. **Follow, view and scan coordination.** Source parent:353–end, part:1409–2246 and 2282–2469. Move durable follow/heart calls and invalidation ownership into feature/store_profile/application/store_profile_actions.dart, taking injected follow/heart/view operations and a merchant/viewer identity; expose follow, setHeart and recordView. Return typed outcomes; keep animation, undo snackbar, welcome/guest sheet, once-per-screen keys and pop logic local. Delegate policy to the existing ProcessVitrineScanVisit. Keep deferred intent when follow state is loading, the post-frame handoff, the debug override, welcome once per merchant and “latest heart save wins”. Preserve both follow buttons and offline unfollow. Regression sequence: switch viewers mid-load; tap hearts twice with reversed completions; scan during loading and rebuild twice; open a promotion for a different merchant, then the right merchant; dispose with the coachmark visible.
5. **Finish composition.** _buildContent (973–1262), _showPromoDetail (2470–2667) and the sibling coachmark become widgets/store_profile_body.dart, widgets/store_promotion_detail.dart and widgets/follow_passage_coachmark.dart. Inputs are immutable page data, anchor key, selected tab and named callbacks. Keep OverlayEntry ownership at the page and the coachmark animation in its own State. Verify top-bar back and notification navigation, action-row visibility and focus after dismiss. The original library now consumes StoreProfilePageData, chooses loading/error/offline/content and owns the screen-scoped UI state. No extension on a foreign State or catch-all ref/context parameter is needed.

**App shell · 3,325 lines of one Dart library.** main.dart (175) owns startup, ProviderScope, app configuration and _RootShell; the only part (3,150) defines _RootShellState. initState registers global sources and manual auth listeners. dispose cancels listeners; lifecycle methods refresh services and gates. Build wraps the same keyed body with overlays and SafeArea. test/main_shell_body_reparent_test.dart deliberately proves the broken unkeyed case and both positive keyed cases on a harness. It cannot detect accidentally changing production keys or wrapper order.

1. **Extract chrome first.** Move build’s view composition (2342–2586) to core/presentation/shell/shell_frame.dart. Accept the assembled keyed body, screen/chrome values, bottom-nav and back callbacks. Keep _shellBodyKey allocated once in the long-lived State, the per-screen ValueKey and AnimatedSwitcher identity. Preserve wrapper order, SystemUiOverlayStyle, edge swipe/system back and bottom insets. Run the reparent harness; add a production seam test that types an OTP, authenticates while verifying, toggles SafeArea and checks the same TextEditingController/State.
2. **Separate screen selection and back policy.** _handleNavigate, _handleTabChange, _pushNestedScreen, _handleBackFromNested, _canEdgeSwipeBack, _handleSystemBack and _showBottomNav span 1907–2341 around session-role helpers. Keep _authScreen, _nestedStack and _activeTab owned by the shell initially. Extract pure transition and chrome decisions to core/navigation/shell_navigation_policy.dart taking current screen, role, history and a typed intent. Move _buildScreen (2587–3150) to an app-level presentation library app/presentation/shell_screen_builder.dart; use screen-specific callbacks for auth, profile and merchant screens. This is app composition and may import features. Keep legacy string adapters at existing widget boundaries; do not replace every navigator at once. Check signup cancellation return, tab reset vs nested pop, discovery return, merchant profiles and system-back behavior with navigation_button_test / button_navigation_comprehensive_test and targeted stack tests.
3. **Extract incoming links and platform subscriptions.** initState:105–235, _setupNfcChannel through _tryConsumePendingVitrineLink:236–500, lifecycle/FCM/deferred consume:501–710. Put SDK event conversion in core/infrastructure/shell_link_source.dart, prefs behind core/infrastructure/pending_vitrine_store.dart, and deferral policy in core/application/pending_vitrine_controller.dart. Expose a stream of typed intents plus initial-read, consume and dispose operations. A typed factory at the adapter boundary can decode push payload → promotion, loyalty, passage or default intent. Pass navigation readiness and callbacks into the shell consumer. Keep background entry registration in startup, one subscription per source, negative-age/24h expiry, in-memory fallback, first-frame/400/1200 ms attempts, cold launch and queued promotion ID. on dispose detach method handler, cancel sources and guard late completions. Verify deferred_vitrine_link_test, onboarding_link_policy_test, duplicate cold/warm delivery and sign-in while a link is pending.
4. **Extract session resolution.** _handleAuthStateChange/_handleAuthenticatedUser and OTP/OAuth routing/reset (711–1322), _switchToClient/_switchToMerchant (1654–1906), _resolveRoleForSession/_persistSessionRole (1996–2042) own role lookup, retry, sign-out recovery and switching guards. Move lookup/retry decisions to app/application/session_route_resolver.dart, with injected role/profile read, session-role cache, token cleanup and sign-out operations. Return typed destinations or recovery commands. Keep permission prompts, modal confirmation and password/OTP text ephemeral at the shell. Tie a pending resolution to its originating uid/attempt; preserve first auth emission, OAuth pending gate, timeouts, clear-before-sign-out order, dual-profile routing and draft clear. Test same-uid emissions, sign-out during retry and role swap using onboarding_routing_edge_cases_test, oauth_post_signup_routing_test, client_profile_dual_profile_test and the production OTP check.
5. **Extract validation and BLE.** _startMerchantRealtimeServices through _onClientDetected (1323–1653) own BLE start/stop, queued push IDs, retry, _activeValidationSub, _handledActiveValidationKeys and _activeValidationSheetOpen. Put queue/session decisions in feature/loyalty/application/merchant_validation_coordinator.dart, receiving queue, confirm and session readers and returning a typed presentation request. Retain sheet push/pop and mounted checks in a shell presenter; never store BuildContext in the coordinator. Start once per active merchant, stop/clear on role loss, re-read queue after sheet close, preserve session key including createdAt and automatic-confirm fallback. Test duplicate push + queue arrival, recycled client doc, BLE reconnect, switch-away with sheet open and the next queued session; use active_validation_sheet_test and ble_proximity_notifier_test. The remaining shell owns framework lifecycle, stable UI identity, navigation and cancellation of its subscriptions. main.dart stays the composition entry point.

## 5. Model inventory and Dart 3 opportunities

The accompanying declaration ledger lists each inclusion, path, line, role and style. Unit is a class declaration, including union roots and variants and failures. Enums and record aliases are reported separately. A row has one primary responsibility. Equatable, sealed root, copyWith and explicit equality overlap. “Final fields” means every declared instance field is final or absent. It does not establish deep immutability or value equality.

| Hand-written role | Classes | Final fields or fieldless | Writable field | Equatable through ancestry | Sealed roots | Explicit copyWith | Explicit == |
|---|---:|---:|---:|---:|---:|---:|---:|
| Domain entities, values, failures and result types | 100 | 100 | 0 | 70 | 9 | 16 | 4 |
| Application states, payloads, decisions and outcomes | 60 | 60 | 0 | 28 | 7 | 5 | 0 |
| Infrastructure DTOs | 7 | 7 | 0 | 0 | 0 | 0 | 0 |
| Adapter results, exceptions and device state | 10 | 9 | 1 | 0 | 1 | 0 | 1 |
| Presentation data and UI-only configuration | 22 | 22 | 0 | 0 | 0 | 1 | 0 |

199 model classes out of 971 classes. Freezed 0/199, manual 199/199, Equatable 98/199, shallow final/fieldless 198/199. There are 42 domain class names containing Failure. There are also 50 enums (28 domain, eight application, nine presentation, two infrastructure, three elsewhere), nine mixins and 13 type aliases including three named record-data aliases: StoreProfilePageData, ClientHomeFeed and LocalAreaCommune. The other 772 classes include 435 direct Widget-subclass declarations (superclass name ends in Widget) and 115 direct State/ConsumerState subclasses, plus controllers, services, adapters and static utilities. Exclude those from the adoption rate. Generated Firebase options and three localization files expose SDK options and localized UI APIs, respectively. The seven DTOs are AuthUserDto, AutoNotificationDto, ClientNotificationDto, MerchantDto, MerchantPartnerDto, PromotionDto and SentNotificationDto. No generated Freezed union or JSON companion is part of lib.

**What to change.** Promotion.copyWith at promotions/domain/entities/promotion.dart:104 uses nullable parameters plus ?? for imageUrl, imagePath, diffusionZone, targetScope and targetZoneLabel. An explicit null cannot clear an old value. targetSegments stores the caller’s List reference and the class has identity equality. A Freezed pilot or an explicit sentinel is reasonable here only after deciding which edits support clearing. Test omitted vs clear, old/new equality, source-list mutation and round-trip data. A generated unmodifiable view alone may still observe mutations to the caller’s original list; copy at ingress if snapshot semantics are intended. Merchant.copyWith (merchant.dart:291) has the same large maintenance surface; its Equatable.props and nullable collections already define observable behavior. Migrate independently.

**Preserve the mapping boundary.** PromotionDto.fromFirestore at infrastructure/dto/promotion_dto.dart:44 reads DocumentSnapshot, document ID, Timestamp/DateTime, legacy/missing values, string client types and segment lists. It currently defaults missing/unrecognized dates to DateTime.now. Domain Promotion includes an image picker path; the DTO excludes it. Keep these distinct. Consider moving the picker path into an edit draft at the next editor change. Keep today-as-fallback behavior under a characterization test before deciding whether corrupt dates warrant exclusion. ClientOnboardingDraft.toJson/fromJson stores ISO dates, optional commune and missing fields; FrenchCommune.fromFirestore leaks naming into that codec. Preserve previously saved JSON, per-user storage, omitted keys and resume-step validation. Automatic JSON generation does not replace a Firestore-aware mapper.

**What should stay manual.** MerchantCategory and MerchantSubcategory compare identity by id, while MerchantBenefit compares title and description. Default generated structural equality would change sets/selections. TimeSlot compares start/end and has persisted maps, DayHours/BusinessHours have tolerant parsing and repeat-day behavior. Keep their invariants and existing compatibility fixtures. EmailAddress validates and trims; its constructor check is an assert, so release callers must validate explicitly. A checked named factory accepting raw input and returning a failure could be justified if invalid construction is reachable. ValueObject itself supplies no value equality. AuthState and ScanVisitResult are already small, type-safe unions. BleDiscoveredDevice holds mutable device observations; a new deeply immutable object per update would change identity/lifecycle. UI-only _CardStyle and _DateHeader gain little from code generation. The installed freezed, freezed_annotation, json_annotation, json_serializable and build_runner dependencies are tooling availability; reassess each for non-model uses before removal.

**Language baseline.** pubspec.yaml declares Dart ≥3.3.0 <4.0.0 and Flutter ≥3.41.0. .dart_tool/package_config.json assigns this package language version 3.3. The installed SDK metadata reports Flutter 3.47.7 stable and Dart 3.13.5. The local lock requires Dart ≥3.12.0/Flutter ≥3.44.0; committed lock has Dart ≥3.13.0-0 and the same Flutter floor. CI pins 3.41.0. Comments about keeping Flutter 3.35/Dart 3.9 and app_links 6.x conflict with the environment and the resolved app_links 7.2.2. Dart 3.3 permits sealed/final/interface/base modifiers, record types, destructuring, patterns and exhaustive switch expressions. A newer installed compiler does not lift the package language version.

**Two small Dart 3 changes.** OAuthSignupController._start at auth/signup/application/oauth_signup_controller.dart:98 checks each OAuthSignupOutcome subtype independently. A new subtype could fall through with the controller still busy. Switch exhaustively and keep the existing cancellation/refresh/finalization bodies in their original order. Here the functions stand for the existing branch bodies.

```dart
// Current shape
if (outcome is OAuthSignupOutcomeFailure) { /* clear pending and route */ }
if (outcome is OAuthSignupOutcomeExistingUser) { /* refresh auth */ }
if (outcome is OAuthSignupOutcomeNeedsCompletion) { /* complete signup */ }

// Proposed dispatch
switch (outcome) {
  case OAuthSignupOutcomeFailure(:final failure, :final cancelled):
    handleFailure(failure, cancelled);
  case OAuthSignupOutcomeExistingUser():
    refreshExistingUser();
  case OAuthSignupOutcomeNeedsCompletion():
    await completeSignup(outcome);
}
```

Either.leftOrNull at core/domain/core/either.dart:10 repeats a runtime test and cast. The sealed type already carries the information. Keep fold, leftOrNull and rightOrNull signatures stable for callers.

```dart
// Before
L? get leftOrNull => this is Left<L, R> ? (this as Left<L, R>).value : null;
// After
L? get leftOrNull => switch (this) {
  Left<L, R>(:final value) => value,
  Right<L, R>() => null,
};
```

StoreProfilePageData at store_profile/application/providers.dart:86 is already a concise named record. Keep it internal to the feature; introducing a Freezed class solely for destructuring adds machinery. _applyScanVisitResult already uses object patterns and an exhaustive switch. _MobilityAccessibilityPill._accent is already a switch expression. Named records also fit search ranking’s private row/score pair; two UI features sharing loosely typed map keys justify a named SearchHit class. Use abstract interface class on a new external-facing capability such as MerchantSearch; applying it to an existing public base requires checking extends callers. A factory is warranted for decoding variants or enforcing validation; an extension is appropriate for a pure display projection such as an enum’s localized label, without side effects or access to a page State.

## 6. Ordered backlog

**First three changes.** (1) Restore reproducible CI analysis and release/integration verification. This supplies the safety net for subsequent work. (2) Preserve audience lookup and dispatch outcomes while keeping promotion persistence independently successful. This closes a verified silent failure with an easily faked input. (3) Specify the mandatory-update error policy and cover the actual stream, including failures after a mandatory value. It controls access to the entire app and has a small isolated change surface.

**Next boundary fixes.** Move active-validation codecs into infrastructure, then discovery decoding and city lookup behind ports. Put partner search behind a typed interface and update both UI consumers together. Extract privacy/draft persistence with old-data fixtures. Introduce narrowly scoped capabilities as real consumers migrate. Gradually enforce new cross-feature edges with an allowlisted baseline. Leave the choice of package boundaries and separate composition directory to the team.

**Maintenance after correctness.** Retire the unreachable passage modal, extract leaf store widgets, then the shell frame with an actual production identity check. Move async coordinators one lifecycle at a time. Keep pass-through use cases such as UpdatePromotion and SignInWithApple while they are injected command boundaries; consolidate only if their provider callers can still override the same behavior and preserve signatures and errors. Do not combine the role cache, onboarding preference stores and deferred-link cache merely because all use preferences: their keys, ownership, expiry and failure semantics differ. Pilot nullable copyWith semantics separately. Keep loading, input controllers and navigation callbacks local to the widgets that render them.

## 7. Verification and coverage

Revision and status came from git rev-parse HEAD and git status --short --branch. On develop tracking origin/develop, pubspec.lock was locally modified and ios/Runner.xcworkspace/xcshareddata/swiftpm/ untracked before and after the audit. The report uses working-tree contents. No repository files changed. No signing configuration or credentials were inspected.

Inventory used analyzer 7.7.1 parseString on each lib Dart file. Of 645 Dart files, four generated files were excluded, leaving 641 files, 119,520 physical lines and 75 hand-written .part.dart files. Imports/exports were resolved relative to each declaring library or the flutter_yuztoo package root. Physical lines include comments and blanks. Role classification uses declarations, base classes, fields, methods and reviewed inclusions; the ledger makes judgment calls reversible. As a coarse duplication scan, strip leading/trailing whitespace, omit blank lines and lines starting with //, import, export or part, then compare contiguous eight-line windows across distinct files. This found 1,972 distinct repeated windows across 246 files. Windows overlap and include ordinary widget syntax. They are not independently removable clones. Concrete consolidation proposals above were traced to callers.

Read README, .cursor/rules, the project guide and presentation part-split guide, manifests/lock, CI, analyzer config, root and core organization, libraries/parts and test layout. Representative source review includes the two target libraries, auth signup, force update, store-profile scan and safety, promotion publish, merchant repository, onboarding drafts, partner search and discovery. Other features were inventoried and dependency-scanned; they did not receive equivalent flow-by-flow verification. Generated l10n has a presentation-facing delegate/string interface; generated FirebaseOptions is SDK-specific. Neither contributes to adoption or file rankings.

Executed on a temporary copy of the working Dart source, tests, fixtures, assets and resolved package metadata, using the shared installed SDK. An initial sandboxed Flutter invocation could not write the SDK cache. The permitted rerun used the same sources. An initial partial mirror omitted test_driver and gave 37 diagnostics; the complete Dart-source mirror supersedes that result.

```sh
flutter analyze --no-pub
flutter test --no-pub --reporter expanded test/main_shell_body_reparent_test.dart test/feature/store_profile/application/vitrine_scan_intent_test.dart test/feature/loyalty/application/use_cases/process_vitrine_scan_visit_test.dart test/feature/promotions/application/use_cases/promotion_use_cases_test.dart test/feature/profile/infrastructure/firestore_user_safety_repository_test.dart
flutter test --no-pub --reporter expanded
```

Final analysis failed with 40 diagnostics: six errors, 12 warnings, 22 infos. The six errors are missing integration_test imports/symbols in integration_test/app_smoke_test.dart, integration_test/onboarding_flow_test.dart and test_driver/integration_test.dart. Warnings include protected setState in day_row.part.dart:169 and yuztoo_contact_edit_screen.part.dart:300, duplicate import main.dart:78 and an unnecessary ! at store_profile_screen.part.dart:527. flutter_analyze_report.txt was not used as current evidence. The focused run passed 35 tests. The full default suite passed 1,428 with one skip across a test tree containing 159 *_test.dart files. CI currently runs flutter analyze --no-fatal-infos and flutter test test/qa/ only in its Flutter job; its rules job runs separately. Analyzer success alone could not verify import direction or stream behavior.

No connected-device, integration-driver, production signing/build, Firebase rules emulator, or live backend run was part of this audit. Two audit-only probes in the temporary copy also passed. The real NotifyFollowersOfPromotion returned Right(0) and created zero notifications when its follower reader returned Left. The real FirestoreForceUpdateRepository, given a mocked snapshot stream carrying error → required config → error, emitted only the required config and delivered neither error downstream. These tests establish the failure mechanics. Device incidence and the duration of a stale gate remain unknown. Command: flutter test --no-pub --reporter expanded test/audit_publish_probe_test.dart test/audit_stream_probe_test.dart. The outstanding product decisions are error policy after a confirmed mandatory update, retry semantics after partial notification delivery, and whether nullable promotion fields are user-clearable. These decisions can be settled with the contract tests described above before changing persistence or UI behavior.

## Original model ledger for before/after comparison

```tsv
path	line	name	role	equatable	sealed	fields	copyWith	custom_equality
lib/core/domain/core/either.dart	2	Either	domain	False	True	final or absent	False	False
lib/core/domain/core/either.dart	14	Left	domain	False	False	final or absent	False	False
lib/core/domain/core/either.dart	22	Right	domain	False	False	final or absent	False	False
lib/core/domain/core/failure.dart	4	AppFailure	domain	True	False	final or absent	False	False
lib/core/domain/core/failure.dart	16	NetworkFailure	domain	True	False	final or absent	False	False
lib/core/domain/core/failure.dart	25	UnexpectedFailure	domain	True	False	final or absent	False	False
lib/core/domain/core/result.dart	7	Unit	domain	False	False	final or absent	False	False
lib/core/domain/core/value_object.dart	2	ValueObject	domain	False	False	final or absent	False	False
lib/core/domain/entities/french_commune.dart	19	FrenchCommune	domain	False	False	final or absent	True	False
lib/core/infrastructure/ble_proximity_notifier.dart	20	BleClientDetection	adapter values	False	False	final or absent	False	False
lib/core/infrastructure/ble_proximity_notifier.dart	34	BleProximityState	adapter values	False	False	final or absent	False	True
lib/core/infrastructure/ble_proximity_service.dart	17	BleDiscoveredDevice	adapter values	False	False	writable	False	False
lib/core/infrastructure/city_catalog_repository.dart	634	_CityCatalogException	adapter values	False	False	final or absent	False	False
lib/core/infrastructure/nfc_service.dart	22	NfcError	adapter values	False	False	final or absent	False	False
lib/core/infrastructure/nfc_service.dart	13	NfcResult	adapter values	False	True	final or absent	False	False
lib/core/infrastructure/nfc_service.dart	17	NfcSuccess	adapter values	False	False	final or absent	False	False
lib/core/infrastructure/nfc_service.dart	27	NfcUnavailable	adapter values	False	False	final or absent	False	False
lib/core/shared/widgets/bottom_nav.dart	227	_TabItem	presentation	False	False	final or absent	False	False
lib/core/shared/widgets/coachmark_tour.dart	7	CoachmarkStep	presentation	False	False	final or absent	False	False
lib/core/shared/widgets/employment_history_screen.dart	22	EmploiRecord	presentation	False	False	final or absent	False	False
lib/core/shared/widgets/employment_history_screen.dart	9	PosteHistorique	presentation	False	False	final or absent	False	False
lib/core/utils/image_pick_with_source.dart	189	_PickOutcome	presentation	False	False	final or absent	False	False
lib/feature/auth/core/application/navigation_state_provider.dart	29	NavigationAuthenticated	application	False	False	final or absent	False	False
lib/feature/auth/core/application/navigation_state_provider.dart	37	NavigationError	application	False	False	final or absent	False	False
lib/feature/auth/core/application/navigation_state_provider.dart	18	NavigationLoading	application	False	False	final or absent	False	False
lib/feature/auth/core/application/navigation_state_provider.dart	13	NavigationState	application	False	True	final or absent	False	False
lib/feature/auth/core/application/navigation_state_provider.dart	23	NavigationUnauthenticated	application	False	False	final or absent	False	False
lib/feature/auth/core/application/state/auth_state.dart	33	AuthError	application	True	False	final or absent	False	False
lib/feature/auth/core/application/state/auth_state.dart	13	AuthInitial	application	True	False	final or absent	False	False
lib/feature/auth/core/application/state/auth_state.dart	17	AuthLoading	application	True	False	final or absent	False	False
lib/feature/auth/core/application/state/auth_state.dart	6	AuthState	application	True	True	final or absent	False	False
lib/feature/auth/core/application/state/auth_state.dart	21	Authenticated	application	True	False	final or absent	False	False
lib/feature/auth/core/application/state/auth_state.dart	29	Unauthenticated	application	True	False	final or absent	False	False
lib/feature/auth/core/domain/auth_failure.dart	16	AccountDisabledFailure	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/auth_failure.dart	3	AuthFailure	domain	True	True	final or absent	False	False
lib/feature/auth/core/domain/auth_failure.dart	20	AuthNetworkFailure	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/auth_failure.dart	25	AuthUnexpectedFailure	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/auth_failure.dart	7	InvalidCredentialsFailure	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/auth_failure.dart	39	ProfileIncompleteFailure	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/auth_failure.dart	12	UserCancelledFailure	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/entities/auth_user.dart	9	AuthUser	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/entities/client_profile_readiness.dart	22	ClientProfileReadiness	domain	False	False	final or absent	False	False
lib/feature/auth/core/domain/entities/user_profile_basics.dart	6	UserProfileBasics	domain	True	False	final or absent	False	False
lib/feature/auth/core/domain/value_objects/email_address.dart	4	EmailAddress	domain	False	False	final or absent	False	False
lib/feature/auth/core/domain/value_objects/password.dart	17	Password	domain	False	False	final or absent	False	False
lib/feature/auth/core/infrastructure/dto/auth_user_dto.dart	7	AuthUserDto	DTO	False	False	final or absent	False	False
lib/feature/auth/core/infrastructure/firebase_user_repository.dart	30	DuplicateEmailIndexException	adapter values	False	False	final or absent	False	False
lib/feature/auth/core/infrastructure/firebase_user_repository.dart	25	DuplicatePhoneIndexException	adapter values	False	False	final or absent	False	False
lib/feature/auth/login/application/state/forgot_password_state.dart	23	ForgotPasswordError	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/forgot_password_state.dart	11	ForgotPasswordInitial	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/forgot_password_state.dart	15	ForgotPasswordLoading	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/forgot_password_state.dart	4	ForgotPasswordState	application	True	True	final or absent	False	False
lib/feature/auth/login/application/state/forgot_password_state.dart	19	ForgotPasswordSuccess	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	45	LoginFlowCityRequired	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	37	LoginFlowError	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	12	LoginFlowInitial	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	16	LoginFlowLoading	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	53	LoginFlowMultiRoleRequired	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	67	LoginFlowRoleMismatch	application	True	False	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	5	LoginFlowState	application	True	True	final or absent	False	False
lib/feature/auth/login/application/state/login_flow_state.dart	20	LoginFlowSuccess	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/delete_account_exception.dart	2	DeleteAccountException	application	False	False	final or absent	False	False
lib/feature/auth/signup/application/oauth_signup_outcome.dart	10	OAuthSignupOutcome	application	False	True	final or absent	False	False
lib/feature/auth/signup/application/oauth_signup_outcome.dart	15	OAuthSignupOutcomeExistingUser	application	False	False	final or absent	False	False
lib/feature/auth/signup/application/oauth_signup_outcome.dart	38	OAuthSignupOutcomeFailure	application	False	False	final or absent	False	False
lib/feature/auth/signup/application/oauth_signup_outcome.dart	22	OAuthSignupOutcomeNeedsCompletion	application	False	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	36	OAuthSignupAuthenticating	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	111	OAuthSignupCompleted	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	126	OAuthSignupError	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	58	OAuthSignupExistingUser	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	27	OAuthSignupIdle	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	68	OAuthSignupNeedsCompletion	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	49	OAuthSignupResolvingProfile	application	True	False	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	19	OAuthSignupState	application	True	True	final or absent	False	False
lib/feature/auth/signup/application/state/oauth_signup_state.dart	94	OAuthSignupSubmitting	application	True	False	final or absent	False	False
lib/feature/auth/signup/presentation/signup_screen.part.dart	777	SignupOtpNavigation	presentation	False	False	final or absent	False	False
lib/feature/client_list/domain/entities/merchant_client_row.dart	54	MerchantClientRow	domain	True	False	final or absent	False	False
lib/feature/client_notification/application/providers.dart	19	NotificationInboxDeepLink	application	False	False	final or absent	False	False
lib/feature/client_notification/domain/entities/client_notification.dart	28	ClientNotification	domain	True	False	final or absent	True	False
lib/feature/client_notification/domain/failures/client_notification_failure.dart	4	ClientNotificationFailure	domain	True	True	final or absent	False	False
lib/feature/client_notification/domain/failures/client_notification_failure.dart	13	ClientNotificationNetworkFailure	domain	True	False	final or absent	False	False
lib/feature/client_notification/domain/failures/client_notification_failure.dart	26	ClientNotificationUnexpectedFailure	domain	True	False	final or absent	False	False
lib/feature/client_notification/infrastructure/dto/client_notification_dto.dart	22	ClientNotificationDto	DTO	False	False	final or absent	False	False
lib/feature/client_onboarding/application/client_onboarding_draft.dart	11	ClientOnboardingDraft	application	False	False	final or absent	False	False
lib/feature/discovery/domain/city_agglomeration_expander.dart	214	CityArea	domain	False	False	final or absent	False	False
lib/feature/discovery/domain/discovery_recommended_partners.dart	6	DiscoveryPartnerSnapshot	domain	False	False	final or absent	False	False
lib/feature/force_update/domain/entities/force_update_config.dart	7	ForceUpdateConfig	domain	True	False	final or absent	False	False
lib/feature/force_update/domain/force_update_decision.dart	21	ForceUpdateDecision	domain	False	False	final or absent	False	False
lib/feature/force_update/domain/force_update_decision.dart	4	InstalledAppVersion	domain	False	False	final or absent	False	False
lib/feature/guest/presentation/guest_shell.dart	479	_GuestTab	presentation	False	False	final or absent	False	False
lib/feature/legal/domain/legal_document.dart	21	LegalDocumentMeta	domain	False	False	final or absent	False	False
lib/feature/legal/domain/legal_document.dart	42	LegalSection	domain	False	False	final or absent	False	False
lib/feature/loyalty/application/client_loyalty_providers.dart	148	ClientLoyaltyEntry	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	56	ScanVisitAwaitingMerchant	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	64	ScanVisitCooldownBlocked	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	72	ScanVisitError	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	24	ScanVisitFollowListNotReady	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	16	ScanVisitGuest	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	37	ScanVisitLoyaltyInactive	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	31	ScanVisitNotFollowing	application	False	False	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	11	ScanVisitResult	application	False	True	final or absent	False	False
lib/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart	45	ScanVisitVisitRecorded	application	False	False	final or absent	False	False
lib/feature/loyalty/domain/entities/active_validation_request.dart	51	ActiveValidationRequest	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/entities/client_bon.dart	31	ClientBon	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/entities/client_merchant_loyalty_progress.dart	41	ClientMerchantLoyaltyProgress	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/entities/client_reward_item.dart	31	ClientRewardItem	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/entities/loyalty_pending_client_row.dart	6	LoyaltyPendingClientRow	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/failures/ble_passage_failure.dart	25	BlePassageSessionFailure	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/failures/ble_passage_failure.dart	4	FollowRequiredFailure	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/failures/ble_passage_failure.dart	17	MerchantLoyaltyInactiveFailure	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/failures/passage_cooldown_failure.dart	11	PassageCooldownFailure	domain	True	False	final or absent	False	False
lib/feature/loyalty/domain/repositories/client_loyalty_repository.dart	13	ActiveValidationCompletion	domain	False	False	final or absent	False	False
lib/feature/loyalty/presentation/client_ble_broadcast_screen.dart	37	_NearbyMerchant	presentation	False	False	final or absent	True	False
lib/feature/loyalty/presentation/widgets/loyalty_celebration_overlay.dart	316	_PendingSessionUpdate	presentation	False	False	final or absent	False	False
lib/feature/merchant/domain/entities/client_gratification_config.dart	5	ClientGratificationConfig	domain	True	False	final or absent	True	False
lib/feature/merchant/domain/entities/loyalty_program_config.dart	29	LoyaltyProgramConfig	domain	True	False	final or absent	True	False
lib/feature/merchant/domain/entities/merchant.dart	16	Merchant	domain	True	False	final or absent	True	False
lib/feature/merchant/domain/entities/merchant_storefront_link.dart	4	MerchantStorefrontLink	domain	True	False	final or absent	True	False
lib/feature/merchant/domain/merchant_failure.dart	9	MerchantAlreadyExistsFailure	domain	True	False	final or absent	False	False
lib/feature/merchant/domain/merchant_failure.dart	4	MerchantFailure	domain	True	True	final or absent	False	False
lib/feature/merchant/domain/merchant_failure.dart	24	MerchantNetworkFailure	domain	True	False	final or absent	False	False
lib/feature/merchant/domain/merchant_failure.dart	36	MerchantUnexpectedFailure	domain	True	False	final or absent	False	False
lib/feature/merchant/domain/merchant_failure.dart	15	UnableToCreateMerchantFailure	domain	True	False	final or absent	False	False
lib/feature/merchant/infrastructure/dto/merchant_dto.dart	15	MerchantDto	DTO	False	False	final or absent	False	False
lib/feature/merchant/presentation/merchant_ble_scan_screen.dart	39	_NearbyYuztooClient	presentation	False	False	final or absent	False	False
lib/feature/merchant_associations/domain/entities/association_member.dart	29	AssociationMember	domain	True	False	final or absent	False	False
lib/feature/merchant_associations/domain/entities/association_member.dart	70	MerchantAssociationMembership	domain	True	False	final or absent	False	False
lib/feature/merchant_associations/domain/entities/merchant_association.dart	7	MerchantAssociation	domain	True	False	final or absent	True	False
lib/feature/merchant_onboarding/application/merchant_onboarding_draft.dart	13	MerchantOnboardingDraft	application	False	False	final or absent	False	False
lib/feature/merchant_onboarding/application/onboarding_flow_provider.dart	9	MerchantOnboardingData	application	False	False	final or absent	True	False
lib/feature/merchant_onboarding/domain/entities/merchant_benefit.dart	2	MerchantBenefit	domain	False	False	final or absent	False	True
lib/feature/merchant_onboarding/domain/entities/merchant_category.dart	2	MerchantCategory	domain	False	False	final or absent	False	True
lib/feature/merchant_onboarding/domain/entities/merchant_subcategory.dart	2	MerchantSubcategory	domain	False	False	final or absent	False	True
lib/feature/merchant_partners/domain/entities/merchant_partner.dart	5	MerchantPartner	domain	True	False	final or absent	False	False
lib/feature/merchant_partners/infrastructure/dto/merchant_partner_dto.dart	6	MerchantPartnerDto	DTO	False	False	final or absent	False	False
lib/feature/merchant_settings/presentation/merchant_storefront_links_screen.dart	401	_LinkDraft	presentation	False	False	final or absent	False	False
lib/feature/merchant_settings/presentation/widgets/settings_services_section.dart	7	ServiceToggle	presentation	False	False	final or absent	False	False
lib/feature/messages/presentation/messages_screen.dart	28	_Conversation	presentation	False	False	final or absent	False	False
lib/feature/notifications/domain/promotion_enseigne_group.dart	5	PromotionEnseigneGroup	domain	False	False	final or absent	False	False
lib/feature/notifications/presentation/notifications_screen.part.dart	1595	_CardStyle	presentation	False	False	final or absent	False	False
lib/feature/notifications/presentation/notifications_screen.part.dart	1590	_DateHeader	presentation	False	False	final or absent	False	False
lib/feature/organization/application/multi_store_demo.dart	41	DemoMember	application	False	False	final or absent	True	False
lib/feature/organization/application/multi_store_demo.dart	8	DemoStore	application	False	False	final or absent	True	False
lib/feature/organization/application/multi_store_demo.dart	69	MultiStoreDemoState	application	False	False	final or absent	True	False
lib/feature/organization/domain/entities/organization.dart	24	Organization	domain	True	False	final or absent	True	False
lib/feature/organization/domain/entities/organization_member.dart	34	OrganizationMember	domain	True	False	final or absent	False	False
lib/feature/organization/domain/organization_failure.dart	4	OrganizationFailure	domain	True	True	final or absent	False	False
lib/feature/organization/domain/organization_failure.dart	8	OrganizationNetworkFailure	domain	True	False	final or absent	False	False
lib/feature/organization/domain/organization_failure.dart	13	OrganizationNotFoundFailure	domain	True	False	final or absent	False	False
lib/feature/organization/domain/organization_failure.dart	17	OrganizationValidationFailure	domain	True	False	final or absent	False	False
lib/feature/organization/domain/repositories/organization_repository.dart	7	NewStoreDraft	domain	False	False	final or absent	False	False
lib/feature/promotions/domain/entities/promotion.dart	59	Promotion	domain	False	False	final or absent	True	False
lib/feature/promotions/domain/entities/promotion_engagement.dart	4	PromotionEngagement	domain	True	False	final or absent	True	False
lib/feature/promotions/domain/promotion_failure.dart	4	PromotionFailure	domain	True	True	final or absent	False	False
lib/feature/promotions/domain/promotion_failure.dart	9	PromotionNetworkFailure	domain	True	False	final or absent	False	False
lib/feature/promotions/domain/promotion_failure.dart	21	PromotionUnexpectedFailure	domain	True	False	final or absent	False	False
lib/feature/promotions/infrastructure/dto/promotion_dto.dart	8	PromotionDto	DTO	False	False	final or absent	False	False
lib/feature/qr_scanner/application/nfc_debug_passage_emulator.dart	14	NfcDebugPassageCheck	application	False	False	final or absent	False	False
lib/feature/qr_scanner/application/nfc_debug_passage_emulator.dart	27	NfcDebugPassagePreflight	application	False	False	final or absent	False	False
lib/feature/rappels/application/auto_notification_health_check.dart	41	AutoNotificationHealthReport	application	False	False	final or absent	False	False
lib/feature/rappels/application/auto_notification_health_check.dart	233	_AutoNotifTallySummary	application	False	False	final or absent	False	False
lib/feature/rappels/domain/entities/active_notification.dart	2	ActiveNotification	domain	False	False	final or absent	True	False
lib/feature/rappels/domain/entities/merchant_like_alert.dart	10	MerchantLikeAlert	domain	True	False	final or absent	False	False
lib/feature/rappels/domain/entities/notification_template.dart	10	NotificationTemplate	domain	True	False	final or absent	True	False
lib/feature/rappels/domain/entities/pending_client_row.dart	4	PendingClientRow	domain	True	False	final or absent	False	False
lib/feature/rappels/domain/entities/rappel_alert.dart	14	RappelAlert	domain	False	False	final or absent	False	False
lib/feature/rappels/domain/entities/scheduled_notification.dart	25	ScheduledNotification	domain	True	False	final or absent	True	False
lib/feature/rappels/domain/entities/sent_notification.dart	6	SentNotification	domain	True	False	final or absent	True	False
lib/feature/rappels/domain/rappels_failure.dart	4	RappelsFailure	domain	True	True	final or absent	False	False
lib/feature/rappels/domain/rappels_failure.dart	9	RappelsNetworkFailure	domain	True	False	final or absent	False	False
lib/feature/rappels/domain/rappels_failure.dart	21	RappelsUnexpectedFailure	domain	True	False	final or absent	False	False
lib/feature/rappels/infrastructure/dto/auto_notification_dto.dart	7	AutoNotificationDto	DTO	False	False	final or absent	False	False
lib/feature/rappels/infrastructure/dto/sent_notification_dto.dart	6	SentNotificationDto	DTO	False	False	final or absent	False	False
lib/feature/rappels/presentation/widgets/alertes_section.dart	229	_AlertConfig	presentation	False	False	final or absent	False	False
lib/feature/rappels/presentation/widgets/audience_section.dart	215	_SegmentDef	presentation	False	False	final or absent	False	False
lib/feature/rappels/presentation/widgets/notification_templates_widgets.dart	12	TemplatePick	presentation	False	False	final or absent	False	False
lib/feature/rappels/presentation/widgets/quick_send_section.dart	48	QuickSendGuideKeys	presentation	False	False	final or absent	False	False
lib/feature/rappels/presentation/widgets/quick_send_section.dart	353	_AudienceOption	presentation	False	False	final or absent	False	False
lib/feature/rappels/presentation/widgets/trigger_grid.dart	8	_Trigger	presentation	False	False	final or absent	False	False
lib/feature/storage/domain/storage_failure.dart	4	StorageFailure	domain	True	True	final or absent	False	False
lib/feature/storage/domain/storage_failure.dart	34	StorageFileNotFoundFailure	domain	True	False	final or absent	False	False
lib/feature/storage/domain/storage_failure.dart	9	StorageNetworkFailure	domain	True	False	final or absent	False	False
lib/feature/storage/domain/storage_failure.dart	21	StoragePermissionDeniedFailure	domain	True	False	final or absent	False	False
lib/feature/storage/domain/storage_failure.dart	58	StorageUnexpectedFailure	domain	True	False	final or absent	False	False
lib/feature/storage/domain/storage_failure.dart	46	StorageUploadFailure	domain	True	False	final or absent	False	False
lib/feature/storefront/application/profile_edit_state.dart	26	StorefrontProfileEditState	application	False	False	final or absent	True	False
lib/feature/storefront/domain/entities/business_hours.dart	150	BusinessHours	domain	False	False	final or absent	False	False
lib/feature/storefront/domain/entities/business_hours.dart	109	DayHours	domain	False	False	final or absent	False	False
lib/feature/storefront/domain/entities/business_hours.dart	78	TimeSlot	domain	False	False	final or absent	False	True
lib/feature/storefront/domain/entities/news_photo_engagement.dart	4	NewsPhotoEngagement	domain	True	False	final or absent	True	False
lib/feature/storefront/domain/entities/profile_view_stats.dart	6	ProfileViewStats	domain	False	False	final or absent	False	False
lib/feature/storefront/domain/entities/storefront.dart	3	Storefront	domain	False	False	final or absent	False	False
lib/feature/storefront/presentation/storefront_edit_profile_screen.part.dart	2350	_ProfileGap	presentation	False	False	final or absent	False	False
lib/feature/yuztoo_contact/domain/entities/restons_proches_profile.dart	5	RestonsProchesProfile	domain	False	False	final or absent	True	False
lib/feature/yuztoo_contact/domain/restons_proches_failure.dart	3	RestonsProchesFailure	domain	True	True	final or absent	False	False
lib/feature/yuztoo_contact/domain/restons_proches_failure.dart	7	RestonsProchesNotConfiguredFailure	domain	True	False	final or absent	False	False
lib/feature/yuztoo_contact/domain/restons_proches_failure.dart	12	RestonsProchesPermissionFailure	domain	True	False	final or absent	False	False
lib/feature/yuztoo_contact/domain/restons_proches_failure.dart	17	RestonsProchesUnexpectedFailure	domain	True	False	final or absent	False	False
lib/feature/yuztoo_news/domain/entities/yuztoo_news.dart	15	YuztooNews	domain	True	False	final or absent	False	False
```
