# Design decisions

Product decisions about how the app works, made by the user. They apply to both the iOS and Android apps and to
everything added later. Add new decisions at the bottom, with the date.

## Official content is grouped by book, with no way to switch books off (2026-11-10)

Every list of official options is split into sections by the book the options come from. Each book's content
sits under a heading with the book's name, e.g. "A Thousand Years of Night". The books follow catalog order, with
the Requiem core book first. This covers:
- Masks and Dirges, Clans, Bloodlines and Covenants;
- Disciplines, Devotions, Merits and Banes;
- blood sorcery (Crúac and Theban rituals), Mysteries, Coils and Scales;
- Conditions;
- and any new kind of list added later.

Groupings a list already had stay, but inside each book. Examples are Merit categories, rituals by Discipline and
Scales by Mystery.

The Discipline list is an exception. The in-clan Disciplines of the character's clan, or of their bloodline if they
have one, are always shown at the top in an "In-clan for the …" section, whichever books they come from. Every
Discipline, in-clan ones included, is then listed again under its book. "Recently Used" Conditions and the Custom options sit
outside the book sections. Each option also keeps its "Book, p. N" citation.

Content from a new book must go under its own book section in every list it adds to.

**Players exclude books only by seeing which book an option comes from and choosing not to pick it.** There are
no per-book toggles, filters or settings, and none should be added.

## Separate apps for each game line, on a shared base (2026-11-12)

Each Chronicles of Darkness game gets its own app: "Requiem Character Sheet" for Vampire and "Forsaken Character Sheet"
for Werewolf. They share the game-neutral code (Attributes, Skills, Merits, Conditions, tracks, Experiences, catalogs,
saving) but have their own sheets, catalogs, themes and store listings. A character belongs to one game and opens only
in that game's app. See `docs/multi-game-plan.md`.

## Werewolf: Wolf Gift Facets cost 1 Experience (2026-11-12)

The Forsaken core book gives 1 in the quick reference (p. 84) and 2 in the text (p. 85). The user ruled for **1**.


## Each app's look follows its own official sheet (2026-11-15)

The app began as the official character sheet turned from three columns into one, scrolling on a phone. Matching each
official sheet closely is a design goal. Some loss of legibility in labels is accepted for it, as on the printed sheets.
Controls such as the section pill must stay easy to read.

Each game's official character sheet presents its sections differently, so the section-header design belongs to each
app and is not shared:
- **Requiem** adapts the solid dark bar with white text from the Vampire sheet.
- **Forsaken** uses the Werewolf sheet's rough dashed brush line, broken by the heading.

Future games will need their own design too. The shared interface code provides the slot for a header and each app
fills it. Forsaken's dashed lines are drawn in code, not copied from the sheet artwork. A fixed random seed keeps them
the same on every launch. They are tinted with the theme colour, and Android can reproduce them from the same
algorithm.

Fonts follow the same approach: free fonts are chosen to stand in for each official sheet's commercial ones. The
Storyteller's Vault template fonts are not licensed for use in an app. Forsaken's fonts (2026-11-15):

| Role | Official sheet | Forsaken app |
|---|---|---|
| Section headings | Flat Earth Scribe | **Flat Earth Scribe** itself, as pictures (see below) |
| Subheadings and labels | Treefrog | **Comforter** (OFL) |
| Trait names | Arnova ITC | **Grechen Fuemen** (OFL) |
| Small print | Goudy Old Style | the system font |

On the Forsaken sheet, as on the official one, trait names are black and labels and subheadings are in Werewolf Rust.
The section pill is filled in Werewolf Rust with its text in Grechen Fuemen, because it must be easy to read; Requiem's
pill font happens to be readable already. The wolf skull from the app icon sits behind the sheet as a faint Werewolf
Rust watermark, as it does on the official sheet. There is no page border.

Forsaken's About page uses the system font, in Werewolf Rust at the same sizes, so the licences and notices are easy
to read. The About button on the list keeps Comforter. The pill's Grechen Fuemen is set larger (21pt) than Requiem's
pill face, as its letters are small for their size.

BushToad is not used. It's an unlicensed 1999 imitation of Treefrog ("BushToad by Three Mile Island"), and its owner
is unknown.

## Signature colours (2026-11-15)

- **Vampire Red** (Requiem): #581A12.
- **Werewolf Rust** (Forsaken): #855A4A, taken from the official Werewolf sheet. It has 5.9:1 contrast on white, so it
  is fine for small text.

