//
//  CatalogCore.swift
//  ChroniclesCore
//
//  Catalog types every game shares: entries, books, the lookup index, Merits, Conditions and their effects, Tilts,
//  weapons, armor and equipment.
//  Each game's app owns its bundled catalog and passes it in where these need one.
//

import Foundation

/// Identifies a catalog entry within its kind, e.g. "vigor" or "defensive-combat". Stable across versions.
package typealias CatalogEntryID = String

/// Anything listed in a catalog: a Discipline, Merit, Bane, Clan, Covenant, ritual, Devotion, Mystery or Scale.
package protocol CatalogEntry: Identifiable, Decodable where ID == CatalogEntryID {
    var name: String { get }
    var source: SourceReference { get }
    /// Our own one-line description. Never book text.
    var summary: String { get }
}

package struct Book: Codable, Hashable {
    package let id: String
    package let name: String
    /// `false` for fan-made or preview material, e.g. a design article on a publisher's blog. Each character chooses
    /// whether to see unofficial books; official ones are always shown.
    package let official: Bool
    /// Where an unofficial source can be read online.
    package let url: String?

    package init(id: String, name: String, official: Bool = true, url: String? = nil) {
        self.id = id
        self.name = name
        self.official = official
        self.url = url
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, official, url
    }

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        official = try container.decodeIfPresent(Bool.self, forKey: .official) ?? true
        url = try container.decodeIfPresent(String.self, forKey: .url)
    }

    package func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        if !official {
            try container.encode(official, forKey: .official)
        }
        try container.encodeIfPresent(url, forKey: .url)
    }
}

extension Array where Element == Book {
    /// The books a character sees: all the official ones, and the unofficial ones if they've chosen to.
    package func visible(includingUnofficial: Bool) -> [Book] {
        includingUnofficial ? self : filter(\.official)
    }

    package var hasUnofficial: Bool {
        contains { !$0.official }
    }
}

/// Where an entry is described: a book, and the page if known.
package struct SourceReference: Codable, Hashable {
    package let book: String
    package let page: Int?

    package init(book: String, page: Int?) {
        self.book = book
        self.page = page
    }
}

/// The entries of one kind, looked up by id or by name.
package struct CatalogIndex<Entry: CatalogEntry> {
    /// In catalog order.
    package let all: [Entry]
    private let byID: [CatalogEntryID: Entry]
    private let byName: [String: Entry]

    /// `unofficialBooks` are the ids of books that aren't official. Their entries are found by id, and so by choosing
    /// them from a list, but never by name: a name someone typed stays their own text and doesn't pick up an
    /// unofficial entry's rules.
    package init(_ entries: [Entry], unofficialBooks: Set<String> = []) {
        var seen = Set<CatalogEntryID>()
        all = entries.filter { seen.insert($0.id).inserted }
        byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        byName = Dictionary(all.filter { !unofficialBooks.contains($0.source.book) }.map { (Self.matchKey($0.name), $0) },
                            uniquingKeysWith: { first, _ in first })
    }

    package func entry(_ id: CatalogEntryID) -> Entry? {
        byID[id]
    }

    /// The official entry with this name, ignoring case, accents, curly apostrophes and a leading "The", but not
    /// spaces, so a partly typed "Vigor B…" doesn't match Vigor.
    package func entry(named name: String) -> Entry? {
        byName[Self.matchKey(name)]
    }

    /// Links a name to its official catalog entry if there is one, otherwise keeps it as custom text.
    package func source(named name: String) -> TraitSource {
        entry(named: name).map { .catalog($0.id) } ?? .custom(name)
    }

    /// The name to show for a source. Unknown catalog ids (e.g. from a catalog that's since been removed) show the id.
    package func name(of source: TraitSource) -> String {
        switch source {
        case .catalog(let id):
            return entry(id)?.name ?? id
        case .custom(let name):
            return name
        }
    }

    private static func matchKey(_ name: String) -> String {
        let folded = name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "\u{2019}", with: "'")
        return folded.hasPrefix("the ") ? String(folded.dropFirst(4)) : folded
    }
}

// MARK: - Merits

