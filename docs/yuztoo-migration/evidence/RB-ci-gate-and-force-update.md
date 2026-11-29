# Release blocker RB-4 — CI analyzer gate and update-gate recovery: evidence ledger

- Branch: `release-blockers` (local, not pushed)
- Base: `0616f867`
- Commits: `214762ab` (RB-4a), `ac934490` (RB-4b)
- SDK: Flutter 3.50.1, the pin in `.github/workflows/qa.yml`. Lockfile enforced.

## RB-4a — `flutter analyze --no-fatal-infos` (the CI step)

| | Exit | Errors | Warnings | Infos |
|---|---|---|---|---|
| Reviewed SHA `4ab08751` | 1 | 0 | 8 | 267 |
| After `214762ab` | **0** | 0 | **0** | 269 |
| Integrated `ac934490` | **0** | 0 | 0 | 270 |

The infos went up by 3, all from new test files importing `material.dart`, which is deprecated project-wide. Infos don't fail CI. No analyzer option, exclusion or `// ignore` was added for these warnings.

| Warning | Where | Fix |
|---|---|---|
| `invalid_use_of_protected_member` ×1 | `storefront/presentation/widgets/day_row.part.dart:169`: a UI extension called `setState` | `_DayRowState._clearOtherDays()` owns the state change. The extension calls it |
| `invalid_use_of_protected_member` ×5 | `yuztoo_contact/presentation/yuztoo_contact_edit_screen.part.dart`: `_pickAndUploadPhoto` and `_save`, in a UI extension | Both methods moved unchanged into `_YuztooContactEditScreenState`. The extension only builds UI |
| `unused_element_parameter` | `test/feature/discovery/domain/discovery_merchant_search_test.dart:8` | Removed `displayName`. It was never passed and never forwarded |
| `unused_element` | `test/feature/onboarding_small_screen_test.dart:26` | Removed the unused `_scaled` helper |

No test covered the moved code, so characterization tests were added. They pass before **and** after the change, checked by running them against the old files:
- `DayRow — « Aucun » clears the other days chosen with « Tous »`
- `yuztoo_contact_edit_screen_test.dart`: `Enregistrer saves the edited profile` and `invalid e-mail is refused without saving`

## RB-4b — a confirmed mandatory update survives a failed installed-version re-read

| | |
|---|---|
| Production path | `ForceUpdateGate` ← `forceUpdateDecisionProvider` ← `installedAppVersionProvider` ← `installedAppVersionReaderProvider`, refreshed by `refreshForceUpdateProviders` on resume |
| Root cause | On a failed re-read, the decision provider returned `AsyncValue.error(e)` without the previous value. The gate uses `valueOrNull`, saw `null`, and rendered the app |
| Fix | The decision uses the last successful installed read (`installedAsync.valueOrNull`) through a failed re-read. With no successful read yet, a failure stays an error, so the gate fails open |
| Named regression | `RB-4b confirmed block → resume → installed-version read fails: the block stays` (`test/feature/force_update/force_update_installed_read_failure_test.dart`) |
| Precondition asserted | Installed 81 < floor 100, the block is confirmed, and the re-read ran and failed (`reads >= 2`) |
| Before | `Found 0 widgets with text "Mise à jour requise"`: the app was shown |
| After | PASS: still blocked, `decision.required == true` |
| Controls (pass before and after) | first launch with the version unreadable → app opens (fail open); block, failed re-read, then a fresh released config → app opens; block, then a verified build at the floor → app opens; block, failed re-read, then a successful re-read below the floor → still blocked |
| Defensive | `package_info_plus` caches its first successful read, so the shipped app isn't expected to hit this. The test fakes the reader at its injectable boundary |

## Commands and results (`ac934490`)

| Command | Result |
|---|---|
| `flutter analyze --no-fatal-infos --no-pub` | exit 0: 0 errors, 0 warnings, 270 infos |
| `flutter test --no-pub test/feature/force_update` | 30/30 passed |
| `flutter test --no-pub` | exit 0: 1,757 passed, 1 skipped |

## Not verified

- **CI not run:** GitHub Actions was not run. The analyzer command is CI's own, run locally with the same Flutter pin.
- **No device check for RB-4b:** it was not exercised on a device, because the package's caching makes the failure unreachable there.