## Skull watermark behind the sheet (2026-11-15)

Both apps show their game's skull faintly behind the character sheet, in the signature colour at about 7% strength.
It stays fixed while the sheet scrolls, centred in the list area below the logo. It appears only on the sheet, not on
the character list. Requiem uses its app-icon skull and Forsaken uses the wolf skull.

## Forsaken: what the app covers (2026-11-15)

- **Character kinds.** Forsaken werewolves (five tribes, five auspices), Ghost Wolves (no tribe; 2 Renown at
  creation; no 2-dot Moon Gift at the start, p. 50) and the Pure (Fire-Touched, Ivory Claws, Predator Kings: no auspice
  or Moon Gifts, an extra Shadow Gift, a bonus Totem dot, pp. 197–198). Wolf-Blooded characters aren't covered.
- **Essence.** A new character starts with 7 Essence (p. 84); the Primal Urge table (p. 93) sets the maximum.
- **Lodges** work like Requiem's Bloodlines: chosen from a list grouped by book, or typed as a custom lodge. The core
  book's lodges are story only (pp. 51–53); later books' lodges, with their rules, join the list when we add them.
- **Fetishes and talens** have their own section: the core book's samples (pp. 147–149) or the player's own, with
  rating and Essence notes.
- **Wolf Gift Facets cost 1 Experience** (decided 2026-11-12; see above).

## Unofficial content is optional, per character (2026-11-16)

Catalogs can include unofficial content: fan-made material and the publisher's design previews, such as the Giver
of Gifts articles on the Onyx Path blog. A catalog marks its book `"official": false`. Every app has an **Unofficial
Content** switch on the character sheet, saved with each character and off by default. While it's off, every picker
on that sheet leaves unofficial books out; while it's on, they appear after the official books, under their name and
"(Unofficial)". Official books are always shown and still can't be switched off. Turning the switch off doesn't
remove anything the character already took. An unofficial entry is cited by its URL if it has one.

The switch appears once an app has unofficial content. Both apps have it: Forsaken from the start, Requiem since
Bloodlines: The Resurrected was added on 30 November 2026 (see below).

## Werewolf: Moon Gifts come with auspice Renown, and can be swapped (2026-11-16)

The sheet splits Gifts into Moon, Shadow and Wolf sections. The Moon Gifts section is left out for the Pure. A
character's Moon Gift Facets aren't bought: each dot of auspice Renown unlocks the next. The Moon Gift is the
auspice's own by default, but the player can choose another, e.g. an alternate Moon Gift shared by the developers or
fans, or write their own. Changing auspice goes back to the new auspice's own Moon Gift.

## Search treats every kind of apostrophe and quote alike (2026-11-16)

Every search in every app matches straight and curly apostrophes and quotes against each other, as well as ignoring
case and accents, so what the keyboard types always finds the catalog's text.

## Werewolf: the sheet keeps easily forgotten rules in view (2026-11-16)

- **Auspice Benefit.** A section after Renown shows the character's auspice benefit, e.g. the Rahu's Tenacious. The
  Pure, who have no auspice, don't have the section.
- **Kuruth triggers.** The player picks one of the book's trigger sets (Blood, Moon, The Other, Pack, Territory,
  Wounds) or writes their own. Its Passive, Common and Specific triggers are shown, muted when the character's
  Harmony means they don't apply: all apply at 0 and 10, Common and Specific at 1, 2, 8 and 9, only Specific at 3, 4,
  6 and 7, none at 5. The general triggers every werewolf has are listed below.
- **Siskur-Dah.** The player chooses the ritemaster's tribe, as the character didn't necessarily lead the rite, and
  the card shows that tribe's effect. The other faction's tribes (Pure for the Forsaken, Forsaken for the Pure) are
  offered in a separate section marked as the character's enemies, as the two sides rarely hunt together.

## Werewolf: going past a trait's limit stacks by source (2026-11-16)

Several rules let a trait go "one dot above the normal limit", e.g. a totem's Attribute or Skill advantage and
Embodiment of the Firstborn. The book doesn't say what happens with more than one. The user's ruling: **each source
allows one dot past the limit, and different sources stack.** One source doesn't stack with itself: however many
dots of a trait a totem grants, it allows only one past the limit.