package struct MeritEntry: CatalogEntry {
    package let id: CatalogEntryID
    package let name: String
    package let category: Category
    package let source: SourceReference
    /// Every rating the Merit can be bought at.
    package let ratings: [Int]
    /// What the Merit is taken for, e.g. the language in Language (French).
    package let qualifier: QualifierRule?
    package let repeatable: Bool
    package let prerequisites: [Prerequisite]
    /// Alternative sets of prerequisites, any one of which is enough.
    package let prerequisitesAnyOf: [[Prerequisite]]
    /// For Fighting Styles: the maneuvers its dots grant, in order. A Style with alternatives has more than one at a
    /// dot, e.g. Hurt Locker's Grappling.
    package let styleManeuvers: [StyleManeuver]
    /// The Style Tags a Fighting Merit is printed with, e.g. "Striking" or "Tactical (Street)" (Hurt Locker,
    /// pp. 44–45). Merit dots under a tag let its maneuvers be bought out of order.
    package let styleTags: [String]
    package let summary: String
    /// Always-on effects on the sheet, e.g. Fleet of Foot adding to Speed.
    package let effects: [Effect]
    /// Kindred can't take it: the Supernatural Merits, and Vice-Ridden and Virtuous, since vampires
    /// have no Virtue or Vice (Vampire: The Requiem p. 81).
    package let unavailableToKindred: Bool
    /// A family of Merits another covenant may also take, e.g. "carthian-law" for the Carthian Laws.
    package let group: String?

    /// Where the Merit is listed, e.g. "mental" or "vampire". Each game adds its own, so any name is accepted.
    package struct Category: RawRepresentable, Hashable, Decodable {
        package let rawValue: String
        package init(rawValue: String) { self.rawValue = rawValue }
        package init(from decoder: Decoder) throws {
            rawValue = try decoder.singleValueContainer().decode(String.self)
        }

        package static let mental = Category(rawValue: "mental")
        package static let physical = Category(rawValue: "physical")
        package static let social = Category(rawValue: "social")
        package static let fighting = Category(rawValue: "fighting")
        package static let supernatural = Category(rawValue: "supernatural")
        package static let other = Category(rawValue: "other")
    }

    package enum CodingKeys: CodingKey {
        case id, name, category, source, ratings, qualifier, repeatable
        case prerequisites, prerequisitesAnyOf, styleManeuvers, styleTags, summary, effects, unavailableToKindred, group
    }

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        category = try container.decode(.category, default: .other)
        source = try container.decode(SourceReference.self, forKey: .source)
        ratings = try container.decode([Int].self, forKey: .ratings)
        qualifier = try container.decodeIfPresent(QualifierRule.self, forKey: .qualifier)
        repeatable = try container.decode(.repeatable, default: false)
        prerequisites = try container.decode(.prerequisites, default: [])
        prerequisitesAnyOf = try container.decode(.prerequisitesAnyOf, default: [])
        styleManeuvers = try container.decode(.styleManeuvers, default: [])
        styleTags = try container.decode(.styleTags, default: [])
        summary = try container.decode(String.self, forKey: .summary)
        effects = try container.decodeEffects(.effects)
        unavailableToKindred = try container.decode(.unavailableToKindred, default: false)
        group = try container.decodeIfPresent(String.self, forKey: .group)
    }
}

package struct QualifierRule: Decodable {
    /// What the player is asked for, e.g. "Skill" or "Language".
    package let prompt: String
    /// The allowed choices, if limited.
    package let options: [String]?
    /// The choices are the character's Skill Specialties, e.g. for Area of Expertise.
    package let fromSpecialties: Bool?
    /// The choices are every covenant in the catalogs, e.g. for Covenant Status.
    package let fromCovenants: Bool?
}

