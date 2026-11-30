# Shared catalogs: the Chronicles of Darkness books

Some books belong to no one game: the Chronicles of Darkness core rulebook and its "blue book" supplements, such as
Hurt Locker. Every game's app offers their content. They are catalog files in Requiem's format
(`"format": "requiem-catalog"`, described in `docs/phase-b-design.md`), kept in `RequiemCharacterSheet/Catalogs/`:

| File | Book |
|---|---|
| `cofd-core.json` | Chronicles of Darkness |
| `hurt-locker.json` | Hurt Locker |

Requiem reads them with its own books. Every other game's app bundles the same files and reads from them only the
kinds below, which mean the same in every game. On iOS the list of shared files is `Catalog.sharedBooks` in
`ForsakenCatalog.swift`; a new shared book is added there, to both targets' resources in the Xcode project, and to
this table. A future game, such as one for mortals, does the same.

A shared book loads where its file name puts it. In Forsaken that is after the Werewolf core book and
`cofd-core`, by file name with the game's own books; in Requiem it is by file name after the Requiem core book. As
everywhere, when two books use the same id for the same kind of entry, the first loaded wins: Lethargic is in both
Vampire: The Requiem and Hurt Locker, so Requiem cites its own book and Forsaken cites Hurt Locker.

All text is in our own words, with the book's page.

## Kinds every game reads

- **merits** and **conditions**: as in Requiem's format. Two points matter to every game:
  - A Merit with `"category": "supernatural"` is for ordinary mortals only (Chronicles of Darkness, p. 56; Hurt
    Locker, p. 71). That covers the Supernatural Merits and the Merits of Hurt Locker's six minor templates (the
    Atariya, the Dreamers, the Infected, the Plain, the Lost Boys and psychic vampires), each of which hangs from a
    base Merit that the others list as a prerequisite. Each game says so in its own words, as a warning: Requiem
    through `unavailableToKindred`, which these entries also carry, and Forsaken with "Only for mortals". A game for
    mortals offers them freely.
  - `styleTags` (optional, a list of strings): the Style Tags a Fighting Merit is printed with, e.g. `"Striking"` or
    `"Tactical (Street)"` (Hurt Locker, pp. 44–45). Only Hurt Locker's own entries have them so far. A Merit's
    `styleManeuvers` may have more than one maneuver at a dot: Hurt Locker's extra maneuvers for the core book's
    Grappling and Martial Arts are entries of their own (`grappling-hurt-locker`, `martial-arts-hurt-locker`) with
    the Style's printed name.
- **tilts**: `kind` ("personal" for one character, "environmental" for the whole scene), `summary` (what it does),
  `cause` (how it's inflicted) and `ending` (how it ends). The same entry as in Forsaken's own format.
- **weapons**: `kind` is "melee", "ranged" (guns, bows, launchers and flamethrowers) or "explosive" (grenades, and
  the rounds a launcher fires). Every other trait is optional, and is left out where the book's chart is blank or
  says "n/a" or "Special": `group` (the chart's heading, e.g. "bladed", "blunt", "exotic", "improvised", "polearm",
  "bow", "nonlethal", "grenade", "grenade-launcher", "launcher-ammunition", "flamethrower"), `damage`, `initiative`,
  `strength`, `size`, `availability` (dots), `range` ("close", "short", "medium", "long" or "extreme", the range
  bands of Hurt Locker pp. 129–130, or "thrown"), `capacity` ("single", "low", "medium" or "high"), `blastArea` and
  `force` (explosives), `tags`, `effect` (the chart's Effects column and the rules particular to the weapon) and
  `example`. Each of `tags` is `{ "id", "rating"?, "detail"? }`: `id` is a `weaponTags` entry, `rating` its number
  (Piercing 2) and `detail` what it's taken for ("aerodynamic" for Thrown (A), or the Skills an Enhance tag helps).
- **weaponTags**: what each tag means; `id`, `name`, `source` and `summary` only.
- **armor**: `era` ("modern" or "archaic"), `general` and `ballistic` (the two halves of the rating; a helmet has
  neither, as it extends the armor worn with it), `strength`, `defense` and `speed` (the modifiers while it's worn,
  zero or negative), `availability`, and `coverage` (any of "head", "torso", "arms", "legs").
- **equipment**: `category` ("firearms-accessory", "surveillance" or "survival"), and whichever of `dieBonus`,
  `durability`, `size`, `structure` and `availability` the book gives.

No sheet uses Tilts, weapons, armor or equipment yet. They are in the catalogs for the combat tools planned in
`docs/design-decisions.md` ("Tilts are in the catalog; combat tools come later").
