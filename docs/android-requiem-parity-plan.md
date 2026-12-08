# Requiem Android parity follow-up

Status: items 1–6 implemented in order on 8 December 2026, targeting current iOS
behavior at `3644f83` (Requiem source 1.6). Candidate: **1.0.0-parity.1 / code 12**.
All eight Requiem capabilities are now supported in the contract. Integrated
validation and candidate acceptance are recorded below; physical-device acceptance
is separate from automated evidence.

The user has deferred official Play Store releases and made Android parity the
priority, starting with Requiem. Store listing, production access, release signing
and delivery work do not gate this plan. Keep existing characters safe and retain
functional device checks. Forsaken's unfinished PR #18 and its port remain separate.

## Existing foundation

Ordinary play, guided creation, Conditions, XP accounting, book-grouped pickers,
schema 1–12 reading, conditional 10/11/12 writing (extended to 13 by item 2) and real-store save exchange are
already implemented. The shared core, watermark, search normalization, toolbar and
section-menu work are also in place. The November
[parity plan](android-current-parity-plan.md) is a completed historical baseline.
Do not rebuild those features; include them in regression checks.

The starting contract listed eight pending Requiem capabilities. The audit also
confirmed an identity-selection bug (fixed by item 1): the picker passes a display name to the edit
layer, and details and selection highlighting likewise resolve/compare names.
Duplicate clan/bloodline names across books can therefore select or describe the
wrong entry. A complete UI parity review remains part of acceptance, beyond the
contract's rules and saved-data coverage.

## 1. Preserve exact catalog choices and custom text

- Pass the selected catalog ID through identity actions, details and selected-row
  state. Apply the distinction consistently to catalog-backed identities and
  other choice/edit paths, preserving plain-string Mask/Dirge storage on iOS.
- Keep official name matching where iOS uses it, but exclude unofficial entries
  from name lookup and legacy/custom-text linking, even with unofficial content on.
  Explicit catalog IDs remain resolvable regardless of picker visibility.
- Test same-named official/unofficial clans, bloodlines from both None More Dark
  books, and typed/imported custom names. Verify save/reopen, source citations,
  selected-row highlighting and details retain the actual chosen entry.
- Do not guess which book an already-mislinked character meant. Preserve existing
  saved IDs and all published catalog IDs. Tell iOS when unofficial name linking
  is fixed so the temporary Cursed (Sunnikuse) display name can be reconsidered.

This accompanies `catalog.unofficial-books`; ID-safe selection is an additional
regression fix, not a ninth declared capability.

## 2. Unofficial content and schema 13

Covers `save.unofficial-content` and `catalog.unofficial-books`.

- Add the per-character Unofficial Content switch at the foot of Character, off
  by default, using iOS's description and saved `showsUnofficialContent` key.
- Read schema 13. Write it only when the switch is on; otherwise retain conditional
  10/11/12 output and omit the false key. Continue refusing newer schemas safely,
  using the existing v14 future fixture after support is promoted.
- Sort official books first and unofficial books last, marking the latter
  “(Unofficial)”. Filter every chooser, search, recent Conditions, Mystery/Add Coil
  menu and relevant qualifier list. Official books always remain visible.
- Switching off hides choices without deleting or disabling owned content. Match
  iOS's Covenant Status exception: an already-selected unofficial covenant remains
  available as a qualifier even when its book is hidden.
- Preserve raw untouched exports, Replace, Keep Both, dates and historical XP.
  Test switch changes with Conditions/history and elder banes; exchange the existing
  v13 unofficial fixture and switch-on/off writer cases through both real stores.

## 3. Bloodline mechanics and access

Covers `rules.bloodline-lineage`.

- Honor `countsAs` for bloodline prerequisites and bloodline-specific Disciplines.
- Honor `clanDisciplinesExcept`: combine the bloodline's listed Disciplines with
  the clan's remaining ones. Distinguish an absent field from an empty list (the
  latter keeps all clan Disciplines). Use the result for in-clan lists, creation
  rules and XP costs, retaining historically paid refund amounts.
- Honor a Mystery's `bloodline`: show Coils for qualifying characters outside the
  Ordo Dracul, remove inappropriate Status/creation warnings, and warn other
  bloodlines. Preserve the existing chosen-Mystery pricing rules.
- Cover both None More Dark books, including equivalent bloodline versions,
  changing clan/bloodline, creation and later advancement.

## 4. Sorcery and casting details

Covers `rules.necromancy`, including other Disciplines using the same fields.

- An absent ritual covenant means no covenant/Status requirement. Remove the empty
  “Learning rituals requires … Status 1” warning and Learned with line for
  Necromancy and Suikast; match creation eligibility as well as ordinary play.
- Show Necromancy's Humanity-7 breaking-point rule without inventing automatic
  Humanity loss. Preserve Suikast's existing Humanity-cap behavior.
- Show each rite's Material focus and Sacrifice. Match iOS's casting-cost details:
  2 Vitae with a focus, 1 with only a sacrifice, otherwise the existing rules.
- Retain free rituals per Discipline dot, paid extra rituals and historical refunds.

## 5. Beast and other-template Merit access

Covers `rules.template-merits`.

- Evaluate the `template` prerequisite rather than leaving it as unchecked text.
  Match “Only for Beasts” and iOS's unavailability treatment: a hard constraint
  during guided creation and an advisory warning during ordinary play.
- A clan or bloodline's `templateAccess` grants only the named Merits for the named
  template. Match grant-source wording and removal when identity changes.
- Do not inherit these grants through `countsAs`. Hiding an unofficial book does
  not remove a retained bloodline or its grant. Test Galloi/Kallisti Striking Looks
  (Advanced) and Agonistes Eidetic Memory (Advanced), plus characters without access.