package struct Prerequisite: Decodable {
    package let kind: Kind
    /// The attribute, skill, merit, discipline, clan or covenant id.
    package let id: String?
    package let minimum: Int?
    /// For prerequisites that can't be checked automatically.
    package let text: String?

    /// What's required. These are the kinds every game shares; each game adds its own, e.g. "clan" or "discipline",
    /// so any name is accepted, and one a game doesn't know is shown as text.
    package struct Kind: RawRepresentable, Hashable, Decodable {
        package let rawValue: String
        package init(rawValue: String) { self.rawValue = rawValue }
        package init(from decoder: Decoder) throws {
            rawValue = try decoder.singleValueContainer().decode(String.self)
        }

        package static let attribute = Kind(rawValue: "attribute")
        package static let skill = Kind(rawValue: "skill")
        package static let merit = Kind(rawValue: "merit")
        /// Willpower dots (Resolve + Composure), e.g. Mobilize Outrage.
        package static let willpower = Kind(rawValue: "willpower")
        /// The kind of character a Merit is written for, by `id`, e.g. "beast" for a Merit of Beast: The Primordial
        /// whose prerequisites say "Beast". `text` is the word as printed. Each game knows what its own characters
        /// are, and who among them a book lets take another kind's Merits.
        package static let template = Kind(rawValue: "template")
        package static let other = Kind(rawValue: "other")
    }
}

package struct StyleManeuver: Decodable {
    package let dots: Int
    package let name: String
    package let summary: String
}

// MARK: - Conditions

/// A Condition, e.g. Swooning: what it does, how it's resolved, and what earns a Beat while it lasts.
package struct ConditionEntry: CatalogEntry {
    package let id: CatalogEntryID
    package let name: String
    package let source: SourceReference
    /// Lasts until resolved, and usually earns Beats along the way.
    package let persistent: Bool
    /// What it does, in our own words.
    package let summary: String
    package let resolution: String
    /// How it earns a Beat while it lasts; `nil` when it doesn't.
    package let beat: String?
    package let possibleSources: String?
    /// Resolving it earns a Beat. A few say they don't, e.g. Distracted.
    package let beatOnResolve: Bool
    /// A character can have it more than once, e.g. Swooning for two people.
    package let repeatable: Bool
    /// What the note on the sheet is for, e.g. "For" (whom) or "Addicted to"; `nil` if it has none.
    package let notePrompt: String?
    /// It has a growing penalty, shown as "Tempted −3".
    package let counter: Bool
    /// The traits it clearly affects, marked on the sheet. Situational effects aren't listed.
    package let affects: [ConditionEffect]
    /// Set choices for the note, each with its own effect, e.g. Siskur-Dah's by the ritemaster's tribe. Empty when
    /// the note is free text.
    package let noteOptions: [ConditionNoteOption]

    package enum CodingKeys: CodingKey {
        case id, name, source, persistent, summary, resolution, beat, possibleSources, beatOnResolve, repeatable
        case notePrompt, counter, affects, noteOptions
    }

    /// The choice the note names, if it's one of the set choices.
    package func noteOption(named note: String) -> ConditionNoteOption? {
        noteOptions.first { $0.name == note }
    }

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        source = try container.decode(SourceReference.self, forKey: .source)
        persistent = try container.decode(.persistent, default: false)
        summary = try container.decode(String.self, forKey: .summary)
        resolution = try container.decode(.resolution, default: "")
        beat = try container.decodeIfPresent(String.self, forKey: .beat)
        possibleSources = try container.decodeIfPresent(String.self, forKey: .possibleSources)
        beatOnResolve = try container.decode(.beatOnResolve, default: true)
        repeatable = try container.decode(.repeatable, default: false)
        notePrompt = try container.decodeIfPresent(String.self, forKey: .notePrompt)
        counter = try container.decode(.counter, default: false)
        affects = try container.decode(.affects, default: [])
        noteOptions = try container.decode(.noteOptions, default: [])
    }
}

/// One of a Condition's set choices for its note, and what it does. The note saves its name.
package struct ConditionNoteOption: Decodable, Hashable, Identifiable {
    package let id: String
    package let name: String
    /// What the game groups it under, e.g. "forsaken" or "pure"; each game decides how to show the groups.
    package let group: String?
    /// Where it's described, if not with the Condition.
    package let source: SourceReference?
    package let summary: String
}

/// A section of a Condition's note choices; a warning marks choices the character wouldn't usually have.
package struct ConditionNoteOptionGroup: Identifiable {
    package var id: String { title }
    package let title: String
    package var warning: String?
    package let options: [ConditionNoteOption]

    package init(title: String, warning: String? = nil, options: [ConditionNoteOption]) {
        self.title = title
        self.warning = warning
        self.options = options
    }
}

