# W09 — App-shell decomposition: evidence ledger

- Branch: `migration-code`
- Base: `ff194ff2` (end of W08)
- Commits: `bfe3f9dc` (step 0: tests + fixes), `c766f073` (step 1),
  `bad4d7a2` (step 2), `1133a6a3` (step 3), `52a19dc1` (step 4),
  `b35b6277` (step 5), plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0
- Integrated verification: clean detached worktree at `b35b6277`, i.e.
  committed code only (see "Working tree" below)

## Owning library, before / after

| | Before | After |
|---|---|---|
| `main.dart` + `main_shell_state.part.dart` | 175 + 3,150 = **3,325** | 149 + 2,006 = **2,155** |

New libraries (1,990 lines):

| File | Lines | Role |
|---|---:|---|
| `core/presentation/shell/shell_frame.dart` | 80 | AnnotatedRegion > PopScope > Scaffold > status strip + optional SafeArea > EdgeSwipeBack, bottom nav |
| `core/navigation/shell_chrome.dart` | 180 | per-screen background, system bar style, own-SafeArea set |
| `core/navigation/shell_navigation_policy.dart` | 315 | bottom nav, edge swipe (exhaustive), typed system back, tab targets, legacy commands |
| `app/presentation/shell_screen_builder.dart` | 390 | exhaustive `ScreenId` switch, pure construction, `ShellScreenHost` operations |
| `core/infrastructure/shell_link_source.dart` | 269 | App Links, NFC handler (owner-safe), FCM, banner taps → typed `ShellIntent` / `ShellPush` |
| `core/infrastructure/pending_vitrine_store.dart` | 53 | persisted pending shop link (same keys, 24h, future = expired) |
| `core/application/pending_vitrine_controller.dart` | 91 | in-memory + persisted hold, frame / 400 / 1200 ms retries |
| `app/application/session_route_resolver.dart` | 304 | role / profile lookups, retries, fallbacks, recovery → typed `SessionRoute` |
| `feature/loyalty/application/merchant_validation_coordinator.dart` | 294 | passage push / live queue decisions → `ValidationSheetRequest` |
| `feature/auth/core/domain/repositories/session_role_store.dart` | 14 | session-role port |

The State keeps: framework lifecycle and subscriptions, `_shellBodyKey`
(allocated once), the per-screen `ValueKey`, the AnimatedSwitcher and the
client celebration overlay wrap, navigation state (`_authScreen`,
`_nestedStack`, `_activeTab`, `_role`), routing-run ownership, the
OTP / password values, dialogs, role switching, sheet presenters.

## Test harness

`test/shell/shell_harness.dart` pumps the **production** `YuztooApp` /
`_RootShell`: Firebase core mocked (`setupFirebaseCoreMocks`), a real
`AuthController` on a test-controlled auth stream, role lookups held open per
uid until released (controlled events, no wall-clock sleeps), fake signup
checks, a fake push-token service and an ordered side-effect log, fake
Firestore, fake app_links platform channels (cold-start link on the stream
and from `getInitialLink`), a fake BLE notifier. New dev dependency:
`firebase_core_platform_interface` (pubspec.lock label only, same 8.1.1).

## Proven bugs (failed on the old shell, pass now)

| ID | Bug (user impact) | Named check | Baseline | After |
|---|---|---|---|---|
| W09-D1 | Android NFC method handler never removed: a disposed shell kept answering native taps | `W09-D1 a disposed shell leaves no NFC handler behind` | FAIL `Expected: null Actual: _ByteDataView` | PASS |
| W09-D2 | Sign-out while the role lookup was running: the signed-out user was sent to the **previous account's** client onboarding | `W09-D2 sign-out while the role lookup is still running → role selection …` | FAIL `Found 0 widgets with text "Bienvenue : qui êtes-vous ?"` (screen showed « Bienvenue … espace client … Commencer ») | PASS |
| W09-D2b | A late lookup for the previous account (no profile) **signed out the account that had just signed in** | `W09-D2b another account signs in mid-lookup → the stale lookup never signs the new account out` | FAIL `Expected: <0> Actual: <1>` (sign-outs) | PASS |
| W09-B1 | Android back on Google profile completion: authenticated user with **no profile** landed on client home | `W09-B1 back on Google profile completion stays in the completion flow` | FAIL `Found 0 widgets with type "OAuthCompletionScreen"` (« Mon carnet » shown) | PASS |
| W09-B5 | Android back while a new account was still being routed (splash): client home before onboarding | `W09-B5 back while the new account is still being routed (splash) …` | FAIL `Found 1 widget with text "Mon carnet"` | PASS |
| W09-L1 / L1b | app_links ≥ 6 delivers the cold-start link on its stream **and** from `getInitialLink()`; the second copy re-opened the shop after the user had left it | `W09-L1 … opens the shop once (no re-open after leaving it)`, `W09-L1b getInitialLink answers first, the stream copy comes late …` | FAIL `Expected: false Actual: <true>` (both) | PASS |

