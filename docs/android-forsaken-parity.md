# Forsaken Android parity candidate

`1.0.0-parity.1` (version code 5) installs over Forsaken preview 3 as
`com.omccolgan.ForsakenCharacterSheet`, beside Requiem. It requires Android 16 or
later. Official Play Store delivery remains deferred.

## What changed

- Guided creation for Forsaken, Ghost Wolves and Pure: seven steps, category
  priorities, starting-dot limits, free Renown/Skill/Totem/Language grants,
  incomplete-step reminder, bonus Experiences and leave-without-finishing.
- Imported unfinished characters are editable. Opening one does not repair or
  move its grants; choosing a new identity or free Skill makes the explicit edit.
- Hurt Locker and all ten iOS catalog sources, Style Tags, human/mortal Merit
  warnings, and protection against typed names linking to unofficial content.
- Both games participate in the save contract. Forsaken exchanges ordinary-play
  edits and four creation sequences through the production Swift/Kotlin stores.
  Existing schema-1 files and original fixtures are preserved.

## S24 FE checklist

Install the supplied APK as an update. Keep the existing app installed so Android
retains its library. The artifact's checksum and automated results are recorded
beside the APK and in the handoff.

1. Open an existing play character and an unfinished creation. Check their names,
   ratings, Totem, Gifts and history; close and reopen each. Export an untouched
   imported character and check that iOS still opens it correctly.
2. Start a guided Rahu Blood Talon. Choose category priorities and the free Brawl
   dot. Check that the free dot sits outside the Skill budget, a fourth Specialty
   is unavailable, and a trait cannot exceed its remaining starting dots.
3. Change auspice and tribe. The free Renown grants should move once; an invalid
   free Skill should be taken back and offered again. Close the app during creation
   and check that reopening preserves the choices and grants.
4. Try a Ghost Wolf: two Renown total, one Shadow Facet, and no second Moon Facet
   at creation. Try a Predator King: no Moon section, two free Totem dots, two
   Renown total, three Shadow Facets and one Wolf Facet.
5. Check the finish reminder for unspent steps. Finish a legal character with five
   bonus Experiences; reopen it and confirm the award occurred once and XP Mode is
   on. Raising an Attribute should then cost four Experiences. On another creation,
   choose Leave Guided Creation: retain the sheet without bonus XP or enabling XP.
6. Export an unfinished creation to iOS, edit it there, and import it back. Repeat
   after finishing. Try Cancel, Keep Both and Replace on a duplicate; ensure the
   character you kept retains its grants and XP history.
7. Check portrait, landscape, enlarged text, keyboard editing and TalkBack. Pay
   particular attention to the seven-step panel, priority/free-Skill menus,
   disabled picks and their reasons, bonus-XP dialog, section menu and Save/Share.
8. Check ordinary play: shifting with wounds, active Gifts, Totem advantages,
   Renown's free Facet, Condition resolution and paid-dot refunds. Requiem should
   still open separately with its own library.

Report the character type, screen, action and expected versus actual result for
anything unexpected. Physical S24 FE behavior, TalkBack and real phone-to-iOS
transfer remain user acceptance checks; automated exchange and emulator results
are recorded separately.