## 6. Remaining catalog and presentation coverage

Covers `catalog.bloodline-gifts`, `catalog.style-tags` and `catalog.combat-reference`.

- Show bloodline Gifts in picker summaries/details, including the gift's page.
- Show Merit Style Tags. Verify every Style maneuver appears when several share a
  rating. Android currently iterates the maneuver list and renders blocks without
  rating-based keys; inspect/test that behavior before changing it.
- Decode/index Tilts, weapons, weapon tags, armor and equipment from shared books,
  matching their full contract data. Neither iOS sheet uses these yet: this does
  not add combat tools, equipment management or a new combat screen.
- Review book headings, unknown Merit categories, citations, warnings and detail
  order against current iOS. The new JSON files already enter Requiem's build;
  missing mechanics must not be mistaken for missing catalog downloads.

## Acceptance

Promote each pending capability only with named passing evidence in the shared
contract. Use fixed synthetic catalogs for rule outcomes and the real catalog for
inventory, resource and declared-contract coverage.

Run the relevant Kotlin rules/storage checks, policy and actual Swift/Kotlin
producer/store/consumer exchange; at completion, `scripts/check-save-contract
--strict` must pass with zero pending Requiem capabilities. Preserve older saves,
unknown IDs, paid-dot history, duplicate-import behavior and future-file rejection.
Keep the GitHub iOS UI-test exclusion intact.

Build/lint and exercise the new UI plus the affected creation, purchase/refund and
transfer flows. Compare current iOS states at normal and large text, narrow width
and landscape, including keyboard, dialog recreation and accessibility. Run shared
component regressions for Forsaken when core/UI code changes. Do an in-place local
Android update and a focused real-device/iOS exchange check before claiming full
device parity. These checks do not require a Play Store release.

The deliverable is an installable parity candidate with recorded test evidence,
not a store submission. Version/signing should preserve the intended local upgrade
path and be established when packaging, without making Play Console access a
dependency. Reassess newer iOS handoffs at each milestone.


## Implementation record

All six items were implemented in order:

| Item | Implementation commit | Result |
| --- | --- | --- |
| 1 | `c65092c` | Exact catalog choices and protected custom-name linking. |
| 2 | `1f62798` | Unofficial-content visibility and conditional schema 13. |
| 3 | `4c49844` | Bloodline lineage, inherited Disciplines and Mystery rules. |
| 4 | `4a7a489` | Covenant-free sorcery, Humanity reminder and ritual costs. |
| 5 | `785cdb4` | Scoped template-Merit grants and creation enforcement. |
| 6 | `641ecdd` | Gifts, Style Tags, alternative maneuvers and reference catalogs. |

`30ca447` packages the candidate and adds integrated acceptance coverage. `ac0273d`
fixes the shared landscape search layout and completes the Swift test export for
all 18 catalog categories. No iOS production code, source catalog IDs or fixture
bytes were changed. PR #20 includes the planning documentation from PR #19; Forsaken
PR #18 remains separate.

The candidate is debug-signed with the existing local key. Its source is `ac0273d`;
artifacts, checksums and test evidence are archived outside Git in
`AndroidBuilds/ac0273d/`. Official Play releases remain deferred.


## Validation and remaining device acceptance

Local checks on the final implementation:

- 149 JVM tests pass: 82 Requiem rules, 13 Requiem storage, 41 Forsaken rules,
  7 Forsaken storage and 6 core tests. Strict policy passes all 17 tests with
  12 books, 16 shared scenarios, 18 catalog categories and zero pending Requiem
  capabilities.
- Both apps build debug APKs/test APKs and unsigned release bundles. Debug and
  release lint report zero errors; the existing SDK/dependency-update warnings
  remain (8 Requiem, 7 Forsaken).
- The full Requiem instrumentation suite reports OK (38 cases, including two
  opt-in upgrade cases skipped). The five parity cases and existing visual journey
  also pass at 150% text/366 dp width and in landscape (6 cases per profile).
- All 10 Forsaken instrumentation cases pass at both normal and 150% text after
  the shared picker change.
- The local APK uses the same debug certificate as beta 3 and passes signature and
  ZIP-alignment checks. The archived bytes match the tested APK.

The API 36.1 emulator was isolated from the user's existing AVD and physical device.
Visual review covered book citations, Gifts, warnings, repeated-rating maneuvers,
large text and keyboard layouts. Existing iOS 1.4 screenshots were used for unchanged
sheet presentation; current Swift source was the reference for the new features.
A new side-by-side iOS 1.6 device comparison, TalkBack session and real
S24 FE/iPhone file round trip remain hands-on acceptance. Automated save exchange
and emulator checks do not claim those physical-device results.


The archived APK was installed over beta 3 (code 11) without uninstalling. The
opt-in upgrade test passes: ordinary, guided, Conditions, elder-bane and unofficial
saves remain byte-identical after open, no-op save and export. The v12 test copy has
a distinct synthetic ID so it can coexist with v11; no shared fixture was edited.

Hosted evidence for the implementation is in the
[strict workflow](https://github.com/aurumae/RequiemCharacterSheet/actions/runs/48053230980)
and [PR #20 checks](https://github.com/aurumae/RequiemCharacterSheet/pull/20/checks).
The strict workflow invokes `scripts/check-save-contract --strict`, covering all
16 scenarios and all 18 catalog categories through the actual Swift/Kotlin stores.
The workflow also builds/tests both iOS apps, while retaining the GitHub iOS UI-test
exclusion. The final documentation commit does not change the archived APK source.