Fixes: owner-checked NFC handler removal (a replaced shell is disposed after
its successor's initState); every `_handleAuthenticatedUser` run checks after
each await that it is still the latest run for the signed-in uid (superseded
/ other account → stop with no side effect; signed out → role selection,
since the Unauthenticated branch deliberately waits during splash routing);
system back stays on OAuth completion, splash and the loading surface (like
the other wizards); the link source drops the single duplicate cold-start
delivery.

Baselines: step-0 tests on the unchanged shell; B1/B5 on `c766f073` (back
logic untouched since the base); L1/L1b on the pre-step-3 shell (lib files
set aside, tests unchanged). Logs in the session scratchpad.

## Preserved behaviour (pass before and after)

| ID | Case |
|---|---|
| W09-C1 | real signup → OTP, digits typed, account authenticated mid-OTP (celebration overlay wraps the body): **same OTP State**, digits intact |
| W09-C1b | system inset change mid-OTP (status strip inserted beside the body) + authentication: same State |
| W09-C2 | current account without a profile: push token cleared **before** sign-out, then role selection |
| W09-D1b | shell replaced: the new owner's NFC handler survives the old dispose |
| W09-D2c | repeated same-uid emissions mid-lookup: one destination, no sign-out |
| W09-D2d | brief signed-out tick during routing: no bounce to role selection |
| W09-B2..B4 | back: signup → its opener; role selection stays and never exits (`SystemNavigator.pop` not called); OTP → login |
| W09-L2 | sign-in while a link is pending: shop opens once routing is done, persisted link cleared |
| W09-L3 ×3 | persisted link fresh (1h) opens; 25h old and future timestamp are dropped and removed |
| W09-L4 | scanning the same shop again later (warm) still opens it |
| W09-V1 | merchant BLE reconnect on resume: one detection listener; pause stops BLE and the listener |
| existing | `main_shell_body_reparent_test` (positive + negative harness), onboarding routing edge cases, OAuth post-signup routing, dual profile, deferred vitrine link, onboarding link policy, navigation button suites, active validation sheet, BLE proximity notifier |

Equivalence of moved logic against the old code (old source pasted verbatim
into temporary tests, not committed):

- `ShellChrome.of` == old build chrome for **252** screen × bottom-nav × role
  combinations.
- `ShellNavigationPolicy.systemBack` vs old `_handleSystemBack` over **774**
  screen × nested × role × auth combinations: identical except **6**, all
  the B1/B5 fix (authenticated with a role on splash, the null loading
  surface, OAuth completion). Bottom nav / edge swipe: **387** identical.
  Tab targets and all legacy commands identical.

New unit tests: `shell_chrome_test` (5), `shell_navigation_policy_test` (9),
`pending_vitrine_store_test` (4), `pending_vitrine_controller_test` (4),
`shell_push_decode_test` (3), `session_route_resolver_test` (12: retries,
timeouts never sign out, fresh OAuth 10 reads, 3 s poll, clear-before-sign-out
order, pending gate, staleness after lookup and between token cleanup and
sign-out, fail closed), `merchant_validation_coordinator_test` (9: duplicate
push + queue, recycled client doc, next queued session, switch-away with a
sheet open, BLE / expired skip, auto-confirm, push role switch + 8 × 400 ms
polling, dropped pushes, BLE detection policy).

## Steps

0. **Tests + defects** — production harness, C/D tests, NFC owner-safe
   removal, routing-run ownership; `main.dart:78` duplicate import removed.
1. **Frame** — `ShellFrame` + `ShellChrome`; wrapper order, overlay style,
   PopScope / edge swipe, status strip and SafeArea rules unchanged.
2. **Navigation** — typed back decision, exhaustive edge-swipe switch,
   bottom nav, tab targets, command map; `buildShellScreen` exhaustive over
   `ScreenId`, every interaction a named `ShellScreenHost` operation
   (closures became State methods). B1/B5 fixed.
3. **Links / platform subscriptions** — `ShellLinkSource` (one subscription
   per source, owner-safe NFC handler, typed push decoding at the boundary),
   `PendingVitrineStore`, `PendingVitrineController`. Background FCM handler
   registration stays in startup. L1 fixed.
4. **Session resolution** — `SessionRouteResolver` with injected role /
   profile reads, session-role store, token cleanup and sign-out; the shell
   applies the typed route. `SessionRoleStore` port replaces the concrete
   cache in the shell.
5. **Validation / BLE** — `MerchantValidationCoordinator`; the shell keeps
   the queue subscription, BLE start/stop and the presenters.

## Commands and results

| Command | Result |
|---|---|
| production shell tests on the old shell (baselines) | D1, D2, D2b, B1, B5, L1, L1b fail as above; all others pass |
| `flutter test --no-pub test/shell/shell_production_test.dart` after step 5 | 22 production tests pass |
| audit-named shell suites + new tests (each step) | all pass (82 → 101 → 106 → 374 incl. auth → 496 incl. loyalty) |
| `flutter test --no-pub` (clean worktree at `b35b6277`) | exit 0, **1,698 passed**, 1 skipped. 68 new W09 tests (22 production + 46 unit). W08's 1,632 was counted in the main tree, which also holds untracked test files; the same run in the main tree now gives 1,703 |
| `flutter analyze --no-pub` (same worktree) | **0 errors, 9 warnings** (W08: 10; `main.dart:78` duplicate import fixed; all 9 outside W09 files), 267 infos (+4 net: the new widget/test files import the project-wide deprecated `material.dart`) |

## Intentional behaviour differences

1. The fixes above (D1, D2/D2b, B1/B5, L1/L1b).
2. A routing run superseded by a newer emission stops silently instead of
   routing a second time (same final screen, D2c).
3. A merchant validation sheet that closes after the queue listener was
   stopped (role loss / sign-out) no longer re-runs the queue. Before, it
   re-ran with the handled set already cleared, so the same session could
   re-open over the client shell. **Not proven on the old shell** (no
   production harness for the merchant queue); covered by the coordinator
   test only.
4. Cold start with a non-vitrine initial link and a held shop link: the
   held link is tried immediately instead of on the next-frame retry.

## Public API changes

- New: `ShellFrame`, `ShellChrome`, `ShellNavState`, `ShellBackDecision`
  (+ 5 subclasses), `ShellNavigationPolicy`, `buildShellScreen`,
  `ShellScreenHost`, `ShellOtpArgs`, `ShellLinkSource`, `ShellIntent`
  (+ 3), `ShellPush` (+ 7), `PendingVitrineStore`,
  `PendingVitrineController`, `SessionRouteResolver`, `SessionRoute`
  (+ 4), `SessionRoutingHints`, `MerchantValidationCoordinator`,
  `MerchantValidationShell`, `ValidationSheetRequest`, `SessionRoleStore`,
  `sessionRoleStoreProvider` (auth/core/application/providers.dart, which
  also exports `SessionRoleStore`).
- `RoleCacheService implements SessionRoleStore` (no signature change).
- `YuztooApp`, `AppBootstrap`, `ScreenId`, `UserRole`, persisted keys and
  every screen constructor unchanged.

## Handoffs / integration notes

1. **RoleCacheService export not retired yet.** Signup (`signup_screen`,
   its part), OTP (`otp_screen`, `otp_screen_flow.part`), login
   (`login_flow_controller`, `login_screen`) still read
   `roleCacheServiceProvider` / the `RoleCacheService` type, and use members
   outside the port (pending signup city, force-merchant hint, clear). Their
   owner should move role save/read to `sessionRoleStoreProvider`; the other
   members need their own ports (audit §6: do not merge the role cache with
   the other preference stores). Coordinate with W10 Foundations.
2. `firebase_core_platform_interface` added as a dev dependency for the
   harness (W01 toolchain owner informed by this note).
3. `_oauthCompletionReturnScreen` on the "profile still pending" route is
   always signup (the run starts on splash) — preserved as is.

## Working tree (not W09)

During step 5 another session modified, **uncommitted**: `.firebaserc`
(dev → `yuztoo`), `firebase.json`, `android/app/src/dev/google-services.json`,
`ios/Runner/firebase/dev/GoogleService-Info.plist`, Firestore providers
(`appFirestore()`, named `yuztoo-dev` database) and 7 lib files, plus
untracked `lib/core/infrastructure/app_firestore.dart` and its test. None of
it is in the W09 commits; W09 was verified in a clean worktree without it.

## Unverified / residual

1. **No on-device run.** With the uncommitted change above, the dev flavor
   currently points at the **production** Firebase project (Auth is
   project-wide), so a dev-flavor run on the Samsung would sign into prod
   Auth. Skipped on purpose.
2. Difference 3 is reasoned, not proven on the old shell.
3. `ShellLinkSource` is exercised through the production tests (L1–L4, D1,
   D1b), not in isolation (FirebaseMessaging statics). The deferred
   install link (Play referrer / clipboard) is not exercised by the harness
   (it starts as a returning install).
4. The shell part (2,006 lines) still holds role switching with its
   dialogs (~250 lines), the host operations (~300), vitrine opening,
   notification prompts, BLE start/stop and lifecycles — State-owned by the
   brief's rule; further splitting is optional.
5. Pinned as current behaviour, worth a product look: back on the OTP code
   screen goes to **login**, even when the user came from signup (W09-B4).