The sheet shows every dot. Bought dots are Werewolf Rust and bonus dots are black, and any dots past what the sources
allow are faded and don't count. Example: Strength 5 at Primal Urge 1 with two totem dots shows 7 dots, the last
faded; adding Embodiment of the Firstborn (Strength) shows 8, the last faded; Primal Urge 6 makes them all count.

## Werewolf: the pack totem (2026-11-16)

The Totem section has the totem's name, Aspiration (a fourth Aspiration for every pack member) and ban. The player
enters the pack's total Totem points, any number, because points are pooled and the other characters aren't on the
sheet. The points set the Experiences for advantages (1, 3, 5 or 10, p. 92), which the player spends on Attribute or
Skill dots, Specialties and Merits. Every pack member gains them. Totem Merits ignore prerequisites, and totem
Attribute and Skill dots follow the limit rule above. A Merit the totem grants gets a row in Merits, its granted
dots in black after any the character buys in Werewolf Rust, so the two can be combined. A granted Merit does
everything a bought one does, with no dots of the character's own: Defensive Combat offers its Skill for Defense,
and Embodiment of the Firstborn adds its Attribute dot.

## Werewolf: guided creation (2026-11-16)

Forsaken offers guided creation like Requiem, with the same hard limits, following the core book's quick reference
(pp. 82–84) and, for the Pure, Night Horrors: Shunned by the Moon's (p. 202):
- Attributes 5/4/3 and Skills 11/7/4 by priority; three Specialties; a free dot in one of the auspice's Skills (a
  Pure tribe's Skills for the Pure).
- Choosing an auspice asks which of its Skills takes the free dot, and the auspice's and tribe's Renown dots are
  filled in automatically and can't be removed; they move if the auspice or tribe changes.
- Renown: the auspice's, the tribe's and one more, none above two. **Ghost Wolves** have no tribal Renown, so they
  get two dots. The Pure get the tribe's primary Renown and a dot in it or a secondary Renown.
- Gifts: one Facet each of two Shadow Gifts from the tribe's or auspice's (Ghost Wolves: one Facet, of the
  auspice's; see "Werewolf: starting Shadow Gifts" below), and a Wolf
  Facet unless two dots of auspice Renown bring the Moon Gift's second Facet. The Pure take two Facets of the tribe's
  Gifts, one of any Shadow Gift and one Wolf Facet. A Facet needs a dot of its Renown.
- Rites: two dots, and up to five more for a Merit dot each.
- Merits: ten dots, also paying for extra Rites and Primal Urge (five a dot, up to 3). Every character gets a free
  Totem dot (two for the Pure) and Language (First Tongue). Harmony starts at 7.

## Werewolf: Gifts and rites that change the sheet (2026-11-16)

A Facet or rite that changes a trait is counted on the sheet. Passive ones always count, e.g. Warrior's Hide (Purity
to Health), Rabid Fever (Purity to Initiative), Zeal (Purity to Willpower, which may pass 10) and Primeval Echo
(Purity to the Essence maximum). Ones that are used, e.g. Primal Strength or Totemic Empowerment, have a switch on
their row; while it's on, their dots show in black on the Attribute or Skill and count in derived traits and dice
pools, past the usual maximum. The Advantages table also shows Armor (general/ballistic, with Fortified Form in its
form) and the Brawl pool in every form, and Weaponry and Firearms pools in Hishu and Dalu for a character with dots in
them.

## Werewolf: Facets learned with Renown (2026-11-16)

In XP Mode, each Renown dot gained lets the character learn one Facet of that Renown free, in a Gift they've
unlocked (one whose Facet they know, or any Wolf Gift) (p. 115). The Gift sections show the free Facets waiting, and
the picker marks the Facets they can go on. Shadow and Wolf Facets are listed under their Gifts.

## Werewolf: section headings are pictures in Flat Earth Scribe (2026-11-16)