/// Traits a Condition affects, and how, e.g. Deprived: "−1 to dice pools using Stamina, Resolve or Composure".
package struct ConditionEffect: Decodable, Equatable {
    package let targets: [ConditionTarget]
    package let text: String

    package enum CodingKeys: CodingKey {
        case targets, text
    }

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // Targets this version doesn't know are skipped, so a newer catalog still loads
        targets = try container.decode([String].self, forKey: .targets).compactMap(ConditionTarget.init)
        text = try container.decode(String.self, forKey: .text)
    }
}

/// A trait or group of traits a Condition affects. Saved as "attribute:stamina", "skill:intimidation",
/// "attributeCategory:social", "skillCategory:physical" or "defense".
package enum ConditionTarget: Equatable, Hashable {
    case attribute(AttributeKind)
    case skill(SkillID)
    case attributeCategory(TraitCategory)
    case skillCategory(TraitCategory)
    case defense

    package init?(_ text: String) {
        let parts = text.split(separator: ":", maxSplits: 1).map(String.init)
        switch (parts.first, parts.count == 2 ? parts[1] : nil) {
        case ("attribute", let id?):
            guard let kind = AttributeKind(rawValue: id) else { return nil }
            self = .attribute(kind)
        case ("skill", let id?):
            self = .skill(SkillID(id))
        case ("attributeCategory", let id?):
            guard let category = TraitCategory(rawValue: id) else { return nil }
            self = .attributeCategory(category)
        case ("skillCategory", let id?):
            guard let category = TraitCategory(rawValue: id) else { return nil }
            self = .skillCategory(category)
        case ("defense", nil):
            self = .defense
        default:
            return nil
        }
    }
}

// MARK: - Tilts

/// A Tilt: a passing effect in a fight, on one character or on the whole scene. The sheets don't track Tilts yet;
/// the catalogs hold them for the combat tools to come.
package struct TiltEntry: CatalogEntry {
    package enum Kind: String, Decodable {
        case personal, environmental
    }

    package let id: CatalogEntryID
    package let name: String
    package let source: SourceReference
    /// What the Tilt does.
    package let summary: String
    package let kind: Kind
    /// How it's inflicted.
    package let cause: String
    /// How it ends.
    package let ending: String
}

// MARK: - Weapons, armor and equipment

/// A weapon's traits, as the books' charts give them. A trait the chart leaves blank or marks "n/a" or "Special" is
/// `nil`. The sheets don't use weapons yet; the catalogs hold them for the combat tools to come.
package struct WeaponEntry: CatalogEntry {
    package enum Kind: String, Decodable {
        /// Wielded in close combat.
        case melee
        /// Fired or sprayed at a target: guns, bows, launchers and flamethrowers.
        case ranged
        /// Detonates over an area: grenades, and the rounds a launcher fires.
        case explosive
    }

    package let id: CatalogEntryID
    package let name: String
    package let source: SourceReference
    package let summary: String
    package let kind: Kind
    /// The chart's own heading for it, e.g. "bladed", "improvised" or "grenade".
    package let group: String?
    /// Bonus successes on a successful attack.
    package let damage: Int?
    /// The modifier to Initiative while it's wielded.
    package let initiative: Int?
    /// The Strength needed to use it without penalty.
    package let strength: Int?
    package let size: Int?
    /// Dots of Resources, or of a fitting Social Merit, needed to get one.
    package let availability: Int?
    /// The furthest it reaches without penalty. An explosive's is how it's delivered.
    package let range: WeaponRange?
    /// How much use a ranged weapon gives in a scene.
    package let capacity: WeaponCapacity?
    /// An explosive's primary blast area, across, in meters.
    package let blastArea: Int?
    /// An explosive's Force: the dice rolled against everyone it catches.
    package let force: Int?
    package let tags: [WeaponTag]
    /// The chart's Effects column: rules particular to this weapon.
    package let effect: String?
    /// A real weapon of this type, e.g. "Glock 17 (9mm)".
    package let example: String?

    package enum CodingKeys: CodingKey {
        case id, name, source, summary, kind, group, damage, initiative, strength, size, availability, range, capacity
        case blastArea, force, tags, effect, example
    }

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        source = try container.decode(SourceReference.self, forKey: .source)
        summary = try container.decode(String.self, forKey: .summary)
        kind = try container.decode(Kind.self, forKey: .kind)
        group = try container.decodeIfPresent(String.self, forKey: .group)
        damage = try container.decodeIfPresent(Int.self, forKey: .damage)
        initiative = try container.decodeIfPresent(Int.self, forKey: .initiative)
        strength = try container.decodeIfPresent(Int.self, forKey: .strength)
        size = try container.decodeIfPresent(Int.self, forKey: .size)
        availability = try container.decodeIfPresent(Int.self, forKey: .availability)
        range = try container.decodeIfPresent(WeaponRange.self, forKey: .range)
        capacity = try container.decodeIfPresent(WeaponCapacity.self, forKey: .capacity)
        blastArea = try container.decodeIfPresent(Int.self, forKey: .blastArea)
        force = try container.decodeIfPresent(Int.self, forKey: .force)
        tags = try container.decode(.tags, default: [])
        effect = try container.decodeIfPresent(String.self, forKey: .effect)
        example = try container.decodeIfPresent(String.self, forKey: .example)
    }
}

