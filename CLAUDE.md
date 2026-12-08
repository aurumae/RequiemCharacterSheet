# RequiemCharacterSheet

A character sheet for Vampire: The Requiem 2e. The iOS app (SwiftUI, `RequiemCharacterSheet/`) is the main
version; a native Android port (Kotlin/Compose, `android/`) follows it and is developed by another agent,
GPT-6 Astra.

## Before starting any work

1. Fetch and merge `origin/main`.
2. Check that CI passed on it: `gh run list --workflow save-contract.yml --branch main --limit 1`. If it failed, that
   comes first: fix it if iOS work caused it, and tell the user if it's Android's. If `CI result` says a job was
   `abandoned`, GitHub had no runner for it and nothing is broken: a second workflow re-runs it up to twice, and after
   that `gh run rerun <run id> --failed` does ("When GitHub has no runner" in `docs/ci-contract-policy.md`).
3. Read `docs/handoff.md` from your own last entry onwards, and act on any **Question:** or **Follow-up:**
   addressed to iOS.
4. When you finish a piece of work, append an entry to `docs/handoff.md` following the rules at its top.
5. After each push, watch the run (`gh run watch`) until `CI result` passes. Don't start the next piece of work on
   a red `main`.

## No more than four simulators at once

Never have more than four iOS simulators running at the same time on the user's Mac (the user's rule, 8 December 2026:
more than that took every CPU core and left the laptop unusable).

- The limit is on the total. Count simulators that are already booted, the ones subagents and background commands
  start, and the clones Xcode makes for parallel testing. `xcrun simctl list devices booted` shows what is running.
- Run `xcodebuild test` on one simulator with `-parallel-testing-enabled NO`, as CI does, and run the schemes one after
  another. If parallel testing is worth it, cap it with `-parallel-testing-worker-count 4` (and
  `-maximum-concurrent-test-simulator-destinations` when there are several destinations), with nothing else running
  beside it.
- When subagents need simulators, split the work at most four ways and put this rule in each brief.
- Shut down the simulators you booted when you finish: `xcrun simctl shutdown <udid>`.

## iOS goes first

New work is done on iOS and ported to Android afterwards, so iOS is often ahead. The Android port of Forsaken
doesn't start until the iOS app has been submitted to the App Store. CI must stay green all that time: a red
`main` should mean something is broken, never that Android hasn't caught up.

- `swift test` runs `scripts/check-policy`, the contract check CI runs before anything else. If it fails, fix the
  contract in the same commit as the change that broke it.
- `shared/fixtures/contracts.json` names tests in `RequiemCharacterSheetTests/`. If you rename or remove one,
  change the name there too.
- A new Requiem save field, schema version, fixture, catalog field or catalog rule value has to be declared:
  supported on iOS, and pending on Android with a link to the handoff entry. Follow "Adding an iOS feature before
  its Android port" in `docs/ci-contract-policy.md`. Never mark Android as supporting something it hasn't ported.
- Adding catalog entries is safe for Android; changing an existing one may not be, because Kotlin tests assert
  rules outcomes from the live catalogs. Before changing an entry, search `android/*/src/test` for its id and the
  ids it lists. Update any expectation the change makes wrong in the same commit, and say so in the handoff.
- Forsaken is enrolled through `shared/save-contracts.json`, with its own
  `shared/fixtures/forsaken/contracts.json` and `shared/forsaken-catalog-contract.json`.
  The original fixtures moved unchanged to `shared/fixtures/forsaken/characters/`.
  New save/catalog fields and rules need declarations as for Requiem; keep Android
  capabilities pending until their named behavior tests pass. Guided creation is now
  enrolled with four production-store action scenarios. Schema 1 is frozen:
  a new saved key needs the next schema and a new fixture. Never rewrite an existing fixture.
- The Android tests run on this Mac too. `scripts/check-save-contract` does everything CI's exchange job does: the
  policy check, `swift test`, both games' Android rules and storage tests and the save exchange both ways.
  Run it before pushing a change to anything shared or to `android/`. To run only Android's tests:
  `android/gradlew -p android :core:test :requiem:test :forsaken:test :app:testDebugUnitTest :forsakenApp:testDebugUnitTest`. Lint, the APK build and the
  emulator UI tests still run only on GitHub or on Astra's machine.

## Shared with Android

Catalogs (`RequiemCharacterSheet/Catalogs/`), fonts (`RequiemCharacterSheet/Fonts/`), the character save
format with `shared/fixtures/`, `Package.swift`, `scripts/` and `.github/workflows/` are used by both apps. So are
Forsaken's: `ForsakenCharacterSheet/Catalogs/` and `Fonts/`, its save format and fixtures, and
`shared/forsaken-headings/`.
Changes to them need a handoff entry saying what Android must follow up.

The Chronicles of Darkness books every game shares (`cofd-core.json`, `hurt-locker.json`) are in Requiem's catalog
folder and inside the contract. Forsaken reads them too: a new one goes in `Catalog.sharedBooks`
(`ForsakenCatalog.swift`) and in both targets' resources in the Xcode project. `docs/shared-catalog-format.md` has
the format, and the kinds every game reads from them. `beast-the-primordial.json` is another game's book, there for
the Merits other kinds of character can come to take; only Requiem reads it so far (same document).

An unofficial book (`"official": false` in its `book`) is hidden until a character switches Unofficial Content on,
and its entries are never matched by a typed name. Start its file name with `unofficial-`, so that it sorts after
every official book by file name as well: Android still orders books that way. When it rewrites something from another
book, add its version under a new id and leave the original alone (`docs/design-decisions.md`).

`swift test` builds both apps' `Models/`, Requiem's `Persistence/`, `Chronicles/Core/` and the unit tests on macOS, so
keep UIKit and SwiftUI out of those. Forsaken tests that need the app's views or artwork go in
`ForsakenCharacterSheetTests/SheetSectionTests.swift`, which the package leaves out and only Xcode runs. Run
`swift test` as well as the Xcode tests.

## Design decisions

`docs/design-decisions.md` records product decisions that both apps follow. One example is that official options are
always grouped by book, with no way to turn books off. Read it before adding content or lists, and add new
decisions there when the user makes them.