The user bought Blambot's Basic Desktop licence for Flat Earth Scribe (Nate Piekos), which covers the font
"flattened into graphics" but not embedded in an app (that's a separate, much dearer licence). So the font file is
**never** added to either app or the repo. `scripts/render-forsaken-headings.swift`, run on the user's Mac with the
font installed, draws each Forsaken section heading as filled outlines into a vector PDF in
`ForsakenCharacterSheet/Assets.xcassets/Section Headings`. The app tints them Werewolf Rust, scales them with the
text size and gives them their heading as an accessibility label. A new or renamed section needs the script run
again; a test checks every heading has its picture. Text that isn't a fixed heading, such as book names in pickers,
uses Grechen Fuemen instead (Comforter is too hard to read there). About credits the font.

## The app is one player character's sheet (2026-11-16)

Each app covers a single player character. Things that live at the level of the group are out of scope: Forsaken has
no Pack section, so The Pack's Pack Merits, Pack Tactics, Hunting Nature, pack Aspirations, Touchstones and
Experiences aren't in the app. The pack totem is the exception, because its Aspiration, ban and advantages apply
directly to the character and change their sheet.

## Second Edition only (2026-11-16)

Both apps follow the Second Edition rules and take content only from Second Edition books. First Edition books, such
as Lodges: The Faithful, aren't sources, even where a Second Edition book covers the same ground more briefly.

## Tilts are in the catalog; combat tools come later (2026-11-16)

Forsaken's catalogs hold Tilts as a kind of their own, starting with the core book's eight (pp. 312–313). The sheet
doesn't track them yet. After the first App Store release the user intends a system for combat: dealing damage,
applying Tilts, healing, working out dice pools, wearing equipment and so on. Tilts, weapons and armour wait for it.

## Era content is grouped by its book; an era selector comes later (2026-11-16)

Dark Eras content goes into Forsaken under its own books, including Gifts that stand in for a modern one, such as the
Viking-age Gift of Technology. Grouping by book is how a player leaves content out: if a book isn't relevant or
permitted, they don't choose from it. Later, an era selector will change the Skill list and flag options that don't
suit the chosen era.

## Werewolf: starting Shadow Gifts (2026-11-16)

- A new character's two Shadow Facets come from **two different** Gifts (pp. 83–84). Guided creation refuses a
  second Facet of the same Gift. The Pure's two tribe Facets may share one (Shunned by the Moon, p. 202).
- **Ghost Wolves start with one Shadow Facet**, from their auspice's Gifts. Chapter One says so (p. 50); Chapter
  Three's quick reference implies two for everyone. The user's ruling is that Chapter Three is mistaken.

## Wounds outlast the Health boxes they were in (2026-11-16)

When a character loses Health boxes, e.g. a werewolf shifting to a smaller form, the wounds in them aren't lost. Each
one upgrades the least severe wound left, from the left: bashing to lethal, lethal to aggravated (p. 172). A wound
finds an empty box first. The sheet does this as the form changes, and the wounds don't come back if the boxes do.

## The sheet works out Experience costs (2026-11-16)

In XP Mode the sheet charges what the rules say, as accurately as it can, and doesn't leave a cost for the player to
adjust by hand. Where a cost depends on who the character is, the sheet applies it.

## Werewolf: lodges with rules (2026-11-16)

- **What a lodge gives.** The Pack's lodges mark each adherent with a Blessing, one more Aspiration and a Ban
  (p. 80). A character in such a lodge gets a Lodge section, after the Auspice Benefit, with those three, the lodge's
  Sacred Hunt and what it teaches. The core book's lodges are story only and get no section.
- **Who can join.** The books describe who usually joins a lodge; they set no requirement. The lodge's summary says
  who they are, and the picker offers every lodge to every character.
- **The same lodge in two books.** The Eaters of the Dead are in the core book as story only and in The Pack with
  rules. They are listed under both, so a table that doesn't use The Pack still has the core book's.
- **Lodge lore.** A Merit or rite a lodge teaches shows that lodge as a prerequisite. A werewolf outside it can still
  learn it, and XP Mode charges three times the usual cost (p. 80): 3 Experiences a dot. What was paid is what's
  refunded, whatever the character's lodge is by then.
- **Sacred Hunt.** A ritemaster may give their lodge's benefit in place of their tribe's, to everyone on the hunt. So
  Siskur-Dah offers the lodges to every character, in a group of their own.

## Werewolf: Ghost Wolves follow Chapter One (2026-11-16)

Where the core book's Chapter Three conflicts with Chapter One about Ghost Wolves, Chapter One is right (p. 50). They
start with one Shadow Facet, and can't start with their Moon Gift's second Facet. A dot of auspice Renown always
brings its Moon Gift Facet (p. 115), so guided creation keeps a Ghost Wolf's auspice Renown at 1: their other Renown
dot goes elsewhere.

## Dark Eras is cited by the full books' pages (2026-11-16)

As in Requiem, Dark Eras content is cited to the collected books (Dark Eras, Dark Eras Companion, Dark Eras 2) with
their page numbers, not to the chapters sold on their own, whose pages differ. The user supplies the pages.

## What's in the book goes in, worded with care (2026-11-17)

If a Second Edition book the app covers prints a trait a player character can have, the app includes it. That holds
for Conditions that belong to optional rules, or that sit in pages shared with another game, and for lodges with no
rules, which are listed with a summary as the core book's are.

Where a book's own wording is harsh, ours is brief and plain: enough to use the trait, with the page for anyone who
wants the full context. Example: the Viking-age Ergi Condition is described as an accusation of unmanliness, and
leaves the rest to Dark Eras, p. 164.

## Werewolf: Dark Eras content (2026-11-17)

- Dark Eras content is in three books of Forsaken's own: Dark Eras, Dark Eras 2 and Dark Eras Companion, cited by
  the full books' pages.
- **The Viking-age Gift of Technology** is its own Gift, listed under Dark Eras, with the same name as the modern one
  it stands in for. A tribe's or auspice's affinity for Technology covers both. Nothing stops a character learning
  from either: the player chooses by book until there's an era selector.
- **Sigrblot is a Pack Rite.** The book doesn't say; it's performed for the pack's territory before a raid.
- Era creation rules, weapons and armour wait for the era selector and the combat tools.

## Werewolf: the Pure are created by Shunned by the Moon (2026-11-17)

Night Horrors: Shunned by the Moon (p. 202) explicitly updates and replaces the Pure's creation rules in the Dark Eras
Companion (Forsaken by Rome, p. 78). So a Pure character starts with two Renown dots, the tribe's primary and one in
it or a secondary Renown, and a free dot in one of the tribe's Skills, not the three dots and two Skills of the older
book.

## Werewolf: twenty Totem points give five Experiences (2026-11-17)

The totem table (p. 92) puts 20 points in both the "15–20" row and the "20+" row. The user's ruling: exactly 20 is
five Experiences; ten starts at 21.

## Werewolf: the sheet works out what Gifts cost (2026-11-17)

Buying Gifts is the hardest part of Werewolf for a player, so the sheet does the sums (user, 2026-11-17). In XP Mode,
outside guided creation:

- **The price is shown before it's paid.** In the Facet picker each Facet says what it costs now: free with a new dot
  of its Renown; 1 Experience in a Wolf Gift; 2 in a Shadow Gift already unlocked; or 3 (a Gift the tribe or auspice
  favours, marked "Affinity") or 5 to unlock a Gift with its first Facet (pp. 85, 115). The price shown and the
  price the log charges come from the same rule, and a test holds them together.
- **A free Facet leads to its choices.** A dot of Renown gained in play shows "A free Facet to learn" under that
  Renown, and a row at the top of Shadow Gifts and Wolf Gifts that opens only the Facets it can go on: those of that
  Renown, in Wolf Gifts and unlocked Shadow Gifts. If there are none, the row says the Facet is kept for the next Gift.
- **Another Moon Gift is bought a Facet at a time** (p. 114): 5 Experiences with its first Facet, 2 for each after,
  in order, never past auspice Renown. It has a row of dots in Moon Gifts; each dot is the next Facet. Another
  auspice's Moon Gift can be added, with a warning. The auspice's own Moon Gift still comes with Renown, and can
  still be swapped.
- A Facet whose Renown the character has no dots in carries a warning but can be taken, like a Merit whose
  prerequisites aren't met.
- A Facet of the player's own costs 1 Experience in a Wolf Gift, like any Wolf Facet. In a Shadow Gift it costs 2, the
  price of a Facet in an unlocked Gift, as the sheet can't tell whether a Gift the player wrote in is new to them.

With XP Mode off the sheet shows no prices, as it charges none.

## Werewolf: Facets are laid out to be read at the table (2026-11-17)

Every Facet the character has shows, under its name, its Renown, Essence cost, action and duration on one line, and
its dice pool on the next with the dice counted for the character in the form they're in, e.g. "5 dice ·
Manipulation + Subterfuge + Cunning vs Resolve + Primal Urge". A Skill with no dots takes its untrained penalty; a
pool of none reads "Chance die". Tapping the Facet opens its rules. Shadow and Wolf Gifts show how much of each Gift
is learned, e.g. "2 of 5".

## Werewolf: Spirit Rank, Instinctive Defense, Favored Form and rite armour (2026-11-17)

- **Spirit Rank** is one line at the bottom of Renown, "Spirit Rank: n", from total Renown (p. 99).
- **Instinctive Defense** uses the higher of Wits and Dexterity for Defense in Urshul and Urhan (p. 109).
- **Favored Form** (p. 106): the form is the Merit's qualifier. The Form section asks for what changes the numbers:
  the Attribute its second and fourth dots raise in that form, and for each dot an Attribute lost in another form.
  They change the Attributes and everything worked out from them. Its first, third and fifth dots (a Skill, a Facet
  and a Skill) aren't tracked.
- **Raiment of the Storm** adds 2 general armour while its switch is on (p. 145).

## Android Forsaken plan and application identity (2026-11-17)

The user approved the module split and phase order in `docs/android-forsaken-plan.md`.
The Android application ID is **`com.omccolgan.ForsakenCharacterSheet`**, matching
iOS. No Forsaken Play listing exists yet. Development starts with the approved
save-protection/shared-foundation work; listing and release preparation come later
and do not depend on Requiem's Play release.

## Chronicles of Darkness books are shared by every game (2026-11-30)

Hurt Locker is a Chronicles of Darkness "blue book": its content is open to nearly every kind of character. The user
asked for it in both apps now, set up so that a later app for mortals, and other games, can use the same material.

- **One file, every game.** A shared book is a single catalog file that every app reads, listed in each picker under
  its own name like any other book. `docs/shared-catalog-format.md` describes it.
- **Material for mortals goes in, marked.** The Supernatural Merits, and the Merits and Conditions of Hurt Locker's six
  minor templates (the Atariya, the Dreamers, the Infected, the Plain, the Lost Boys and psychic vampires), are in the
  catalog. A vampire's sheet marks them "Not available to Kindred" and a werewolf's "Only for mortals", as a warning:
  outside guided creation they can still be put on the sheet, since the book lets a Storyteller allow them.
- **Weapons, armor, equipment and Tilts are in the catalog**, with every number from the book's charts. The sheets
  don't use them yet; they wait for the combat tools, as Tilts already did.
- **Extra maneuvers for a core Style** (Hurt Locker's for Grappling and Martial Arts) are an entry of their own under
  Hurt Locker, with the Style's name, as with a lodge that two books describe.

Where the book misprints a chart, the catalog follows the reading below until the user rules otherwise:
- The revolvers follow the Ranged Weapons chart on p. 133; its copy on p. 152 has their columns out of step.
- Smoke, thermite and white phosphorous grenades have Initiative 0: their rows on p. 135 are missing the number, which
  pushes the others one column left.
- The sword's effect is the fuller one on p. 154, "+1 Durability (katana) or +1 Initiative (long sword)".
- "AP" in the explosives charts is the Piercing tag.

## Third-party books are unofficial content, and every book's version is offered (2026-11-30)

None More Dark Publishing continues Vampire: The Requiem on the Storytellers Vault; many of its writers worked on the
official line. Its books go in the catalogs as **unofficial content**, behind the switch. Bloodlines: The Resurrected
(Revised) is the first.

- **Requiem has the Unofficial Content switch**, at the foot of the Character section as in Forsaken, off by default
  and saved with the character. Its line of description is each game's own; Requiem's reads "Fan-made and third-party
  books, e.g. from the Storytellers Vault."
- **Every book's version is offered.** We don't know which books a group plays with, so when two books give
  different versions of the same thing, both are in the lists, each under its own book, and the player picks. The
  user's words: "we include all variants and mark which book they come from." This covers Hurt Locker's extra
  maneuvers for a core Style, and it covers a third-party book's rewrites and errata of official material: the rewrite
  is an entry of its own under that book, and the official entry is never changed.
- **A book's version of a bloodline counts as the original** for everything only that bloodline may learn. Someone
  who picks this book's Lidérc can still take Spilled Blood's Lidérc Devotions, and either book's Bron can learn
  either book's Crochan.
- **A typed name never picks up an unofficial entry.** Typing "Sangiovanni" as a bloodline, or opening an older
  character with that typed in, leaves it as the player's own text. Unofficial entries are taken only by choosing
  them from a list. Otherwise an update that adds a book would silently give existing characters its rules.
- **A book with pages is cited by them**, e.g. "Bloodlines: The Resurrected, p. 17". Only a source read online is
  cited by its address.

How Bloodlines: The Resurrected is read, until the user rules otherwise:
- **Its errata to official books are separate entries**, named as the originals: its versions of ten Spilled Blood
  bloodlines, with the Merits, Devotions and rites it changes, and "Bron (Dark Eras 2, revised)" and "Morbus (Dark Eras
  Companion, revised)" beside its own short write-ups of the Bron and the Morbus.
- **An "Advanced" rite is a rite of its own** at the higher dots, as the book lets it be bought separately. Its target
  successes are the basic rite's plus the extra the book asks for. Soul Jar has two.
- **Tezcatl is a Mystery with Scales**, as the book says it is bought. A Nahualli sees the Coils section without being
  in the Ordo Dracul.
- **The Septemi's "two common clan Disciplines"** are the two their clan shares with other clans: its three less
  Auspex, Dominate, Majesty, Nightmare or Protean.
- **Necromancy needs no covenant.** The sheet counts a rite with each dot as free, as for Crúac, though the book gives
  the free rite only to those with Status in a bloodline or faction that practises it, or a Mentor.
- **Left out:** the "General Specialists" Jharana without the God-Machine (the book doesn't say what replaces Dead
  Signal in its dice pools), the Parliamentarians as a concordat (needs another book), the Rossellini ghoul family,
  and the choices the sheet can't hold: the Players' two chosen Disciplines and extra bane, and the Sangiovanni cadet
  branches' Disciplines. Those are described in the entries' text.

How Bloodlines: The Devoted (Revised) is read, until the user rules otherwise (2026-12-08):
- **A full write-up and a short one are both offered.** Nine of its thirty bloodlines have a short write-up in
  Bloodlines: The Resurrected, and its own short Annunaku and Zelani are written up in full there. This book's entry
  counts as the other's, so a Baddacelli of either book learns Mimetismo, which is a Discipline here and a one-line
  gift there.
- **"X can access the following" means only X.** Merits and Devotions under that heading need the bloodline, including
  two whose own prerequisite line leaves it out (Because I Built It, Gifted Nightmares). The Therion's Devotions and the
  Sotoha's Oaths are open to others, as the book says.
- **Suikast is the Azerkatil's own Ritual Discipline**, with their six formulae. It caps Humanity as Crúac does. The
  book's adjustments to Kimiya itself (no formula above your Humanity; Sated and Jaded) aren't entered: a second Kimiya
  would have no formulae, since a rite belongs to one Discipline. For the same reason an Azerkatil doesn't see Dark Eras
  2's Kimiya formulae under Suikast, though the book lets them be cast with it.
- **Necromancy and its five sample rites are reprints** of the first book's and aren't entered again.
- **The Mystery of the Vigilant is the Libitinarii's, and the Agon the Agonistes'.** The book prints one Coil and says
  the Agon "works exactly the same", so the Agon is a Mystery of its own with the same five steps, and the three sample
  Scales are entered again as its Trials. Each bloodline learns its own outside the Ordo Dracul; anyone else gets the
  usual warning, though the book lets a Storyteller offer the Vigilant to any Dragon. Kamen is the Sotoha's Mystery
  with Tatemae as its Scale, and the optional Coil of the Diviner is open to every Dragon.
- **Bloodlines of any clan.** The Mortifiers of the Flesh keep their clan's three Disciplines and add Scourge. The
  Therion and the Icarians keep the one only their clan has. The Icarians also keep one their clan shares, which the
  player chooses: the sheet can't hold that choice and counts it as out-of-clan.
- **A Merit that swaps an in-clan Discipline** (Vital Versatility, Snake Sister, Atavistic Throwback, Mean Girl,
  Mecenas, Systems Analyst) says so in its text, like Cadet Branch. The sheet doesn't change what is in-clan.
- **Its errata for three clans are clans of their own**: "Dukhan", "Pijavica" and "Bekaak", under this book. The
  Qareen take either Dukhan.
- **The Betrayed are six clans and seven bloodlines.** Each house is a clan, e.g. "Betrayed (House Irinov)", with the
  clan's bane and the house's in one. Each Specter is a bloodline of those clans that adds its one Discipline, e.g.
  "Anfisa (Betrayed Specter)". The sheet doesn't know that a Discipline outside the house costs them 5 Experiences.
- **Options the book prints in a sidebar are entries**: the Dunia as a Gangrel bloodline, "Dunia (Gangrel)", and the
  Society of Libitina's five initiation benefits as a Merit.
- **The Therion's Investments are described, not listed.** They are Strix Dread Powers, which the sheet has no place
  for.
- **Misprints.** Refuge of Forbiddance is headed "•• or •••" and its text speaks of three and four dots: the heading is
  followed. The Crow's Curse turns a success "to" a failure, not "or".
- **"Cursed" is listed as "Cursed (Sunnikuse)" for now.** Android still links a typed name to an unofficial entry, and
  would have taken over custom Conditions called "Cursed". The name can lose its bracket once Android has that rule.
- **Left out:** the Devoted Status system, the Qareen's Dream Systems and "Sleeping with the Fishes" (rules for a
  scene, not traits), the Nepheshim as a concordat and Geist Ceremonies as Merits (each needs another book), the one-dot
  Merits for a Courtoisie maneuver passed over, Nereids, the Montanari ghoul family, and what the book says about
  ritual sorcery Themes, instant casting, the Overseers and the Necropolis.