/// How far a weapon reaches: a range band (Hurt Locker, pp. 129–130), or "thrown" for an explosive that goes as far
/// as its thrower's Strength allows.
package struct WeaponRange: RawRepresentable, Hashable, Decodable {
    package let rawValue: String
    package init(rawValue: String) { self.rawValue = rawValue }
    package init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    package static let close = WeaponRange(rawValue: "close")
    package static let short = WeaponRange(rawValue: "short")
    package static let medium = WeaponRange(rawValue: "medium")
    package static let long = WeaponRange(rawValue: "long")
    package static let extreme = WeaponRange(rawValue: "extreme")
    package static let thrown = WeaponRange(rawValue: "thrown")
}

/// How often a ranged weapon can be used in a scene, and the bursts it can fire (Hurt Locker, p. 131).
package struct WeaponCapacity: RawRepresentable, Hashable, Decodable {
    package let rawValue: String
    package init(rawValue: String) { self.rawValue = rawValue }
    package init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    package static let single = WeaponCapacity(rawValue: "single")
    package static let low = WeaponCapacity(rawValue: "low")
    package static let medium = WeaponCapacity(rawValue: "medium")
    package static let high = WeaponCapacity(rawValue: "high")
}

/// One of a weapon's tags, e.g. Piercing 2, Thrown (aerodynamic) or Enhance (Crafts or Survival).
package struct WeaponTag: Decodable, Hashable {
    /// The id of its `WeaponTagEntry`, e.g. "piercing".
    package let id: CatalogEntryID
    /// The tag's number, if it has one, e.g. 2 for Piercing 2.
    package let rating: Int?
    /// What the tag is taken for, e.g. "aerodynamic" for Thrown (A) or the Skills an Enhance tag helps.
    package let detail: String?
}

/// What a weapon tag means, e.g. Knockdown or 9-again.
package struct WeaponTagEntry: CatalogEntry {
    package let id: CatalogEntryID
    package let name: String
    package let source: SourceReference
    package let summary: String
}

