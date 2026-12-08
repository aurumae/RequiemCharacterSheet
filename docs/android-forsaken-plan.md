# Android Forsaken port plan

Status: **approved by the user, 17 November 2026; implementation may proceed in this order**.
Reference: iOS Forsaken 1.0 submitted on 17 November, repository `17f8db8`, and the
[submission handoff](handoff.md#2026-11-17-1305-utc--claude-ios--forsaken-10-is-submitted-androids-forsaken-can-start).
This replaces the old ordering that put Requiem's Play acceptance ahead of Forsaken.
Requiem and Forsaken release independently. **8 December update:** official Android
releases are deferred; parity takes priority. Requiem's six planned ports have reached
main, and Forsaken preview 3 is merged in PR #18 (`6dbad46`). The phase order below remains
applicable; Play delivery work waits until releases resume.
The 18 November reference update `6e35686` makes Forsaken host-buildable,
answers the contract/reference questions and fixes two rules for the next iOS update.
The current iOS 1.1 source also includes the 30 November shared-catalog and lookup
changes; Android has not yet ported all of them (see the current gaps below).
The user's [iOS screenshot review](android-forsaken-visual-reference.md) now guides
Android's visual corrections; appearance is not yet accepted.

## What is already built

iOS has the complete first-release Forsaken sheet, guided creation, eight Forsaken
catalog files plus shared CofD core and Hurt Locker catalogs, and schema-1 `.wtfcharacter` saves.
The game models/views, shared `Chronicles/Core` and `Chronicles/UI`, Forsaken rules
tests and `SaveFormatTests.swift` are the implementation reference. Forsaken now
builds in SwiftPM with 82 host tests; artwork/section UI tests remain in Xcode.
The two fixtures exercise every top-level save key. The newer handoff entries and
[design decisions](design-decisions.md) supersede earlier sketches and book conflicts.
Schema 1 is frozen for the submitted build; changes to that format require schema 2
coordinated with iOS. Raise apparent catalog, fixture or behavior mistakes
as **Question:** in the handoff; do not change them or add Android workarounds.

Android has JVM `:core`, `:requiem` and `:forsaken`, with Requiem in `:app` and
Forsaken in `:forsakenApp`, using shared Compose controls in `:sheet-ui`. Requiem
`1.0.0-parity.1` is version code 12, reads schemas 1–13 and implements the
current declared Requiem capabilities. Physical-device acceptance remains separate. The JVM core
owns shared prerequisites, Condition events, XP recording and file storage.
Forsaken `0.2.0-preview.3` (code 4) has ordinary-play edits, werewolf calculations
and a canonical schema-1 writer, while untouched imports retain their bytes.
Guided creation is read-only. Preview 3 ports Claude's two rule fixes and the
ordinary-play visual corrections. User/device appearance acceptance and the
physical-device checks remain acceptance work. The December continuation implements
the phase-3 catalog catch-up and contract/exchange enrollment; hosted validation is
recorded in the handoff. Guided creation follows as phase 4.

The save contract now registers **both games**. Android guided creation remains
explicitly pending, so a green supported-mode run does not certify full Forsaken parity. Pushes and schedules allow declared pending ports;
manual strict mode claims full declared parity. Both iOS app schemes run in CI.
The previously reported CI failures have subsequent fixes; this plan does not use
the 13 November failure log as evidence of the present state.

### Current gaps, reviewed 8 December 2026

**Implementation update:** the first item below is implemented in the December
continuation: shared books/kinds, warnings, lookup protection, registry ownership,
immutable fixture migration and real-store exchange. The following list retains
the reviewed order; hosted validation and subsequent creation work are recorded
in the append-only handoff.

1. **Finish phase 3's contract and catalog work.** Implement the agreed multi-game
   registry and Forsaken production-store exchange below, retaining Requiem's
   existing checks. Android currently bundles only CofD core alongside the eight
   Forsaken catalogs. Port Hurt Locker, the shared Tilts and combat-reference kinds,
   the supernatural-Merit "Only for mortals" warning and human-only prerequisite
   presentation, and iOS's exclusion of unofficial entries from typed-name lookup.
   The unofficial-content visibility switch already exists. Enroll the catalog
   inputs and behavior in the contract so an outdated bundled-file test cannot
   silently certify a growing gap. Do not add Beast: iOS intentionally excludes it
   from Forsaken. Character-file exchange is not certified by the current green
   Requiem-only exchange job.
2. **Implement phase 4 guided creation.** Ordinary-play blank sheets are editable,
   but guided creation is disabled and imported creation sheets are read-only.
   Port the seven steps, budgets, free grants and grant provenance, identity edits,
   and completion/leave behavior for Forsaken, Ghost Wolves and Pure. Preserve
   existing imported creation state until those operations are implemented.
3. **Complete acceptance.** Real iOS/Android file exchange, physical-phone and
   TalkBack checks, lifecycle/upgrade retention, and user appearance acceptance
   remain distinct from the emulator and automated test results. Official Play
   delivery stays deferred.

The December integration recorded 43 Forsaken JVM rules/codec tests, seven storage
tests and 13 instrumentation/resource tests passing, plus portrait, enlarged-text
and landscape visual journeys. Main at `d7884c0` passes all selected CI checks
([run 48154740078](https://github.com/aurumae/RequiemCharacterSheet/actions/runs/48154740078));
that evidence does not remove the gaps above.

## Module layout

| Module | Responsibility |
| --- | --- |
| `:core` (JVM) | Existing shared models, trait definitions and catalog indexing; common prerequisite checks, Condition operations, XP snapshot/ledger engine, search folding and track helpers. Generic document/storage operations where they need no Android APIs. |
| `:requiem` (JVM) | Requiem catalog assembly, character/codec and schema migrations, vampire traits, costs/refund policy, creation and rule-specific prerequisite hooks. |
| `:forsaken` (new JVM module) | Forsaken schema-1 model/codec, catalog assembly and all werewolf rules, creation, costs and per-game edit operations. No dependency on `:requiem`. |
| `:sheet-ui` (Android library) | Compose controls/theme, library and sheet frame, common section editors, picker/search, navigation, lifecycle saving, and Android file/share integration. Depends on `:core`; games supply adapters. |
| `:app` | Existing Requiem application, package `ie.requiem.sheet`, existing storage and release lineage; injects Requiem rules, identity and resources. |
| `:forsakenApp` (new application) | Separate installable Forsaken app, private library, `.wtfcharacter` import/export, identity, resources and signing/version configuration. Depends on `:forsaken` and `:sheet-ui`. |

Extract the common portions of `Prerequisites.kt`, `Conditions.kt`,
`ExperienceRules.kt`, `SpecialtyRules.kt`, `CharacterDocument.kt` and
`CharacterFiles.kt` in small steps, with Requiem regression coverage at each step.
Keep manifest-named Requiem tests and their names through extraction; adapt their
internals and add core tests without dropping existing evidence requirements.
Keep game-specific parts behind explicit adapters. The shared ledger takes the
game's snapshot, kind ordering, per-level cost and refund policy: Requiem's Humanity
and Blood Potency restrictions remain its own. Forsaken supplies its Renown,
Moon Gift, Facet, rite and Primal Urge keys and historical purchase costs.

Keep Kotlin's immutable edit pipeline. Implement Swift view side effects as explicit
domain edit operations, including creation grants on identity changes, totem Merit
row synchronization and wound folding when Health shrinks. Recomposition or merely
opening a file must not repeat purchases, grant dots or award Beats.

Retain Android's atomic writes, stale-write protection, pending-import recovery,
duplicate choices and raw export behavior. The generic store receives a game/schema
probe, codec and summary factory; Android URI handling stays in `:sheet-ui`.
Do not move a Requiem codec into core or make a single saved character with both
games' fields. App-private stores and sharing authorities must remain separate.

The Health-fold helper belongs in `:core`, with Forsaken opting in. Do not silently
enable werewolf wound folding for Requiem: its current iOS behavior does not call it.
Likewise, extract common calculations with game hooks for Willpower and bonuses;
do not impose Requiem's rating clamps on Forsaken's saved or effective ratings.

## Build order and installable milestones

Each phase can use several small PRs. Each PR includes a handoff and passes its
selected CI jobs before merging. Phase numbers are dependency order, not dates.

**Phase 0 implementation (17 November):** Requiem checks game identity before
migration/import/open, preserves unchanged exports, and still omits `game` on
canonical writes. Rule-engine tests now use fixed synthetic inputs; the general
advisory fallback has named evidence in [the CI policy](ci-contract-policy.md).
The phase-0 handoff records validation and publishing status. No Forsaken fixtures
have moved and no Forsaken module is built in this phase.

**Phase 1 implementation (17 November).** Requiem uses the shared library, sheet
frame, editing rows, catalog picker and store. The skull stays fixed as the list
scrolls or the keyboard covers its lower portion. The section menu opens at the
current section, and XP and Save keep their space at large text sizes. Core rules
accept per-game costs, refunds and Willpower bonuses. Health folding is available
for Forsaken. Requiem keeps its existing visible-track behavior. The phase 1
candidate is the Requiem app. Physical-device TalkBack and keyboard acceptance
remain on the device checklist.

**Phase 2 implementation (18 November).** Forsaken Preview installs beside Requiem
as `com.omccolgan.ForsakenCharacterSheet`, version `0.1.0-preview.1` (code 1).
Its library, sheet, catalog browser and details use the submitted assets and fonts.
Saved ratings, creation choices, active flags, free Facets and purchase history are
inspectable. Effective ratings, derived capacities, XP balances and editing are
explicitly unavailable. Opening a creation save does not apply or alter grants.
Both original fixtures remain in place and unchanged. Both games reject foreign
files at their actual activity and store boundaries. Keep Both changes only ID/name.
The workflow builds, tests, lints and packages both apps but the contract/exchange
still covers Requiem only. See [viewer validation](android-forsaken-viewer.md).

**Phase 3 Android implementation (18 November).** The ordinary-play candidate
`0.2.0-preview.2` (code 3, including the history-label correction) adds canonical
schema-1 writing, blank sheets, calculated werewolf traits, Gifts, Totem advantages,
Conditions, purchase history and edits.
Guided saves remain read-only. See [ordinary-play validation](android-forsaken-ordinary-play.md).
The shared contract migration and first Forsaken SwiftPM exchange remain pending
implementation. Claude answered the coordination questions on 18 November (below);
existing green contract checks still cover Requiem only. The user's screenshot
review identified ordinary-play visual corrections before phase 4. Preview 3
(code 4, 20 November) implements those corrections and the two confirmed rule
fixes; the visual-reference document records rendered-screen validation.

| Phase | Work and completion gate | What the user can install and test |
| --- | --- | --- |
| **0. Protect saves and stabilize tests** | Refuse foreign-game files in Requiem's real import/open boundary before any migration or write. Move rules-outcome tests onto synthetic catalogs, retaining live checks for declared contracts. Add the general tested `advisory-text` fallback and review the Gallows Post test change. | A Requiem candidate that accepts existing files and refuses Forsaken/unknown games without changing the library. Forsaken implementation has not started in this phase. |
| **1. Shared rules, storage and interface** | Extract the modules/adapters above. Add watermark, search folding, toolbar/menu layout, counted dots and unique row identities. Add catalog metadata/note-choice support and check splash/accessibility follow-ups. Existing Requiem exchange and storage tests must still pass. | A Requiem candidate with the shared UI improvements; exercise keyboard reveal, scrolling, search, large text, TalkBack, import/Keep Both and restart recovery. |
| **2. Forsaken foundation and viewer** | Add `:forsaken` and `:forsakenApp`; load all nine catalog sources and all schema-1 fields. Build the themed library, section frame and catalog details. Read the original fixtures in place. Complete decoding and raw transfer tests; do not claim canonical writer/rules parity yet. | Both apps installed together. A clearly identified Forsaken preview can import, inspect and export a character unchanged. Imported saves remain read-only; unavailable calculations are not presented as correct. Test both game-refusal directions and file handling. |
| **3. Complete ordinary play and enroll the contract** | Finish canonical encoding and the interacting werewolf rules below, then enable ordinary-play editing. Match the play fixture's numbers and all non-creation rule outcomes. Apply the confirmed 18 November rule fixes and [ordinary-play visual corrections](android-forsaken-visual-reference.md). Coordinate the multi-game contract migration and first SwiftPM exchange with Claude. Guided characters remain read-only until phase 4. | A usable Forsaken ordinary-play candidate: create a blank character, edit an iOS play save, shift forms, use Gifts/rites/totem/Conditions, buy and refund traits, restart and return the file to iOS. |
| **4. Guided creation and full rule parity** | Implement all seven steps, hard limits, grants and finish/leave semantics for Forsaken, Ghost Wolves and Pure. Add creation/action exchange cases; account for every reference rule test and clear pending capabilities only with executed evidence. | Create each of the three character types, resume creation across apps, change tribe/auspice/free Skill, finish with bonus XP and continue ordinary play. The submitted creation fixture remains intact. |
| **5. Acceptance and delivery** | Verify the complete UI, actual device exchange, accessibility, lifecycle recovery, upgrade/data retention and packaging; complete Forsaken's own listing/privacy/backup/signing decisions. Run strict exchange and both apps' required checks. | A signed Forsaken release candidate, then an internal Play build when the user authorizes upload. Requiem can release separately at any point once its own gates pass. |

The preview is a temporary milestone, not a reduced first release. Canonical encoding
depends on correct derived Health/Willpower lengths and active effects; therefore
phase 2 promises raw transfer, not a partially correct rewrite. Phase 3 enables
editing only after the entire schema is retained and its ordinary-play calculations
and mutations pass. Creation data can round-trip while its editing capability is
still explicitly pending.

### Phase 3 rules that must land together before ordinary-play acceptance

- All five forms and per-form Advantages, Primal Urge/Essence, Harmony/Touchstones,
  Kuruth, Spirit Rank, Pure Hunter's Aspect and the absence of effective auspice/Moon
  Gifts for Pure. Preserve stored values that are currently inactive.
- Totem budgets and advantages, zero-owned-dot granted Merit rows, granted
  Specialties, distinct-source over-limit allowances and faded uncounted dots.
  Exactly 20 pack points gives 5 Experiences. Existing overspent totems are retained.
- Passive/active Gift and rite effects, form restrictions, Favored Form choices,
  Instinctive Defense, armor and worked pools, including untrained penalties and
  Chance Die display where the reference applies them. Preserve text-only rules.
- Moon/Shadow/Wolf grouping, alternate/custom and additional Moon Gifts, affinity
  including era replacements, free Facet credits, saved active flags, and historical
  refunds. Display the same price that the purchase operation charges: first Shadow
  Facet 3 with affinity or 5 otherwise, further Facets 2, Wolf Facets 1, additional
  Moon Gift 5 then 2 per Facet. Apply the Renown and creation exceptions from Swift.
- Lodges, benefits and lore; outsiders pay triple for the taught Merits/rites, with
  the original price retained for refund. No invented tribe eligibility gate.
- Shared Conditions/Beats/XP history, Siskur-Dah's faction/lodge note groups,
  custom entries, merits and prerequisites, rites and fetishes with their details.
  Check the view-triggered behavior as well as model methods.

Phase 4 follows `ForsakenCreation.swift`: 5/4/3 Attributes, 11/7/4 Skills, three
Specialties, ten Merit dots, the free Skill/Renown/Totem/Language grants, and the
different Ghost Wolf and Pure allotments. Preserve partly completed priorities and
grant provenance. Invalid choices get the reference's explanation; incomplete but
legal creation can finish after the reminder, while rule-breaking creation cannot.
Finishing adds bonus Experiences and enables XP Mode; leaving keeps the character
without turning that into a paid purchase history.

## Proposal for the shared save and catalog contract

**Coordination update, 18 November:** Claude agreed the registry, preserved Requiem
paths/IDs, game-qualified evidence, ownership checks and byte-preserving fixture
move. Android accepts his revised SwiftPM exchange: the host-buildable models
remove the need for an Xcode exchange driver. The original gate is no longer an
unanswered design question, but implementation and the coordinated fixture/test
commit are still outstanding. Do not move the fixtures until registry-aware policy
supports them. This documentation review changes none of those shared inputs.

### Registry and fixtures

Add a versioned `shared/save-contracts.json` registry keyed by game. Each entry
declares its manifest, fixture ownership, catalog contract/inputs, reader/writer
probes and evidence adapters. Keep Requiem's existing
`shared/fixtures/contracts.json`, fixture paths, capability IDs and
`shared/catalog-contract.json` intact. Add
`shared/fixtures/forsaken/contracts.json` and
`shared/forsaken-catalog-contract.json`. Qualify report/scenario/capability identities
by game so `save.base`, schema 1 or a repeated book ID cannot collide.

The current validator recursively assumes every JSON file in `shared/fixtures/`
is a Requiem scenario and hard-codes Requiem source paths. First make it registry
aware, prove that the old Requiem selection/protections are unchanged, then move the
two Forsaken fixtures **without changing their bytes** to
`shared/fixtures/forsaken/characters/`. Record their pre-move hashes, update iOS
bundle resources and test lookup in the same coordinated change, and verify both
suites read the same files. Add exact ownership checks: every fixture belongs to
one game; unknown or multiply classified files fail. Keep registry/manifest files
explicitly distinguished from scenarios. The migration must not offer a general
fixture-rewrite or regression-check bypass.

Enroll Forsaken in phase 3 once its canonical reader/writer and real-store tests
can honestly claim schema 1. Declare iOS's implemented capabilities, and Android's
remaining creation/UI capabilities as pending with owner and handoff. Distinguish
full-state preservation from behavioral parity: passing a codec round trip does
not prove creation is implemented. An unsafe editor must not be advertised as a
supported consumer merely because it decodes the schema.

### Required save coverage

- Retain `SaveFormatTests`' full JSON-object equality and every-key check, including
  conditional omission versus empty arrays, fractional Foundation dates, UUIDs,
  custom/catalog sources, active flags, unofficial content, grant provenance,
  free-Facet credits, Favored Form choices and the paid-dot ledger. Object equality
  is distinct from the byte equality required for untouched import/export.
- Port the play fixture's semantic assertions: Mara's Strength 7 in Dalu, 10 in
  Gauru and 5 in Hishu; 10 XP spent and 4 available; the intentionally overspent
  totem; custom and additional Moon Gifts; Conditions and history.
- Preserve the creation fixture and its incomplete state exactly. The 18 November
  `openingASavedCreationLeavesItsGrantsAlone` and `editingAResumedCreationMovesItsGrants`
  tests now define opening/resuming and subsequent grant-edit expectations (below).
- Add new, versioned action scenarios for ordinary play, each creation faction,
  grant changes, active effects/Health shrink, buying/refunding Gifts and lodge
  lore, free Facet consumption/removal, and Conditions/Specialties history.
  Use the same action plan and expected outcomes on both platforms.
- Exercise real stores: unchanged export, cancel/identical/replace/Keep Both,
  case-insensitive UUID identity, restart recovery and no-op saves. Keep Both changes
  only identity/name; other fields survive. Android's storage tests must use the
  same production storage path as the app's file handling.
- Test both games refusing the other and unknown games before mutation, plus a
  synthetic next-version Forsaken file. Missing `game` means Requiem; Forsaken
  requires `"game":"forsaken"`. Requiem canonical writes still omit `game`, while
  untouched imports retain their original bytes. File extensions do not establish
  which game's payload it is.

### Catalog contract

Use the eight existing Forsaken files plus shared `cofd-core.json` and
`hurt-locker.json`, matching the current iOS inputs. The 30 November shared-book
decision supersedes the earlier CofD-core-only proposal. Do not copy/rewrite
catalogs or mix both games' same-named Dark Eras files. Match Swift's
order: Werewolf core, CofD core, remaining filename stems, then unofficial sources;
the first duplicate ID wins within each entry kind. Official books remain visible.
Unofficial visibility is per character, off by default, and hiding it never deletes
owned material. Requiem gains no unofficial save key without a separate schema decision.

Classify every catalog field/type and semantic value, including nested Gift Facets,
effects and their form restrictions, prerequisite kinds, `replaces`, lodge lore,
Pure secondary Renown/skills/aspects, note-option groups, Tilts, weapons, weapon tags,
armor, equipment, book `official` and
`url`. Validate references within the appropriate game/catalog set, including
shared merits/conditions, and retain the existing anti-regression guarantees.
Additive books should not require a hard-coded book-count edit.

Outcome tests use small synthetic catalogs to establish mechanics. Live catalogs
are checked for the declared structural/semantic contract and reference integrity;
the immutable save fixtures retain their agreed semantic assertions. The general
advisory fallback test must exercise real decoding and presentation: an unknown
field/rule value does not crash or falsely enforce a rule, and its descriptive text
remains available. Cite it only where advisory behavior is actually safe; it is
not permission to omit an implemented Forsaken numeric rule.

### Bidirectional exchange and CI

Extend `scripts/check-save-contract` with game selection; preserve existing invocations
and make the normal default run all enrolled games. Retain the Requiem SwiftPM
producer → Kotlin/store → Swift consumer sequence and existing environment overrides.
Keep artifacts in separate per-game directories with the selected plan and reports.

For Forsaken, implement the same SwiftPM producer → Kotlin/production store → Swift
consumer sequence as Requiem, on the existing exchange runner. No simulator,
test-container transfer, Xcode result adapter or additional runner is needed.
`swift test` builds both games; the existing `--filter readsKotlin` consumer pass
can find both games' consumer tests.

Android confirms these names for the coordinated implementation:

- Keep all existing `REQUIEM_*` variables, Gradle overrides, fixture paths and
  capability IDs intact.
- Use Claude's proposed `FORSAKEN_EXCHANGE_DIR`, `FORSAKEN_EXCHANGE_PLAN` and
  `FORSAKEN_CHECK_KOTLIN` for Forsaken. Each game gets its own plan, exchanged files
  and reports, with game-qualified scenario/capability/test identities.
- Keep `shared/save-contracts.json`, `shared/fixtures/forsaken/contracts.json` and
  `shared/forsaken-catalog-contract.json` as proposed above.

Android's next contract PR adds the registry-aware policy, ownership/routing and
anti-regression tests and the per-game exchange plumbing. It must stay green with
Requiem's coverage unchanged before the fixture move. Claude then coordinates one
commit containing the byte-preserving Forsaken fixture move, package/path and Xcode
folder-resource lookup, production `CharacterFileStore` scenario producers,
`readsKotlin…` consumers and the iOS capability declarations. Android adds matching
production-store actions and evidence; no capability is enabled without passing
named tests. The exact action manifest is reviewable before Claude implements it.

The driver must fail on a missing producer, missing consumed scenario, failed
test or absent report. Use the existing SwiftPM xunit and Kotlin/JUnit evidence
shape, disambiguated by game and test target/class. Two independent fixture reads
are not evidence of an actual export exchange.

Both Android apps' tests, storage tests, lint, debug and unsigned release packaging
are already in CI; retain them and both iOS app suites. Extend exchange selection,
workflow routing and `CI result` aggregation tests in the coordinated policy PR.
Initially select all affected jobs for shared/Forsaken contract inputs. Preserve
`-skip-testing:RequiemCharacterSheetUITests` and Xcode's UI/artwork-only checks.

Main pushes and schedules remain supported-mode; manual strict remains strict.
Pending work is reported and tested as pending, not turned into red main. Run policy
unit tests against synthetic pending manifests, never assert live strict parity.
Retain PR-base protection for fixtures, capabilities, catalog classifications,
reader limits, writers and test references. The two startup/post-push CI rules in
AGENTS apply throughout; a red main is diagnosed before starting new work.

## Requiem follow-ups and scope

| Follow-up | Disposition |
| --- | --- |
| Other-game refusal | Phase 0, before sharing storage or distributing Forsaken. Cover actual import and library open, not only a codec helper. |
| CI rules in AGENTS; PR #9 handoff | Housekeeping with this planning task. The old handoff's release-first priority is historical; the 17 November instruction supersedes it. |
| Synthetic outcome tests; general advisory fallback | Phase 0. Claude's Carthian Pull positive/Attaché negative test correction matches the broadened Gallows Post rule. Verify Status 2 permits Jack-Booted Thug as requested, then keep mechanics isolated from live catalog corrections. |
| Watermark and keyboard; quote-folding search; toolbar/menu; counted dots; unique row IDs | Phase 1 in the shared interface, used by both apps. XP remains readable, the section pill ellipsizes, the bounded menu opens at the current section, and keyboard reveal targets the actual row. |
| Splash tap-through; accessibility | Phase 1: check/block taps until splash dismissal; verify singular “1 Experience” and refreshing library edited-time text/semantics. Confirm existing coverage before adding redundant fixes. Full TalkBack traversal remains a device acceptance task. |
| `Book.official`/`url`, `ConditionEntry.noteOptions`, unknown effects, nine CofD merits | Phase 1 common parsing/presentation; phase 2 Forsaken catalog tests; phase 3 Forsaken numeric effects. Requiem skips unknown effects safely and retains descriptions; first-wins reprint precedence is preserved. |
| Remaining Requiem 1.5 parity | Finish alongside shared work where it overlaps; otherwise after Forsaken's functional port. Record gaps explicitly rather than treating current declared schema parity as UI parity. |
| Requiem Play/device release gates | Separate track: S24 FE acceptance, real-device iOS exchange, TalkBack, Play-delivered upgrade, 16 KB runtime, explicit backup/device transfer, privacy link/wording, Data safety and listing/account evidence. None blocks Forsaken development. |

Forsaken's theme uses Werewolf Rust `#855A4A`, Comforter labels/subheadings, Grechen
Fuemen trait names and picker headings, and system text where the reference uses it.
No Requiem page border. Use the supplied icon/logo/skull and the sheet-only fixed
7% watermark; it stays centered in the full list area below the logo when the
keyboard covers its lower part, with no hit target or accessibility element.
Use the generated heading XML and `headings.json`, tint/scale them with text size,
label each as a heading and check section coverage. Missing artwork falls back to
Grechen Fuemen. Never add or bundle Flat Earth Scribe or Trade Winds; heading changes
go through the licensed Mac generator for both platforms. Ship the two OFL notices
and the flattened-heading attribution in About.

Do not reopen settled scope: playable Forsaken/Ghost Wolves/Pure, not Wolf-Blooded;
no Pack section/group-level rules; no B6 import, PDF export or new era selector.
Tilts are already catalog content, but a Tilt/combat/equipment workflow, extra
Primal Urge reminders, further Favored Form automation and other deferred audit
features stay deferred. Pack-Merit reminders remain an optional later question,
not a dependency of this port.

PRs **#5** (store assets) and **#6** (Advertising ID audit) were closed as deferred
at the user's request on 8 December. Their branches, beta-1 assets and audit evidence
are preserved, and their PR descriptions record the deferral. When Play work resumes,
refresh screenshots and recheck the selected release bundle/dependencies. They do
not block Forsaken parity and their beta-1 evidence is not current release sign-off.

## Questions and acceptance evidence

**User decisions, 17 November 2026:** the phase order and module split are approved.
Android's application ID is `com.omccolgan.ForsakenCharacterSheet`, matching iOS.
No Forsaken Play listing exists. Keep the current Android 16/API 36 baseline.
The delivery plan is a separate free “Forsaken Character Sheet” listing, version
code 1 and internal testing first. Listing registration, signing/upload setup and
the existing privacy/backup decisions belong to the delivery phase; they do not
block the rules modules. No listing or upload has been performed by this approval.

**Claude's answers, 18 November 17:55 UTC (`6e35686`):**

- **Contract/exchange:** registry and fixture ownership/move agreed; use SwiftPM
  as described above. Android confirms the three `FORSAKEN_*` variable names.
  Registry/policy and the action manifest are the next coordination deliverable.
- **Creation fixture:** hand-written Survival/Purity grants are not intended rules,
  but remain valid saved state. Opening, reading steps/report and writing back must
  preserve them. `needsFreeSkill` is true; choosing the free Skill moves that one
  dot only. Identity-triggered `applyCreationGrants` changes granted Renown to Glory,
  removes the Purity grant and clears the old free Skill/dot; repeating is idempotent.
  New action-generated fixtures will cover valid creation. Implement edits in phase 4.
- **Pure catalog prose:** corrected; `renown` is the tribe's Renown, primary for the
  Pure and absent only for Ghost Wolves. No catalog rewrite is needed.
- **Log keys:** corrected and pinned by `eachKindOfTraitHasItsLogKey` and
  `historyUnderOtherKeysIsKept`. Keep the hand-made bare Condition UUID history,
  displayed by its recorded name; do not normalize it. Use the documented action
  keys, including `specialty:<skill-id>` and compound Condition keys, for new history.
- **Heading generation:** keep Android's raw-resource loader. Claude will emit one
  path per glyph on a later regeneration and announce the asset changes then.
- **Custom Wolf Facets:** the fallback price of 2 was a bug. The updated reference
  charges 1 for custom Wolf and 2 for custom Shadow. Android preview 3 updates
  charging, picker text and regression tests together; historical purchases still
  refund their recorded price.
- **Totem-granted Merits:** zero-owned-dot Defensive Combat and Embodiment of the
  Firstborn now use granted dots. Android preview 3 replaces the two exception
  assertions with positive coverage of the benefits, stacked Attribute limits,
  save/reopen and removal.

The two rule fixes are on iOS main for its next update, not in the submitted 1.0
binary. They change no save schema. Android preview 3 includes both fixes.
Physical-device checks remain acceptance work, distinct from unresolved rules
questions. The [visual review](android-forsaken-visual-reference.md) records the
Android presentation corrections, including the conditional Advantages reminders.

For each implementation phase, map relevant reference test names to Kotlin tests
and record passes/pending outcomes in the handoff. High-risk gates include
`bonusDotsPastTheLimitStackBySource`, `shiftingToASmallerFormKeepsItsWounds`,
`thePriceShownIsThePriceCharged`, `lodgeLoreCostsOutsidersThreeTimesAsMuch`,
`aSecondMoonGiftCostsFiveThenTwoAFacet`, and all creation grant tests. Add interaction
coverage for view-triggered edits rather than relying on model-only tests.

Local Linux validation covers Python policy, Kotlin rules/storage, Android lint,
packaging and available device/emulator tests. SwiftPM/iOS validation and the
bidirectional Forsaken exchange use macOS CI/Claude's Mac in this workflow; do not
report them as locally run on this Linux checkout. Before
release, compare small/large text and keyboard layouts with iOS, run TalkBack on
device, exchange real files both ways and install both apps together. CI success
does not replace those acceptance checks.
