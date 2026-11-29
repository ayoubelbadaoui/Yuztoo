# Release blocker RB-3 — Android client onboarding: evidence ledger

- Branch: `release-blockers` (local, not pushed)
- Base: `677c4fce` (RB-1/RB-2 integrated on `4ab08751`)
- Commit: `55ef527d`
- Device: Samsung Galaxy A17, SM-A175F, Android 17, serial `RFGL71J08NB`
  - 1080×2340 px at 450 dpi, which is 384×832 logical px
  - status bar 100 px, navigation bar 135 px
  - Samsung keyboard 1008 px (358 logical px)
  - all measured with `adb shell wm density` and `dumpsys window`
- Flavor: `dev`, debug build. The test fakes saving and sign-in and never
  starts Firebase. The only network call is the public city search
  (geo.api.gouv.fr).
- Command: `flutter test integration_test/onboarding_flow_test.dart -d RFGL71J08NB --flavor dev --no-pub`

## Samsung runs

| Run | Code | Result |
|---|---|---|
| Before | `677c4fce` (no RB-3 changes) | exit 1: **1 passed, 4 failed** (the merchant case "passed", see F-1) |
| After, run 1 | `55ef527d` | exit 0: **5/5 passed**, no "tap would not hit" warnings |
| After, run 2 | `55ef527d` | exit 0: **5/5 passed**, no warnings |

The reviewer's Pixel 5 emulator passed 2 of 5. On the Samsung, every client
case failed, because of the keyboard (RB-3a).

## Per-defect register

| ID | Kind | Failure | Root cause | Named check | Before | After |
|---|---|---|---|---|---|---|
| RB-3a | **Product** | With the keyboard open on the name step, « Suivant » is entirely behind it. On the device, tapping it does nothing | `Suivant` sits at the end of the scrolling form. With a 358 px keyboard on an 832 px screen, nothing scrolls it into view | `RB-3a Galaxy A17, keyboard open on the name step: « Suivant » is visible above the keyboard and a plain tap moves on` (widget test, Samsung metrics, no `ensureVisible`) | `Expected: <= 473.6, Actual: 513.42` (button bottom vs keyboard top). Device: tap at (192, 501) "would not hit test" | PASS; device 5/5 |
| RB-3b | **Product** | A fast double tap on « Passer cette étape » (date of birth) skips the city step | During the 250 ms cross-fade, the outgoing step ignored taps but the incoming one did not. The date-of-birth « Passer » (y=614.5) and the city « Passer » (y=619) overlap, so the 2nd tap hit the city button | `RB-3b fast double tap on « Passer cette étape » (date of birth) lands on the city step, never past it` (control: `RB-3b control: one tap per step still walks every step`) | `Found 0 widgets with text "Dans quelle ville êtes-vous ?"` (control passed) | PASS; device case passes |
| F-1 | Fixture | "Selecting Héricourt left the test without « Suivant »." The merchant case passed falsely | `pickCity` waited for `find.text(city)`. `find.text` also matches a TextField's text, and the query **is** the city name, so it found the search field at once and tapped it. No city was ever chosen. In the merchant case the final tap landed on the still-open sheet (hit test showed `_RenderBottomSheetLayout…`) | the device cases `full flow with a real city…` and `owner → name → … reaches city; city enables Suivant`. `pickCity` now taps a plain `Text` result and asserts that the sheet closes within 2 s | device: `Found 0 widgets with text "Suivant"` (line 171) | PASS ×2. INSEE code received |
| F-2 | Fixture | "Skipping the city reached a Firebase auth dependency missing from the test setup" | The test faked only the derived `authStateProvider`. The finish path reads `authControllerProvider`, which built the real Firebase-backed controller | the device case `city is optional: « Passer cette étape » works` (which reaches `onComplete` and the saved profile). `AuthRepository` is now faked at the source | host probe of the old composition: `[core/no-app] No Firebase App '[DEFAULT]'` from `authControllerProvider` (providers.dart:102) | PASS ×2, profile saved with `city == null` |

Other checks:
- **Lookup, selection, rendering and timing:** the city service answered on both runs and the commune details (INSEE code) arrived. With a real tap on a result, selection and the « Suivant » label update correctly. The city failure was the finder alone.
- **Product-test boundary:** no test-only branches in production code. No sleeps were lengthened, no taps forced, no assertions skipped. The only new wait is `pumpUntilGone` (bounded at 2 s), which replaced a blind 400 ms pump as the sheet-closed check.

## Fix

- `lib/core/presentation/keep_visible_above_keyboard.dart`: scrolls its scroll area so the child stays on screen when the keyboard opens or grows. It scrolls as little as possible, keeps the field being typed in visible, and leaves manual scrolling alone. Used on the name step's « Suivant ».
- `lib/core/shared/widgets/step_switcher_layout.dart`: new `stepSwitcherTransition`, the same fade, but the step coming in ignores taps until fully shown. Used by the client onboarding `AnimatedSwitcher`.
- `integration_test/onboarding_flow_test.dart`: the F-1 and F-2 fixes.

## Commands and results (`55ef527d`)

| Command | Result |
|---|---|
| `flutter test --no-pub test/feature/client_onboarding/presentation/client_onboarding_device_defects_test.dart` | 3/3 passed (before: 2 failed, 1 passed) |
| existing onboarding / core / merchant onboarding / architecture tests | 280 passed |
| Samsung device runs | 5/5 twice (above) |
| `flutter analyze --no-fatal-infos --no-pub` | exit 1: 0 errors, 8 warnings (unchanged, Worker 4), 268 infos. +1 info: the new test imports `material.dart`, like every test |
| `flutter test --no-pub` | exit 0: 1,749 passed, 1 skipped |

## Not verified / residual

1. **No emulator run.** These runs were on the Samsung only. The reviewer's Pixel 5 emulator result was not re-run.
2. **Keyboard emulated, not real:** RB-3a's widget test uses the measured Samsung keyboard height. The real keyboard opening (its animation and Samsung toolbar) was exercised by the device runs, where `enterText` raises the IME.
3. **Same patterns in merchant onboarding, not fixed:**
   - It uses `stepSwitcherLayout` without the new transition, so the same double-tap mechanism can apply there.
   - Its device case relies on `ensureVisible` and `warnIfMissed: false` taps.
   - These are outside this brief.
4. **Other phones not checked:** other small Android phones and larger text sizes were only covered by the existing host tests (`onboarding_small_screen_test.dart`).