/// A kind of armor. A helmet has no ratings of its own: it extends the armor worn with it.
package struct ArmorEntry: CatalogEntry {
    package let id: CatalogEntryID
    package let name: String
    package let source: SourceReference
    package let summary: String
    /// The chart's heading for it: "modern" or "archaic".
    package let era: String?
    /// General armor: taken off the damage of any attack.
    package let general: Int?
    /// Ballistic armor: the points of a firearm's damage turned from lethal to bashing.
    package let ballistic: Int?
    /// The Strength needed to wear it without penalty.
    package let strength: Int?
    /// The modifier to Defense while it's worn, e.g. −2.
    package let defense: Int?
    /// The modifier to Speed while it's worn.
    package let speed: Int?
    package let availability: Int?
    /// The parts of the body it protects: "head", "torso", "arms" and "legs".
    package let coverage: [String]

    package enum CodingKeys: CodingKey {
        case id, name, source, summary, era, general, ballistic, strength, defense, speed, availability, coverage
    }

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        source = try container.decode(SourceReference.self, forKey: .source)
        summary = try container.decode(String.self, forKey: .summary)
        era = try container.decodeIfPresent(String.self, forKey: .era)
        general = try container.decodeIfPresent(Int.self, forKey: .general)
        ballistic = try container.decodeIfPresent(Int.self, forKey: .ballistic)
        strength = try container.decodeIfPresent(Int.self, forKey: .strength)
        defense = try container.decodeIfPresent(Int.self, forKey: .defense)
        speed = try container.decodeIfPresent(Int.self, forKey: .speed)
        availability = try container.decodeIfPresent(Int.self, forKey: .availability)
        coverage = try container.decode(.coverage, default: [])
    }
}

/// A piece of gear: a tool, an accessory or a kit. A trait the book doesn't give is `nil`.
package struct EquipmentEntry: CatalogEntry {
    package let id: CatalogEntryID
    package let name: String
    package let source: SourceReference
    package let summary: String
    /// The book's heading for it, e.g. "firearms-accessory", "surveillance" or "survival".
    package let category: String?
    /// The dice it adds to the rolls it helps.
    package let dieBonus: Int?
    package let durability: Int?
    package let size: Int?
    package let structure: Int?
    package let availability: Int?
}

// MARK: - Effects

/// A rules effect a Discipline or Merit has on the sheet. The character's rules add these up
/// instead of recognising Disciplines and Merits by name.
package enum Effect: Decodable, Equatable {
    /// Raises the Attribute itself, so everything derived from it (Speed, Defense, Health) and every roll includes it.
    /// Vigor (Strength), Resilience (Stamina).
    case attribute(AttributeKind, Amount)
    /// Adds to the Attribute only when it's rolled, not to traits derived from it. Praestantia (Dexterity).
    case attributeRolls(AttributeKind, Amount)
    /// Celerity.
    case defense(Amount)
    /// Praestantia, Fast Reflexes.
    case initiative(Amount)
    /// Fleet of Foot.
    case speed(Amount)
    /// Changes Size, and so Health. Giant, Small-Framed.
    case size(Amount)
    /// Defense may use the Skill named by the Merit's qualifier instead of Athletics. Defensive Combat.
    case defenseSkillFromQualifier
    /// Adds dots to another Merit, which may go above five. Flock (Herd).
    case merit(CatalogEntryID, Amount)
    /// Adds dots to a Skill. Werewolf Gifts and rites.
    case skill(SkillID, Amount)
    /// Adds to Health. Warrior's Hide.
    case health(Amount)
    /// Adds to Willpower, which may then pass 10. Zeal.
    case willpower(Amount)
    /// Adds to the most Essence the character can hold. Primeval Echo.
    case essenceMaximum(Amount)
    /// Adds general armor. Raiment of the Storm.
    case armor(Amount)

    private enum CodingKeys: CodingKey {
        case type, attribute, merit, skill, amount
    }

    /// Saved as e.g. {"type": "attribute", "attribute": "strength", "amount": "rating"}.
    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "attribute":
            self = .attribute(try container.decode(AttributeKind.self, forKey: .attribute), try container.decode(Amount.self, forKey: .amount))
        case "attributeRolls":
            self = .attributeRolls(try container.decode(AttributeKind.self, forKey: .attribute), try container.decode(Amount.self, forKey: .amount))
        case "defense":
            self = .defense(try container.decode(Amount.self, forKey: .amount))
        case "initiative":
            self = .initiative(try container.decode(Amount.self, forKey: .amount))
        case "speed":
            self = .speed(try container.decode(Amount.self, forKey: .amount))
        case "size":
            self = .size(try container.decode(Amount.self, forKey: .amount))
        case "defenseSkillFromQualifier":
            self = .defenseSkillFromQualifier
        case "merit":
            self = .merit(try container.decode(String.self, forKey: .merit), try container.decode(Amount.self, forKey: .amount))
        case "skill":
            self = .skill(try container.decode(SkillID.self, forKey: .skill), try container.decode(Amount.self, forKey: .amount))
        case "health":
            self = .health(try container.decode(Amount.self, forKey: .amount))
        case "willpower":
            self = .willpower(try container.decode(Amount.self, forKey: .amount))
        case "essenceMaximum":
            self = .essenceMaximum(try container.decode(Amount.self, forKey: .amount))
        case "armor":
            self = .armor(try container.decode(Amount.self, forKey: .amount))
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unknown effect \(type)")
        }
    }
}