## Another game's Merits are listed, marked, and opened by whoever grants them (2026-12-08)

Beast: The Primordial introduced Advanced and Epic Merits, and other books give vampires ways to take them. The user
asked for its Merits in the catalog, with care, since Beast may get an app of its own, and for a way to open them to
another kind of character who belongs to a bloodline, or the like, that grants them.

- **Beast: The Primordial is a book in its own file**, official, which Requiem reads beside its own. A Beast app would
  read the same file. `docs/shared-catalog-format.md` has the format.
- **Only what the other books lack is entered**: the Advanced and Epic Merits, the Merits of a Beast alone (Epic
  Potential, Fist of Nightmares, Guilty Pleasure, Hunger Management, Spoor), and three open to anyone (Killer
  Instinct, Relentless Assault, Library (Advanced)). The book's reprints of Chronicles of Darkness Merits are the same
  Merits and stay under their own books.
- **A Merit that says "Beast" is marked "Only for Beasts"** on a vampire's sheet. It is a warning: the Merit can still
  be added outside guided creation, as the book lets a Storyteller allow it (p. 112).
- **A bloodline or clan can open such a Merit to its members.** The grant belongs to the entry that makes it, so it
  comes and goes with the bloodline, and with the Unofficial Content switch only in that the bloodline does.