/// How much an effect adds.
package enum Amount: Decodable, Equatable {
    /// The Discipline's or Merit's dots.
    case rating
    case fixed(Int)

    private enum CodingKeys: CodingKey {
        case fixed
    }

    /// Saved as "rating" or {"fixed": 1}.
    package init(from decoder: Decoder) throws {
        if let text = try? decoder.singleValueContainer().decode(String.self), text == "rating" {
            self = .rating
        } else {
            self = .fixed(try decoder.container(keyedBy: CodingKeys.self).decode(Int.self, forKey: .fixed))
        }
    }

    package func value(forRating rating: Int) -> Int {
        switch self {
        case .rating:
            return rating
        case .fixed(let amount):
            return amount
        }
    }
}

extension KeyedDecodingContainer {
    /// Decodes a list of effects, skipping any this version doesn't understand
    /// (e.g. from a newer or imported catalog) rather than failing the whole entry.
    package func decodeEffects(_ key: Key) throws -> [Effect] {
        try decode(key, default: [Lossy<Effect>]()).compactMap(\.value)
    }
}

/// Decodes a value if it can, or `nil` if it can't, without failing the surrounding list.
private struct Lossy<Value: Decodable>: Decodable {
    package let value: Value?

    package init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

// MARK: - Grouping by book

/// A book's entries in one group, for pickers that lay out their own rows.
package struct CatalogBookSection<Entry: CatalogEntry>: Identifiable {
    package var id: String { book.id + "/" + title }
    package let book: Book
    package let title: String
    package let entries: [Entry]
    /// Whether it's the first section of its book, which carries the book's heading.
    package let startsBook: Bool

    /// Every book in catalog order, and within each the groups that have entries from it, in the order given.
    package static func sections(_ groups: [CatalogPickerGroup<Entry>], books: [Book]) -> [CatalogBookSection] {
        books.flatMap { book in
            let inBook = groups.map { group in (group, group.entries.filter { $0.source.book == book.id }) }
                .filter { !$0.1.isEmpty }
            return inBook.enumerated().map { index, pair in
                CatalogBookSection(
                    book: book,
                    title: pair.0.title,
                    entries: pair.1,
                    startsBook: index == 0
                )
            }
        }
    }
}

/// Entries that share a heading within each book, e.g. a clan's in-clan Disciplines. An empty title shows just the
/// book's heading.
package struct CatalogPickerGroup<Entry: CatalogEntry> {
    package let title: String
    package let entries: [Entry]

    package init(_ title: String, _ entries: [Entry]) {
        self.title = title
        self.entries = entries
    }
}


// MARK: - Search

extension String {
    /// Whether a search finds this text, ignoring case and accents, and treating curly and straight quotes and
    /// apostrophes alike, so "Predator's" typed on the keyboard finds "Predator’s Unmatched Pursuit".
    package func matchesSearch(_ search: String) -> Bool {
        Self.foldingQuotes(self).localizedStandardContains(Self.foldingQuotes(search))
    }

    private static func foldingQuotes(_ text: String) -> String {
        var folded = ""
        folded.reserveCapacity(text.count)
        for character in text {
            switch character {
            case "\u{2018}", "\u{2019}", "\u{201A}", "\u{201B}", "\u{2032}", "\u{02BC}", "`", "\u{00B4}":
                folded.append("'")
            case "\u{201C}", "\u{201D}", "\u{201E}", "\u{201F}", "\u{2033}":
                folded.append("\"")
            default:
                folded.append(character)
            }
        }
        return folded
    }
}