- **A book's rewrite of such a Merit for Kindred is that book's version**, as everywhere else.

How the books are read, until the user rules otherwise:
- **The None More Dark books reprint three of Beast's Advanced Merits with "Kindred" for "Beast".** Two are word for
  word, each in a bloodline's section, and are entered as that bloodline being given Beast's Merit: Striking Looks
  (Advanced) for the Galloi (The Resurrected) and the Kallisti (The Devoted), and Eidetic Memory (Advanced) for The
  Devoted's Agonistes. The third, Giant (Advanced), is rewritten around Blood Potency and is The Devoted's own version,
  open to Kindred as it was. The other reading is that "Kindred" opens the first two to every vampire, which is how
  they were entered before; the books' own Advanced Merits (Taste, Interdisciplinary Specialty, Unsettling Gaze) are
  still entered that way.
- **Spoor is a Beast's**, though its prerequisite line doesn't say so: it works only against the Heroes who hunt one.
- **Direction Sense (Epic) and Library (Advanced) don't name Beasts** and are entered as printed. The first needs the
  Advanced Merit, which does.
- **Iron Skin (Advanced) and (Epic) need Iron Skin**, by the book's general rule (p. 112), though their own lines leave
  it out.
- **Beast's own Iron Skin isn't entered.** It is the Chronicles of Darkness Merit at half the dots (one or two, with
  Brawl 2), a change for that game's characters. Iron Skin (Advanced) says its dots are on that scale.
- **Forsaken doesn't read the book yet**: nothing gives a werewolf any of it.


## Android parity takes priority over store releases (2026-12-08)

The user has put official Android releases on the back burner because getting a
Play Store release is challenging. Bring the Android apps up to parity with iOS,
starting with Requiem, then return to Forsaken. Play listing, production access,
release-policy and delivery work are deferred, not prerequisites for parity work.
Keep character preservation, local installation and functional device validation
in scope. The current Requiem follow-up is `docs/android-requiem-parity-plan.md`.
This supersedes the earlier Forsaken-first implementation priority; it does not
cancel or discard Forsaken's existing work or change either app's product scope.
