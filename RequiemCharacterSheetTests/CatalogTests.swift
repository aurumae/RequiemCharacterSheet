//
//  CatalogTests.swift
//  RequiemCharacterSheetTests
//

import Foundation
import Testing
@testable import RequiemCharacterSheet
#if SWIFT_PACKAGE
@testable import ChroniclesCore
#endif

/// The bundled catalogs load completely, their cross-references resolve, and characters link to them.
@MainActor
struct CatalogTests {
    private let catalog = Catalog.bundled

    // MARK: - Bundled data

    @Test func bundledCatalogsLoad() {
        #expect(Set(catalog.books.map(\.id)) == ["vtr2e-core", "cofd-core", "thousand-years-of-night", "dark-eras-companion", "dark-eras", "dark-eras-2", "secrets-of-the-covenants", "spilled-blood", "hurt-locker",
                                                  "beast-the-primordial", "nmd-bloodlines-the-resurrected", "nmd-bloodlines-the-devoted"])
        // The counts with the unofficial books follow each "+": Bloodlines: The Resurrected, then Bloodlines: The Devoted
        #expect(catalog.disciplines.all.count == 20 + 5 + 7)
        #expect(catalog.bloodlines.all.count == 12 + 53 + 64)
        // 85 from Vampire: The Requiem, 72 from Chronicles of Darkness that Requiem doesn't reprint,
        // 60 from Secrets of the Covenants, 19 from A Thousand Years of Night, 2 from Dark Eras, 7 from Dark Eras 2,
        // 5 from Spilled Blood, 139 from Hurt Locker and 20 from Beast: The Primordial
        #expect(catalog.merits.all.count == 409 + 24 + 65)
        #expect(catalog.banes.all.count == 14)
        #expect(catalog.clans.all.count == 15 + 0 + 9)
        #expect(catalog.covenants.all.count == 16 + 1)
        #expect(catalog.rituals.all.count == 85 + 63 + 9)
        #expect(catalog.devotions.all.count == 59 + 28 + 73)
        #expect(catalog.mysteries.all.count == 6 + 1 + 4)
        #expect(catalog.scales.all.count == 20 + 5 + 8)
        #expect(catalog.elderBanes.all.count == 5)
    }

    @Test func requiemEntriesTakePrecedenceOverReprints() {
        // Fleet of Foot is in both books; the Requiem version wins
        #expect(catalog.merits.entry("fleet-of-foot")?.source.book == "vtr2e-core")
        #expect(catalog.merits.entry("defensive-combat")?.source == SourceReference(book: "cofd-core", page: 61))
    }

    // MARK: - Hurt Locker

    @Test func hurtLockerAddsMeritsAndConditions() throws {
        let fromBook = { (source: SourceReference) in source.book == "hurt-locker" }
        #expect(catalog.book("hurt-locker")?.name == "Hurt Locker")
        let merits = catalog.merits.all.filter { fromBook($0.source) }
        #expect(merits.count == 139)
        #expect(merits.filter { $0.category == .fighting }.count == 35)
        // The Supernatural Merits, and those of the six minor templates, are for mortals
        let supernatural = merits.filter { $0.category == .supernatural }
        #expect(supernatural.count == 89 && supernatural.allSatisfy(\.unavailableToKindred))
        #expect(merits.filter { $0.category != .supernatural }.allSatisfy { !$0.unavailableToKindred })
        let evasion = try #require(catalog.merits.entry("telekinetic-evasion"))
        #expect(Character().prerequisiteChecks(for: evasion).first?.isUnavailability == true)
        // A Merit and a Condition may share an id: Scarred is both
        #expect(catalog.merits.entry("scarred")?.source.book == "hurt-locker")
        #expect(catalog.conditions.entry("scarred")?.source.book == "vtr2e-core")
        // Lethargic and Hunted are in earlier books too, which keep them
        let conditions = catalog.conditions.all.filter { fromBook($0.source) }
        #expect(conditions.count == 16 && conditions.filter(\.persistent).count == 11)
        #expect(catalog.conditions.entry("lethargic")?.source.book == "vtr2e-core")
        #expect(catalog.conditions.entry("hunted")?.source.book == "dark-eras-2")
        #expect(catalog.conditions.entry("reluctant-aggressor")?.source == SourceReference(book: "hurt-locker", page: 150))
    }

    @Test func hurtLockerHoldsWeaponsArmorEquipmentAndTilts() throws {
        #expect(catalog.weapons.all.count == 65)
        #expect(catalog.weapons.all.filter { $0.kind == .melee }.count == 33)
        #expect(catalog.weapons.all.filter { $0.kind == .ranged }.count == 20)
        #expect(catalog.weapons.all.filter { $0.kind == .explosive }.count == 12)
        let rifle = try #require(catalog.weapons.entry("rifle-big-game"))
        #expect(rifle.kind == .ranged && rifle.damage == 5 && rifle.range == .extreme && rifle.capacity == .low)
        #expect(rifle.initiative == -5 && rifle.strength == 3 && rifle.size == 4 && rifle.availability == 5)
        #expect(rifle.tags.map(\.id) == ["stun"] && rifle.effect != nil && rifle.example != nil)
        // The revolvers follow the chart on p. 133; the copy on p. 152 has their columns out of step
        let revolver = try #require(catalog.weapons.entry("light-revolver"))
        #expect(revolver.range == .long && revolver.capacity == .low && revolver.initiative == 0 && revolver.size == 2)
        // A trait the chart leaves out is absent, not zero
        #expect(catalog.weapons.entry("stake")?.availability == nil)
        #expect(catalog.weapons.entry("kusari-gama")?.damage == nil)
        #expect(catalog.weapons.entry("flamethrower-military")?.damage == nil)
        let thermite = try #require(catalog.weapons.entry("grenade-thermite"))
        #expect(thermite.range == .thrown && thermite.blastArea == 5 && thermite.force == 4)
        #expect(thermite.tags.first { $0.id == "piercing" }?.rating == 8)
        #expect(thermite.tags.first { $0.id == "thrown" }?.detail == "aerodynamic")
        #expect(catalog.weapons.entry("knife-hunting")?.tags.first?.detail == "Crafts or Survival")
        // Every tag a weapon has is explained
        #expect(catalog.weaponTags.all.count == 20)
        #expect(catalog.weapons.all.flatMap(\.tags).allSatisfy { catalog.weaponTags.entry($0.id) != nil })

        #expect(catalog.armor.all.count == 12)
        let vest = try #require(catalog.armor.entry("kevlar-vest"))
        #expect(vest.general == 1 && vest.ballistic == 3 && vest.strength == 1 && vest.defense == 0 && vest.speed == 0)
        #expect(vest.era == "modern" && vest.coverage == ["torso"] && vest.availability == 1)
        #expect(catalog.armor.entry("bomb-suit")?.defense == -5)
        // A helmet has no ratings of its own
        let helmets = catalog.armor.all.filter { $0.coverage == ["head"] }
        #expect(helmets.count == 2 && helmets.allSatisfy { $0.general == nil && $0.ballistic == nil })

        #expect(catalog.equipment.all.count == 30)
        #expect(Set(catalog.equipment.all.compactMap(\.category)) == ["firearms-accessory", "surveillance", "survival"])
        let suit = try #require(catalog.equipment.entry("nbc-suit"))
        #expect(suit.dieBonus == 5 && suit.durability == 1 && suit.size == 5 && suit.structure == 6 && suit.availability == 2)
        #expect(catalog.equipment.entry("spyware")?.durability == nil)

        let tilts = catalog.tilts.all.filter { $0.source.book == "hurt-locker" }
        #expect(tilts.map(\.name) == ["Anticipated Blow", "Bleeding", "Burning", "Pierced Armor", "Pinned"])
        #expect(tilts.allSatisfy { $0.kind == .personal && !$0.cause.isEmpty && !$0.ending.isEmpty })

        let books = Set(catalog.books.map(\.id))
        let sources = catalog.weapons.all.map(\.source) + catalog.weaponTags.all.map(\.source) + catalog.armor.all.map(\.source)
            + catalog.equipment.all.map(\.source) + catalog.tilts.all.map(\.source)
        #expect(sources.allSatisfy { books.contains($0.book) && $0.page != nil })
    }

    @Test func fightingMeritsCarryTheirStyleTags() throws {
        let chin = try #require(catalog.merits.entry("iron-chin"))
        #expect(chin.ratings == [2, 4] && chin.styleTags == ["Attitude (Determined)", "Striking", "Tactical (Street)"])
        #expect(catalog.merits.entry("boxing")?.styleTags == ["Striking"])
        // Only Hurt Locker prints them, and only on Fighting Merits and its two other Styles
        let tagged = catalog.merits.all.filter { !$0.styleTags.isEmpty }
        #expect(tagged.count == 32 && tagged.allSatisfy { $0.source.book == "hurt-locker" })
        // Its extra maneuvers for a core Style are an entry of their own with the Style's name, and may have two at a dot
        let grappling = try #require(catalog.merits.entry("grappling-hurt-locker"))
        #expect(grappling.name == "Grappling" && grappling.ratings == [1, 2, 3, 4, 5])
        #expect(grappling.styleManeuvers.map(\.dots) == [1, 2, 3, 4, 4, 5, 5])
        #expect(catalog.merits.entry("martial-arts-hurt-locker")?.styleManeuvers.count == 5)
        // The name alone still means the core book's
        #expect(catalog.merits.entry(named: "Grappling")?.id == "grappling")
        #expect(catalog.merits.entry(named: "Martial Arts")?.id == "martial-arts")
    }

    @Test func everyClanBaneStartsAtHumanitySix() {
        #expect(catalog.clans.all.allSatisfy { $0.bane.humanityThreshold == 6 })
    }

    @Test func covenantsCitePages() {
        #expect(catalog.covenants.all.allSatisfy { $0.source.page != nil })
    }

    @Test func everyEntryCitesALoadedBook() {
        let books = Set(catalog.books.map(\.id))
        let sources = catalog.disciplines.all.map(\.source) + catalog.merits.all.map(\.source)
            + catalog.banes.all.map(\.source) + catalog.clans.all.map(\.source) + catalog.covenants.all.map(\.source)
            + catalog.rituals.all.map(\.source) + catalog.devotions.all.map(\.source)
            + catalog.mysteries.all.map(\.source) + catalog.scales.all.map(\.source)
            + catalog.elderBanes.all.map(\.source)
        #expect(sources.allSatisfy { books.contains($0.book) })
    }

    @Test func disciplinesCoverEveryDot() {
        for discipline in catalog.disciplines.all {
            switch discipline.kind {
            case .powers:
                #expect(discipline.powers.map(\.dots) == (1...5).map { $0...$0 }, "\(discipline.name)")
            case .scaling:
                #expect(discipline.powers.map(\.dots) == [1...5], "\(discipline.name)")
            case .ritual:
                #expect(discipline.powers.isEmpty, "\(discipline.name)")
                #expect(discipline.ritualRules != nil, "\(discipline.name)")
            }
        }
    }

    @Test func dicePoolsUseKnownSkills() {
        let skills = catalog.disciplines.all.flatMap(\.powers).compactMap { $0.dicePool?.skill }
        #expect(!skills.isEmpty)
        #expect(skills.allSatisfy { SkillDefinition.withID($0) != nil })
    }

    @Test func clansReferenceCatalogDisciplines() {
        for clan in catalog.clans.all {
            #expect(clan.favoredAttributes.count == 2, "\(clan.name)")
            #expect(clan.disciplines.count == 3, "\(clan.name)")
            #expect(clan.disciplines.allSatisfy { catalog.disciplines.entry($0) != nil }, "\(clan.name)")
        }
        #expect(catalog.clans.entry("akhud")?.disciplines.contains("praestantia") == true)
    }

    @Test func meritPrerequisitesReferenceKnownTraits() {
        let prerequisites = catalog.merits.all.flatMap { $0.prerequisites + $0.prerequisitesAnyOf.flatMap { $0 } }
        for prerequisite in prerequisites {
            let id = prerequisite.id ?? ""
            switch prerequisite.kind {
            case .attribute:
                #expect(AttributeKind(rawValue: id) != nil, "attribute \(id)")
            case .skill:
                #expect(SkillDefinition.withID(SkillID(id)) != nil, "skill \(id)")
            case .merit:
                #expect(catalog.merits.entry(id) != nil, "merit \(id)")
            case .discipline:
                #expect(catalog.disciplines.entry(id) != nil, "discipline \(id)")
            case .covenant, .notCovenant:
                #expect(catalog.covenants.entry(id) != nil, "covenant \(id)")
            case .clan:
                #expect(catalog.clans.entry(id) != nil, "clan \(id)")
            case .bloodline:
                #expect(catalog.bloodlines.entry(id) != nil, "bloodline \(id)")
            case .template:
                // The kind of character, as printed, e.g. "Beast"; no catalog lists them
                #expect(!id.isEmpty && prerequisite.text?.isEmpty == false, "template \(id)")
            case .bloodPotency, .willpower, .other:
                break
            default:
                // Every kind the catalogs use must be one the app checks or shows
                Issue.record("Unknown prerequisite kind \(prerequisite.kind.rawValue)")
            }
        }
    }

    @Test func secretsOfTheCovenantsIsLoaded() throws {
        let book = "secrets-of-the-covenants"
        #expect(catalog.book(book)?.name == "Secrets of the Covenants")
        #expect(catalog.merits.all.filter { $0.source.book == book }.count == 60)
        #expect(catalog.rituals.all.filter { $0.source.book == book }.count == 28)
        #expect(catalog.scales.all.filter { $0.source.book == book }.count == 4)
        #expect(catalog.conditions.all.filter { $0.source.book == book }.count == 3)
        // Every entry cites a page of the appendix
        #expect(catalog.merits.all.filter { $0.source.book == book }.allSatisfy { (177...202).contains($0.source.page ?? 0) })
        // Its Coils have no Mystery to follow
        #expect(catalog.mysteries.all.filter { $0.coilOnly && $0.source.book == book }.map(\.id).sorted() == ["coil-of-zirnitra", "coil-of-ziva"])
        // Scales point at real Coil tiers
        for scale in catalog.scales.all {
            for coil in scale.prerequisiteCoils {
                #expect(catalog.mysteries.entry(coil.mystery)?.tiers.contains { $0.id == coil.tier } == true, "\(scale.name)")
            }
        }
    }

    @Test func aThousandYearsOfNightIsLoaded() throws {
        let book = "thousand-years-of-night"
        #expect(catalog.book(book)?.name == "A Thousand Years of Night")
        #expect(catalog.clans.all.filter { $0.source.book == book }.map(\.id) == ["akhud", "hollow-mekhet", "julii", "pijavica"])
        #expect(catalog.merits.all.filter { $0.source.book == book }.count == 19)
        #expect(catalog.devotions.all.filter { $0.source.book == book }.count == 11)
        #expect(catalog.rituals.all.filter { $0.source.book == book }.count == 6)
        #expect(catalog.conditions.all.filter { $0.source.book == book }.count == 15)
        #expect(catalog.archetypes.all.filter { $0.source.book == book }.count == 3)
        // Its Leveraged is a different Condition from the Chronicles of Darkness one
        #expect(catalog.conditions.entry("leveraged")?.source.book == "cofd-core")
        #expect(catalog.conditions.entry("leveraged-ghoul")?.source.book == book)
        // The Coil of the Quintessence is learned within the Mystery of the Voivode
        let quintessence = try #require(catalog.mysteries.entry("coil-of-the-quintessence"))
        #expect(quintessence.coilOnly)
        #expect(quintessence.partOfMystery == "mystery-of-the-voivode")
    }

    @Test func pickersGroupEntriesByBook() {
        let clans = CatalogBookSection.sections([CatalogPickerGroup("", catalog.clans.all)])
        #expect(clans.map(\.book.name) == ["Vampire: The Requiem Second Edition", "Dark Eras 2", "Night Horrors: Spilled Blood", "A Thousand Years of Night"])
        #expect(clans.last?.entries.map(\.id) == ["akhud", "hollow-mekhet", "julii", "pijavica"])
        #expect(clans.allSatisfy { $0.startsBook })

        // Within a book, groups keep their order
        let inClan = catalog.disciplines.all.filter { ["celerity", "praestantia"].contains($0.id) }
        let others = catalog.disciplines.all.filter { ["auspex"].contains($0.id) }
        let disciplines = CatalogBookSection.sections([
            CatalogPickerGroup("In-clan", inClan),
            CatalogPickerGroup("Other", others),
        ])
        #expect(disciplines.map(\.title) == ["In-clan", "Other", "In-clan"])
        #expect(disciplines.map(\.startsBook) == [true, false, true])
        #expect(disciplines.last?.book.id == "thousand-years-of-night")
    }

    @Test func elderBanesDeepenTheFiveClans() {
        #expect(catalog.elderBanes.all.map(\.clan) == ["daeva", "gangrel", "mekhet", "nosferatu", "ventrue"])
        #expect(catalog.elderBanes.all.allSatisfy { $0.humanityThreshold == 3 && catalog.clans.entry($0.clan) != nil })
    }

    @Test func darkErasCovenantsAreLoaded() throws {
        #expect(catalog.book("dark-eras")?.name == "Dark Eras")
        #expect(catalog.covenants.entry("gallows-post")?.source.book == "dark-eras-companion")
        // The Al-Hamasoun of The Soulless and the Dead are the Ahl al-Mumit, listed once where they're written up
        #expect(catalog.covenants.entry("al-hamasoun") == nil)
        #expect(catalog.covenants.entry("ahl-al-mumit")?.source.book == "dark-eras-2")
        #expect(catalog.covenants.entry("weihan-cynn")?.source.book == "dark-eras")
        #expect(catalog.merits.all.filter { $0.source.book == "dark-eras" }.map(\.id) == ["envoy", "contract-with-the-uncanny"])
        // Covenant Status can be taken for any covenant in the catalogs
        let status = try #require(catalog.merits.entry("covenant-status"))
        let options = try #require(Character().qualifierOptions(for: status))
        #expect(["Gallows Post", "Weihan Cynn", "Ahl al-Mumit", "Invictus"].allSatisfy(options.contains))
    }

    @Test func gallowsPostTakesCarthianMeritsWithItsOwnStatus() throws {
        // Not counting Bloodlines: The Resurrected's version of Denouncement, which that book makes a Law
        let laws = catalog.merits.all.filter { $0.group == "carthian-law" && catalog.book($0.source.book)?.official == true }.map(\.id)
        #expect(laws.count == 12)
        #expect(laws.contains("stare-decisis") && laws.contains("lex-terrae"))

        let lexTerrae = try #require(catalog.merits.entry("lex-terrae"))
        let carthianPull = try #require(catalog.merits.entry("carthian-pull"))
        let character = Character()
        character.covenantSource = .catalog("gallows-post")
        character.merits.append(Merit(source: .catalog("feeding-grounds"), rating: 1))
        character.merits.append(Merit(source: .catalog("covenant-status"), qualifier: "Gallows Post", rating: 1))
        #expect(character.unmetPrerequisites(for: lexTerrae).map(\.description) == ["Gallows Post Status 2"])
        character.merits[1].rating = 2
        #expect(character.unmetPrerequisites(for: lexTerrae).isEmpty)
        // Carthian Merits that aren't Laws use Gallows Post Status too
        #expect(character.unmetPrerequisites(for: carthianPull).isEmpty)
        let thug = try #require(catalog.merits.entry("jack-booted-thug"))
        #expect(character.unmetPrerequisites(for: thug).map(\.description) == ["City Status", "Intimidation 3"])
        // Every Merit that asks for Carthian Status is covered
        let gallowsPost = try #require(catalog.covenants.entry("gallows-post"))
        let carthian = catalog.merits.all.filter { merit in
            merit.prerequisites.contains { $0.kind == .covenant && $0.id == "carthian-movement" }
        }
        #expect(carthian.count > 12)
        #expect(carthian.allSatisfy { merit in
            gallowsPost.meritGroups.contains { $0.inPlaceOf == "carthian-movement" && $0.covers(merit) }
        })
        // Others still need Carthian Status for the Laws
        character.covenantSource = .catalog("invictus")
        #expect(character.unmetPrerequisites(for: lexTerrae).map(\.description) == ["Carthian Movement Status 2"])
    }

    @Test func historicalCovenantStatusCountsAsAModernOne() throws {
        let character = Character()
        character.covenantSource = .catalog("circles-of-mor")
        character.merits.append(Merit(source: .catalog("covenant-status"), qualifier: "Circles of Mor", rating: 2))
        #expect(character.covenantStatus("circle-of-the-crone") == 2)
        #expect(character.covenantStatus("invictus") == 0)

        let apostle = try #require(catalog.merits.entry("parliaments-apostle"))
        #expect(character.unmetPrerequisites(for: apostle).isEmpty)
        // Merits of the Crone take Circle of Mor Status, and are worded for it
        let crone = try #require(catalog.merits.all.first { merit in
            merit.prerequisites.contains { $0.kind == .covenant && $0.id == "circle-of-the-crone" && ($0.minimum ?? 1) >= 3 }
        })
        #expect(character.unmetPrerequisites(for: crone).contains { $0.description.hasPrefix("Circles of Mor Status") })
    }

    @Test func goldenAgeCovenantsTeachSorceryAndShareMerits() throws {
        let theban = try #require(catalog.disciplines.entry("theban-sorcery"))
        let cruac = try #require(catalog.disciplines.entry("cruac"))
        let kimiya = try #require(catalog.disciplines.entry("kimiya"))
        #expect(kimiya.kind == .ritual && kimiya.ritualRules?.humanity == RitualRules.HumanityRule.none)
        #expect(catalog.rituals.all.filter { $0.discipline == "kimiya" }.count == 5)

        let character = Character()
        character.covenantSource = .catalog("ahl-al-mumit")
        #expect(character.ritualLearningWarning(for: theban) == "Learning rituals requires Lancea et Sanctum or Ahl al-Mumit Status 1")
        character.merits.append(Merit(source: .catalog("covenant-status"), qualifier: "Ahl al-Mumit", rating: 1))
        #expect(character.ritualLearningWarning(for: theban) == nil)
        #expect(character.ritualLearningWarning(for: kimiya) == "Learning rituals requires Jaliniyya Status 1")

        // The Fir'awn work Crúac and take Altar as though Acolytes, with their own Status
        let altar = try #require(catalog.merits.entry("altar"))
        character.covenantSource = .catalog("firawn")
        character.merits[0].qualifier = "Fir'awn"
        #expect(character.ritualLearningWarning(for: cruac) == nil)
        #expect(character.unmetPrerequisites(for: altar).isEmpty)
    }

    @Test func theTenthChoirTeachesTherion() throws {
        let therion = try #require(catalog.disciplines.entry("therion"))
        #expect(therion.kind == .ritual)
        #expect(therion.ritualRules?.humanity == .breakingPointAtSixMinusDots)
        #expect(catalog.rituals.all.filter { $0.discipline == "therion" }.count == 7)
        let character = Character()
        #expect(character.ritualLearningWarning(for: therion) == "Learning rituals requires Tenth Choir Status 1")
        character.covenantSource = .catalog("tenth-choir")
        character.merits.append(Merit(source: .catalog("covenant-status"), qualifier: "Tenth Choir", rating: 1))
        #expect(character.ritualLearningWarning(for: therion) == nil)
        #expect(catalog.rituals.entry("trials-of-job")?.discipline == "theban-sorcery")
    }

    @Test func spilledBloodBloodlinesAndCovenants() throws {
        let book = "spilled-blood"
        #expect(catalog.clans.all.filter { $0.source.book == book }.count == 5)
        #expect(catalog.bloodlines.all.filter { $0.source.book == book }.count == 10)
        #expect(catalog.covenants.all.filter { $0.source.book == book }.map(\.id).sorted() == ["belials-brood", "esoteric-order-of-the-golden-star"])

        // Any-clan bloodlines accept every clan, including the new ones
        let penumbrae = try #require(catalog.bloodlines.entry("penumbrae"))
        #expect(penumbrae.accepts(clan: "amari") && penumbrae.accepts(clan: "ventrue"))
        #expect(penumbrae.parentClansText == "Any clan")
        #expect(catalog.bloodlines.entry("vilseduire")?.parentClansText == "Daeva or Nosferatu")

        // Bloodline-only Devotions check the bloodline
        let look = try #require(catalog.devotions.entry("the-look"))
        let character = Character()
        character.clan = "Daeva"
        #expect(character.unmetPrerequisites(for: look).map(\.description).contains("Bloodline: Lidérc"))
        character.bloodline = "Lidérc"
        #expect(!character.unmetPrerequisites(for: look).map(\.description).contains("Bloodline: Lidérc"))

        // An Icelus Ventrue takes Dream Visions as though Mekhet
        let dreamVisions = try #require(catalog.merits.entry("dream-visions"))
        character.clan = "Ventrue"
        character.bloodline = "Icelus"
        #expect(character.unmetPrerequisites(for: dreamVisions).isEmpty)

        // Triadic Evolution is learned by membership, not Status
        let triadic = try #require(catalog.disciplines.entry("triadic-evolution"))
        #expect(character.ritualLearningWarning(for: triadic) == "Learning rituals requires membership of Belial's Brood")
        character.covenantSource = .catalog("belials-brood")
        #expect(character.ritualLearningWarning(for: triadic) == nil)

        // Siphoning Scales work with any Coil at 2
        let tether = try #require(catalog.scales.entry("spirit-tether"))
        #expect(!character.meetsPrerequisite(of: tether))
        character.coils.append(Coil(mystery: .catalog("mystery-of-the-wyrm"), rating: 2))
        #expect(character.meetsPrerequisite(of: tether))
    }

    @Test func theDukhanTakeDreamVisionsAsThoughMekhet() throws {
        let dreamVisions = try #require(catalog.merits.entry("dream-visions"))
        let character = Character()
        character.clan = "Dukhan"
        #expect(character.unmetPrerequisites(for: dreamVisions).isEmpty)
        character.clan = "Daeva"
        #expect(character.unmetPrerequisites(for: dreamVisions).map(\.description) == ["Clan: Mekhet"])
    }

    @Test func theBronHaveTheirOwnFavoredAttributes() throws {
        let bron = try #require(catalog.bloodlines.entry("bron"))
        #expect(bron.favoredAttributes == [.stamina, .presence])
        #expect(bron.disciplines.contains("crochan"))
        #expect(catalog.disciplines.entry("crochan")?.powers.count == 5)

        let character = Character()
        character.clan = "Ventrue"
        character.bloodline = "Bron"
        #expect(character.favoredAttributesText == "Presence (Ventrue and Bron), Resolve (Ventrue) or Stamina (Bron)")
    }

    @Test func notBeingInACovenantIsChecked() throws {
        let laity = try #require(catalog.merits.entry("laity"))
        let character = Character()
        character.covenantSource = .catalog("invictus")
        #expect(character.unmetPrerequisites(for: laity).isEmpty)
        character.covenantSource = .catalog("lancea-et-sanctum")
        #expect(character.unmetPrerequisites(for: laity).map(\.description) == ["Not a member of the Lancea et Sanctum"])
    }

    @Test func flockAddsToHerd() throws {
        let character = Character()
        character.merits.append(Merit(source: .catalog("herd"), rating: 4))
        #expect(character.meritBonus(for: "herd") == 0)
        character.merits.append(Merit(source: .catalog("flock"), rating: 3))

        // Above five, as the book allows
        #expect(character.meritBonus(for: "herd") == 3)
        #expect(character.meritBonus(for: "flock") == 0)
    }

    @Test func willpowerRequirementIsChecked() throws {
        let mobilizeOutrage = try #require(catalog.merits.entry("mobilize-outrage"))
        let character = Character()
        character.covenantSource = .catalog("carthian-movement")
        character.merits.append(Merit(source: .catalog("covenant-status"), qualifier: "Carthian Movement", rating: 1))
        character.skill(.brawl)?.rating = 2
        func resolve() -> Attribute? { character.attributes.first { $0.kind == .resolve } }
        func composure() -> Attribute? { character.attributes.first { $0.kind == .composure } }
        resolve()?.rating = 2
        composure()?.rating = 2
        #expect(character.unmetPrerequisites(for: mobilizeOutrage).map(\.description) == ["Willpower 5"])

        composure()?.rating = 3
        #expect(character.unmetPrerequisites(for: mobilizeOutrage).isEmpty)
    }

    @Test func meritsHaveRatings() {
        #expect(catalog.merits.all.allSatisfy { !$0.ratings.isEmpty && $0.ratings.allSatisfy { (1...5).contains($0) } })
    }

    // MARK: - Name matching

    @Test func namesMatchIgnoringCaseAndLeadingThe() {
        #expect(catalog.disciplines.source(named: "vigor") == .catalog("vigor"))
        #expect(catalog.covenants.source(named: "The Invictus") == .catalog("invictus"))
        #expect(catalog.clans.source(named: "akhud") == .catalog("akhud"))
    }

    @Test func partlyTypedNamesStayCustom() {
        // A trailing space means the player is still typing, e.g. "Vigor Boost"
        #expect(catalog.disciplines.source(named: "Vigor ") == .custom("Vigor "))
        #expect(catalog.disciplines.source(named: "Blood Sorcery") == .custom("Blood Sorcery"))
    }

    @Test func meritQualifiersAreParsed() {
        let language = Merit(name: "Language (French)", rating: 1)
        #expect(language.source == .catalog("language"))
        #expect(language.qualifier == "French")
        #expect(language.name == "Language (French)")

        // From the Chronicles of Darkness catalog
        let defensiveCombat = Merit(name: "Defensive Combat (Brawl)", rating: 1)
        #expect(defensiveCombat.source == .catalog("defensive-combat"))
        #expect(defensiveCombat.qualifier == "Brawl")

        let homebrew = Merit(name: "Homebrew Merit (Variant)", rating: 1)
        #expect(homebrew.source == .custom("Homebrew Merit (Variant)"))
        #expect(homebrew.qualifier == nil)
    }

    @Test func typingANameLinksToTheCatalog() {
        let discipline = Discipline()
        discipline.name = "Praestantia"
        #expect(discipline.entry?.id == "praestantia")

        let character = Character()
        character.clan = "Daeva"
        #expect(character.clanEntry?.bane.name == "The Wanton Curse")
    }

    // MARK: - Saves

    @Test func olderSavesLinkNamesToTheCatalog() throws {
        let character = try JSONDecoder().decode(Character.self, from: Data("""
        {
          "schemaVersion": 4,
          "clan": "Akhud",
          "covenant": "Ordo Dracul",
          "disciplines": [{"name": "Vigor", "rating": 2}, {"name": "Homebrew Power", "rating": 1}],
          "merits": [{"name": "Language (French)", "rating": 1}, {"name": "Defensive Combat (Brawl)", "rating": 1}],
          "banes": [{"text": "Bells"}, {"text": "Cannot cross running water"}]
        }
        """.utf8))

        #expect(character.clanSource == .catalog("akhud"))
        #expect(character.covenantSource == .catalog("ordo-dracul"))
        #expect(character.disciplines.map(\.source) == [.catalog("vigor"), .custom("Homebrew Power")])
        #expect(character.disciplines.map(\.rating) == [2, 1])
        #expect(character.merits.map(\.source) == [.catalog("language"), .catalog("defensive-combat")])
        #expect(character.merits.map(\.qualifier) == ["French", "Brawl"])
        #expect(character.banes.map(\.source) == [.catalog("bells"), .custom("Cannot cross running water")])

        // Rules that still match by name keep working
        #expect(character.hasDefensiveCombatBrawl)
        #expect(character.attributeBonus(for: .strength) == 2)
    }

    @Test func traitSourcesAreSaved() throws {
        let character = Character()
        character.clan = "Mekhet"
        character.covenant = "Homebrew Covenant"
        character.disciplines = [Discipline(name: "Auspex", rating: 3)]
        character.merits = [Merit(name: "Status (Harpies)", rating: 2)]

        let data = try JSONEncoder().encode(character)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let disciplines = try #require(json["disciplines"] as? [[String: Any]])
        let merits = try #require(json["merits"] as? [[String: Any]])

        #expect(json["schemaVersion"] as? Int == 10)
        #expect((json["clan"] as? [String: String]) == ["catalog": "mekhet"])
        #expect((json["covenant"] as? [String: String]) == ["custom": "Homebrew Covenant"])
        #expect((disciplines.first?["source"] as? [String: String]) == ["catalog": "auspex"])
        #expect(disciplines.first?["name"] == nil)
        #expect(merits.first?["qualifier"] as? String == "Harpies")

        let reloaded = try JSONDecoder().decode(Character.self, from: data)
        #expect(reloaded.clan == "Mekhet")
        #expect(reloaded.covenant == "Homebrew Covenant")
        #expect(reloaded.disciplines.first?.name == "Auspex")
        #expect(reloaded.merits.first?.name == "Status (Harpies)")
    }

    @Test func unknownCatalogIDsAreKept() throws {
        let character = try JSONDecoder().decode(Character.self, from: Data("""
        {"disciplines": [{"source": {"catalog": "some-future-discipline"}, "rating": 2}]}
        """.utf8))

        #expect(character.disciplines.first?.name == "some-future-discipline")
        let reloaded = try JSONDecoder().decode(Character.self, from: JSONEncoder().encode(character))
        #expect(reloaded.disciplines.first?.source == .catalog("some-future-discipline"))
    }

    // MARK: - Unofficial content (Bloodlines: The Resurrected)

    private let resurrected = "nmd-bloodlines-the-resurrected"

    @Test func unofficialBooksLoadLastAndStayOutOfPickersUntilAsked() throws {
        let book = try #require(catalog.books.last)
        #expect(book.id == resurrected && !book.official && book.name == "Bloodlines: The Resurrected")
        // After every official book, in the order of their file names
        #expect(catalog.books.suffix(2).map(\.id) == [devoted, resurrected])
        #expect(catalog.books.dropLast(2).allSatisfy { $0.official })
        #expect(catalog.books.hasUnofficial)

        let groups = [CatalogPickerGroup("", catalog.bloodlines.all)]
        #expect(!CatalogBookSection.sections(groups).contains { $0.book.id == resurrected })
        #expect(CatalogBookSection.sections(groups, includingUnofficial: true).last?.book.id == resurrected)
        // Covenant Status isn't offered for an unofficial covenant either, unless it's the character's own
        let status = try #require(catalog.merits.entry("covenant-status"))
        let character = Character()
        #expect(character.qualifierOptions(for: status)?.contains("Harbingers") == false)
        character.covenantSource = .catalog("harbingers")
        #expect(character.qualifierOptions(for: status)?.contains("Harbingers") == true)
        character.covenantSource = .custom("")
        character.showsUnofficialContent = true
        #expect(character.qualifierOptions(for: status)?.contains("Harbingers") == true)
        // A book with pages is cited by them, not by a web address
        #expect(catalog.bloodlines.entry("alucinor")?.source.citation() == "Bloodlines: The Resurrected, p. 7")
    }

    @Test func aTypedNameNeverPicksUpAnUnofficialEntry() throws {
        // Found by id, which is what choosing from a list saves
        #expect(catalog.bloodlines.entry("sangiovanni")?.name == "Sangiovanni")
        #expect(catalog.bloodlines.entry(named: "Sangiovanni") == nil)
        // A name both kinds of book use is the official one's
        #expect(catalog.bloodlines.entry(named: "Bron")?.id == "bron")
        #expect(catalog.bloodlines.entry(named: "Morbus")?.source.book == "dark-eras-companion")

        let character = Character()
        character.bloodline = "Sangiovanni"
        #expect(character.bloodlineSource == .custom("Sangiovanni") && character.bloodlineEntry == nil)
        #expect(Discipline(name: "Necromancy", rating: 1).source == .custom("Necromancy"))
        #expect(Merit(name: "Cauchemar's Kiss", rating: 1).source == .custom("Cauchemar's Kiss"))

        // Nor is one picked up when an older save is opened
        let saved = try JSONDecoder().decode(Character.self, from: Data("""
        {"bloodline": {"custom": "Toreador"}, "covenant": {"custom": "Harbingers"},
         "merits": [{"source": {"custom": "Family Crypt"}, "rating": 2}]}
        """.utf8))
        #expect(saved.bloodlineSource == .custom("Toreador"))
        #expect(saved.covenantSource == .custom("Harbingers"))
        #expect(saved.merits.first?.source == .custom("Family Crypt"))
    }

    @Test func unofficialContentIsSavedOnlyWhenOnAndNeedsVersion13() throws {
        let character = Character()
        func saved() throws -> [String: Any] {
            try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(character)) as? [String: Any])
        }
        #expect(!character.showsUnofficialContent)
        #expect(try saved()["showsUnofficialContent"] == nil)
        #expect(try saved()["schemaVersion"] as? Int == 10)

        character.showsUnofficialContent = true
        character.bloodlineSource = .catalog("apollinaire")
        #expect(try saved()["showsUnofficialContent"] as? Bool == true)
        #expect(try saved()["schemaVersion"] as? Int == 13)
        let reloaded = try JSONDecoder().decode(Character.self, from: JSONEncoder().encode(character))
        #expect(reloaded.showsUnofficialContent && reloaded.bloodline == "Apollinaire")

        // Switching it off hides the books again but takes nothing off the sheet
        character.showsUnofficialContent = false
        #expect(try saved()["showsUnofficialContent"] == nil)
        #expect(try saved()["schemaVersion"] as? Int == 10)
        #expect(character.bloodlineEntry?.id == "apollinaire")
    }

    @Test func theResurrectedsBloodlinesHaveTheirGifts() throws {
        let bloodlines = catalog.bloodlines.all.filter { $0.source.book == resurrected }
        // 12 written up in full, the Zelani's optional variant, 28 in brief, and its versions of 12 from other books
        #expect(bloodlines.count == 12 + 1 + 28 + 12)
        // Every one the book writes up itself has a gift; so do the others where its errata name one
        #expect(bloodlines.filter { $0.countsAs == nil || $0.source.page ?? 0 < 82 }.allSatisfy { $0.gift != nil })
        #expect(bloodlines.filter { $0.gift != nil }.count == 41 + 5)

        let annunaku = try #require(catalog.bloodlines.entry("annunaku"))
        #expect(annunaku.gift?.name == "Home Sweet Home" && annunaku.gift?.page == 14)
        #expect(annunaku.parentClans == ["gangrel"] && annunaku.favoredAttributes == [.resolve, .stamina])
        #expect(annunaku.disciplines == ["animalism", "auspex", "protean", "resilience"])
        #expect(annunaku.bane.name == "The Feudal Curse")
        #expect(catalog.bloodlines.entry("ankou-bloodlines-the-resurrected")?.gift?.name == "Fear the Reaper")
        // Every reference from the book's entries resolves
        for bloodline in bloodlines {
            #expect(bloodline.disciplines.allSatisfy { catalog.disciplines.entry($0) != nil }, "\(bloodline.name)")
            #expect(bloodline.parentClans.allSatisfy { catalog.clans.entry($0) != nil }, "\(bloodline.name)")
            #expect(bloodline.countsAs.map { catalog.bloodlines.entry($0) != nil } ?? true, "\(bloodline.name)")
        }
    }

    @Test func anotherBooksVersionOfABloodlineCountsAsTheOriginal() throws {
        let character = Character()
        character.clanSource = .catalog("daeva")
        character.bloodlineSource = .catalog("liderc-bloodlines-the-resurrected")
        #expect(character.isOfBloodline("liderc") && !character.isOfBloodline("nosoi"))
        // The Lidérc's own Devotion from Spilled Blood, and this book's version of another
        let giveAndTake = try #require(catalog.devotions.entry("the-give-and-take"))
        #expect(character.prerequisiteChecks(for: giveAndTake).first { $0.description.hasPrefix("Bloodline") }?.isMet == true)
        let revised = try #require(catalog.devotions.entry("the-one-that-got-away-bloodlines-the-resurrected"))
        #expect(revised.prerequisites.contains { $0.kind == .discipline && $0.id == "majesty" && $0.minimum == 2 })
        character.bloodlineSource = .catalog("liderc")
        #expect(character.prerequisiteChecks(for: revised).first { $0.description.hasPrefix("Bloodline") }?.isMet == true)

        // The rewritten Crochan belongs to every Bron, and to no one else
        let crochan = try #require(catalog.disciplines.entry("crochan-bloodlines-the-resurrected"))
        #expect(crochan.kind == .scaling && crochan.name == "Crochan")
        #expect(character.reasonCantLearn(crochan) == "Only the Bron bloodline can learn Crochan")
        for bron in ["bron", "bron-bloodlines-the-resurrected", "bron-dark-eras-2-revised"] {
            character.bloodlineSource = .catalog(bron)
            #expect(character.reasonCantLearn(crochan) == nil, "\(bron)")
        }
        #expect(catalog.bloodlines.entry("bron-dark-eras-2-revised")?.name == "Bron (Dark Eras 2, revised)")
    }

    @Test func theSeptemiKeepTheirClansSharedDisciplines() throws {
        let septemi = try #require(catalog.bloodlines.entry("septemi"))
        #expect(septemi.parentClans.isEmpty && septemi.disciplines == ["abjurism", "majesty"])
        let character = Character()
        character.bloodlineSource = .catalog("septemi")
        let expected: [CatalogEntryID: Set<CatalogEntryID>] = [
            "daeva": ["abjurism", "majesty", "celerity", "vigor"],
            "mekhet": ["abjurism", "majesty", "celerity", "obfuscate"],
            "gangrel": ["abjurism", "majesty", "animalism", "resilience"],
            "nosferatu": ["abjurism", "majesty", "obfuscate", "vigor"],
            "ventrue": ["abjurism", "majesty", "animalism", "resilience"],
        ]
        for (clan, disciplines) in expected {
            character.clanSource = .catalog(clan)
            #expect(character.inClanDisciplines == disciplines, "\(clan)")
        }
        // In-clan dots cost 3 Experiences, the clan's lost Discipline 4
        character.clanSource = .catalog("mekhet")
        character.disciplines = [Discipline(name: "Obfuscate", rating: 0), Discipline(name: "Auspex", rating: 0)]
        #expect(character.experienceCost(of: TraitKey(.discipline, character.disciplines[0].id.uuidString), level: 1) == 3)
        #expect(character.experienceCost(of: TraitKey(.discipline, character.disciplines[1].id.uuidString), level: 1) == 4)
        // Other bloodlines' Disciplines replace the clan's, as before
        character.bloodlineSource = .catalog("alucinor")
        #expect(character.inClanDisciplines == ["auspex", "celerity", "nightmare", "obfuscate"])
    }

    @Test func tezcatlIsTheNahuallisOwnMystery() throws {
        let tezcatl = try #require(catalog.mysteries.entry("tezcatl"))
        #expect(tezcatl.bloodline == "nahualli" && tezcatl.tiers.map(\.dots) == [1, 2, 3, 4, 5])
        #expect(catalog.scales.all.filter { $0.mystery == "tezcatl" }.count == 5)

        let character = Character()
        #expect(!character.showsCoils)
        character.bloodlineSource = .catalog("nahualli")
        // Offered to a Nahualli outside the Ordo Dracul, and learned as their Mystery
        #expect(character.showsCoils)
        character.chooseMystery(.catalog("tezcatl"))
        let coil = try #require(character.coils.first)
        coil.rating = 2
        #expect(character.isMysteryCoil(coil) && character.warning(for: coil) == nil)
        #expect(character.experienceCost(of: TraitKey(.coil, coil.id.uuidString), level: 3) == 3)

        character.bloodlineSource = .custom("")
        #expect(character.warning(for: coil) == "Only the Nahualli bloodline can learn this")
    }

    @Test func necromancyIsLearnedWithoutACovenant() throws {
        let necromancy = try #require(catalog.disciplines.entry("necromancy"))
        let rules = try #require(necromancy.ritualRules)
        #expect(necromancy.kind == .ritual && rules.covenant == nil)
        #expect(rules.humanity == .breakingPointAtSeven)
        #expect(rules.castingPool.attribute == .resolve && rules.castingPool.skill == SkillID(rawValue: "occult"))

        let character = Character()
        character.disciplines = [Discipline(id: UUID(), source: .catalog("necromancy"), rating: 2)]
        #expect(character.ritualLearningWarning(for: necromancy) == nil)
        #expect(Character.ritualRequirementText(for: necromancy).isEmpty)
        #expect(character.humanityCap == nil)
        // Crúac still needs its covenant
        let cruac = try #require(catalog.disciplines.entry("cruac"))
        #expect(character.ritualLearningWarning(for: cruac) != nil)

        let rites = catalog.rituals.all.filter { $0.discipline == "necromancy" }
        #expect(rites.allSatisfy { $0.sacrament == nil })
        let darkenedSoul = try #require(catalog.rituals.entry("darkened-soul"))
        #expect(darkenedSoul.dots == 1 && darkenedSoul.targetSuccesses == 8 && darkenedSoul.sacrifice == "A candle")
        #expect(darkenedSoul.focus == nil && darkenedSoul.source.page == 62)
        let soulJar = try #require(catalog.rituals.entry("soul-jar"))
        #expect(soulJar.dots == 2 && soulJar.focus != nil && soulJar.sacrifice == nil)
        // An Advanced version is a rite of its own at the higher dots
        #expect(catalog.rituals.entry("soul-jar-advanced")?.dots == 3)
        #expect(rites.filter { $0.name.contains("(Advanced") }.count == 13)
        #expect(character.warnings(for: Ritual(source: .catalog("soul-jar-advanced"))) == ["Requires Necromancy 3"])

        #expect(catalog.covenants.entry("harbingers")?.source.page == 70)
        #expect(catalog.tilts.entry("poor-light")?.kind == .environmental)
    }

    // MARK: - Bloodlines: The Devoted

    private let devoted = "nmd-bloodlines-the-devoted"

    @Test func theDevotedsBloodlinesAndClansResolve() throws {
        let bloodlines = catalog.bloodlines.all.filter { $0.source.book == devoted }
        // 30 written up in full, the Dunia as a Gangrel line, 26 in brief, and the Betrayed's 7 Specters
        #expect(bloodlines.count == 30 + 1 + 26 + 7)
        // 9 of the 30 and 2 of the 26 are in Bloodlines: The Resurrected too, where the others are written up
        let versions = bloodlines.filter { $0.id.hasSuffix("-bloodlines-the-devoted") }
        #expect(versions.count == 9 + 2)
        #expect(versions.allSatisfy { $0.countsAs.flatMap { catalog.bloodlines.entry($0) }?.source.book == resurrected })
        for bloodline in bloodlines {
            #expect(bloodline.disciplines.allSatisfy { catalog.disciplines.entry($0) != nil }, "\(bloodline.name)")
            #expect(bloodline.parentClans.allSatisfy { catalog.clans.entry($0) != nil }, "\(bloodline.name)")
            #expect(bloodline.countsAs.map { catalog.bloodlines.entry($0) != nil } ?? true, "\(bloodline.name)")
            // Four Disciplines, unless the bloodline keeps some of its clan's
            #expect(bloodline.disciplines.count == 4 || bloodline.clanDisciplinesExcept != nil, "\(bloodline.name)")
        }
        let baddacelli = try #require(catalog.bloodlines.entry("baddacelli-bloodlines-the-devoted"))
        #expect(baddacelli.name == "Baddacelli" && baddacelli.countsAs == "baddacelli")
        #expect(baddacelli.bane.name == "The Chiropteran Curse" && baddacelli.favoredAttributes == [.composure, .stamina])
        #expect(baddacelli.source.citation() == "Bloodlines: The Devoted, p. 11")

        // Its versions of three clans, and the six houses of the Betrayed
        let clans = catalog.clans.all.filter { $0.source.book == devoted }
        #expect(clans.count == 3 + 6 && clans.allSatisfy { $0.disciplines.count == 3 })
        #expect(clans.allSatisfy { clan in clan.disciplines.allSatisfy { catalog.disciplines.entry($0) != nil } })
        // A typed "Dukhan" is still Dark Eras 2's, and the Qareen take either
        #expect(catalog.clans.entry(named: "Dukhan")?.id == "dukhan")
        #expect(catalog.clans.entry("dukhan-bloodlines-the-devoted")?.name == "Dukhan")
        let qareen = try #require(catalog.bloodlines.entry("qareen"))
        #expect(qareen.accepts(clan: "dukhan") && qareen.accepts(clan: "dukhan-bloodlines-the-devoted") && !qareen.accepts(clan: "mekhet"))
    }

    @Test func aFullWriteUpAndAShortOneShareTheBloodlinesOwnThings() throws {
        // The Resurrected gives the Baddacelli a one-line gift; The Devoted gives them a Discipline of five powers
        let mimetismo = try #require(catalog.disciplines.entry("mimetismo"))
        #expect(mimetismo.kind == .powers && mimetismo.powers.map(\.dots.lowerBound) == [1, 2, 3, 4, 5])
        let character = Character()
        character.clanSource = .catalog("nosferatu")
        #expect(character.reasonCantLearn(mimetismo) == "Only the Baddacelli bloodline can learn Mimetismo")
        for baddacelli in ["baddacelli", "baddacelli-bloodlines-the-devoted"] {
            character.bloodlineSource = .catalog(baddacelli)
            #expect(character.reasonCantLearn(mimetismo) == nil, "\(baddacelli)")
        }
        #expect(character.inClanDisciplines == ["mimetismo", "nightmare", "obfuscate", "vigor"])
        character.bloodlineSource = .catalog("baddacelli")
        #expect(character.inClanDisciplines == ["auspex", "nightmare", "obfuscate", "vigor"])
        // A Devotion and a Merit of theirs
        let radioQuiet = try #require(catalog.devotions.entry("radio-quiet"))
        #expect(radioQuiet.experienceCost == 1)
        #expect(character.prerequisiteChecks(for: radioQuiet).first { $0.description.hasPrefix("Bloodline") }?.isMet == true)
        // Listed with whose curse it is until Android stops linking typed names to unofficial entries: a custom
        // Condition called "Cursed" is in the shared fixtures, and iOS already leaves it alone
        #expect(catalog.conditions.entry("cursed")?.name == "Cursed (Sunnikuse)")
        #expect(catalog.conditions.entry(named: "Cursed") == nil)
        // Constance is open to anyone
        let constance = try #require(catalog.disciplines.entry("constance"))
        #expect(constance.kind == .scaling && constance.bloodline == nil && character.reasonCantLearn(constance) == nil)
    }

    @Test func bloodlinesOfAnyClanKeepWhatTheBookSaysOfTheirClans() throws {
        let character = Character()
        func inClan(_ bloodline: CatalogEntryID, _ clan: CatalogEntryID) -> Set<CatalogEntryID> {
            character.clanSource = .catalog(clan)
            character.bloodlineSource = .catalog(bloodline)
            return character.inClanDisciplines
        }
        // The Mortifiers of the Flesh add Scourge to their clan's three
        #expect(inClan("mortifiers-of-the-flesh", "daeva") == ["scourge", "celerity", "majesty", "vigor"])
        #expect(inClan("mortifiers-of-the-flesh", "ventrue") == ["scourge", "animalism", "dominate", "resilience"])
        // The Therion keep the Discipline only their clan has
        #expect(inClan("therion", "daeva") == ["animalism", "obfuscate", "vigor", "majesty"])
        #expect(inClan("therion", "akhud") == ["animalism", "obfuscate", "vigor", "praestantia"])
        // So do the Icarians. They also keep one their clan shares, which is the player's choice and isn't counted
        #expect(inClan("icarians", "mekhet") == ["constance", "resilience", "auspex"])
        #expect(inClan("icarians", "gangrel") == ["constance", "resilience", "protean"])
        // A Specter adds its Discipline to a Betrayed house's three
        let anfisa = try #require(catalog.bloodlines.entry("specter-anfisa"))
        #expect(anfisa.accepts(clan: "betrayed-grigorov") && !anfisa.accepts(clan: "daeva"))
        #expect(inClan("specter-anfisa", "betrayed-grigorov") == ["majesty", "celerity", "obfuscate", "protean"])
        #expect(anfisa.gift?.name == "Anfisa's Boon" && anfisa.bane.name == "Blood of the Unwilling")
    }

    @Test func theVigilantAndTheAgonAreOneCoilUnderTwoNames() throws {
        let vigilant = try #require(catalog.mysteries.entry("mystery-of-the-vigilant"))
        let agon = try #require(catalog.mysteries.entry("agon"))
        #expect(vigilant.bloodline == "libitinarius" && agon.bloodline == "agonistes")
        #expect(agon.tiers.map(\.name) == vigilant.tiers.map(\.name) && agon.tiers.map(\.dots) == [1, 2, 3, 4, 5])
        // The appendix's three Scales are Trials too; Cor Occultum is the Libitinarii's alone
        #expect(catalog.scales.all.filter { $0.mystery == "agon" }.map(\.name).sorted() == ["Exegesis", "Exsuscito", "Reminiscor"])
        #expect(catalog.scales.all.filter { $0.mystery == "mystery-of-the-vigilant" }.count == 3 + 1)

        // Either write-up of the Agonistes learns the Agon outside the Ordo Dracul
        for agonistes in ["agonistes", "agonistes-bloodlines-the-devoted"] {
            let character = Character()
            character.clanSource = .catalog("mekhet")
            #expect(!character.showsCoils)
            character.bloodlineSource = .catalog(agonistes)
            #expect(character.showsCoils, "\(agonistes)")
            character.chooseMystery(.catalog("agon"))
            let coil = try #require(character.coils.first)
            coil.rating = 2
            #expect(character.isMysteryCoil(coil) && character.warning(for: coil) == nil, "\(agonistes)")
            character.bloodlineSource = .catalog("libitinarius")
            #expect(character.warning(for: coil) == "Only the Agonistes bloodline can learn this")
        }
        // The Sotoha's Kamen is theirs in the same way
        #expect(catalog.mysteries.entry("kamen")?.bloodline == "sotoha")
        #expect(catalog.scales.entry("tatemae")?.mystery == "kamen")
        #expect(catalog.mysteries.entry("mystery-of-the-diviner")?.bloodline == nil)
    }

    // MARK: - Another game's Merits (Beast: The Primordial)

    @Test func aBloodlineOpensAnotherGamesMeritToItsMembers() throws {
        let beast = "beast-the-primordial"
        #expect(catalog.book(beast)?.name == "Beast: The Primordial" && catalog.book(beast)?.official == true)
        let merits = catalog.merits.all.filter { $0.source.book == beast }
        // Only what the other books don't already have: the Advanced and Epic Merits, a Beast's own, and three open to all
        #expect(merits.count == 20)
        let forBeasts = merits.filter { merit in merit.prerequisites.contains { $0.kind == .template && $0.id == "beast" } }
        #expect(forBeasts.count == 16 && forBeasts.allSatisfy { $0.category == MeritEntry.Category(rawValue: "beast") })
        // Direction Sense (Epic) hangs from the Advanced Merit, which is a Beast's
        #expect(Set(merits.map(\.id)).subtracting(forBeasts.map(\.id))
                == ["direction-sense-epic", "killer-instinct", "library-advanced", "relentless-assault"])

        let advanced = try #require(catalog.merits.entry("striking-looks-advanced"))
        #expect(advanced.source.citation() == "Beast: The Primordial, p. 121")
        #expect(catalog.merits.entry(named: "Striking Looks (Advanced)")?.id == "striking-looks-advanced")
        let character = Character()
        character.clanSource = .catalog("nosferatu")
        character.merits = [Merit(source: .catalog("striking-looks"), rating: 2)]
        // A vampire isn't a Beast. It is a warning like any unmet prerequisite, as the book leaves it to the Storyteller
        let unmet = character.unmetPrerequisites(for: advanced)
        #expect(unmet.map(\.description) == ["Only for Beasts"] && unmet.first?.isUnavailability == true)
        #expect(unmet.warningText == "Only for Beasts")

        // Bloodlines: The Resurrected gives it to the Galloi, and The Devoted to the Kallisti
        for (bloodline, name) in [("galloi", "Galloi"), ("kallisti", "Kallisti")] {
            character.bloodlineSource = .catalog(bloodline)
            #expect(character.unmetPrerequisites(for: advanced).isEmpty, "\(bloodline)")
            #expect(character.prerequisiteChecks(for: advanced).first == PrerequisiteCheck(description: "Bloodline: \(name)", isMet: true))
        }
        // That opens the one Merit, not everything of a Beast's, and its other prerequisites still stand
        character.bloodlineSource = .catalog("galloi")
        let fastReflexes = try #require(catalog.merits.entry("fast-reflexes-advanced"))
        #expect(character.unmetPrerequisites(for: fastReflexes).map(\.description) == ["Only for Beasts", "Fast Reflexes 3"])
        #expect(character.unmetPrerequisites(for: fastReflexes).warningText == "Only for Beasts. Requires Fast Reflexes 3")
        character.merits = []
        #expect(character.unmetPrerequisites(for: advanced).map(\.description) == ["Striking Looks 2"])
        // The Galloi's own Epic Merit hangs from the Beast's Advanced one
        character.merits = [Merit(source: .catalog("striking-looks"), rating: 2), Merit(source: .catalog("striking-looks-advanced"), rating: 2)]
        #expect(character.unmetPrerequisites(for: try #require(catalog.merits.entry("striking-looks-epic"))).isEmpty)

        // The Agonistes of The Devoted have Eidetic Memory (Advanced); the brief write-up in The Resurrected doesn't
        let memory = try #require(catalog.merits.entry("eidetic-memory-advanced"))
        #expect(memory.source.book == beast)
        character.clanSource = .catalog("mekhet")
        character.merits = [Merit(source: .catalog("eidetic-memory"), rating: 2)]
        character.bloodlineSource = .catalog("agonistes-bloodlines-the-devoted")
        #expect(character.unmetPrerequisites(for: memory).isEmpty)
        character.bloodlineSource = .catalog("agonistes")
        #expect(character.unmetPrerequisites(for: memory).map(\.description) == ["Only for Beasts"])

        // Where a book rewrites the Merit for Kindred, that is its own version: Giant (Advanced) by Blood Potency
        #expect(catalog.merits.entry("giant-advanced")?.source.book == beast)
        let kindredGiant = try #require(catalog.merits.entry("giant-advanced-bloodlines-the-devoted"))
        #expect(kindredGiant.name == "Giant (Advanced)" && kindredGiant.source.book == devoted)
        #expect(!kindredGiant.prerequisites.contains { $0.kind == .template })

        // Every grant names a Merit written for that kind of character
        for bloodline in catalog.bloodlines.all {
            for access in bloodline.templateAccess {
                for id in access.merits {
                    let merit = try #require(catalog.merits.entry(id), "\(bloodline.name)")
                    #expect(merit.prerequisites.contains { $0.kind == .template && $0.id == access.template }, "\(bloodline.name): \(id)")
                }
            }
        }
        #expect(catalog.bloodlines.all.filter { !$0.templateAccess.isEmpty }.map(\.id).sorted()
                == ["agonistes-bloodlines-the-devoted", "galloi", "kallisti"])
    }

    @Test func beastsOpenMeritsNeedNoGrant() throws {
        // Three of Beast's Merits ask for nothing a vampire can't have
        let character = Character()
        let killerInstinct = try #require(catalog.merits.entry("killer-instinct"))
        #expect(killerInstinct.ratings == [1, 2, 3] && killerInstinct.category == .fighting)
        #expect(character.unmetPrerequisites(for: killerInstinct).map(\.description) == ["Composure 3", "Medicine 1", "Wits 3"])
        let assault = try #require(catalog.merits.entry("relentless-assault"))
        #expect(assault.styleManeuvers.map(\.name) == ["Drop of a Hat", "Eye of the Tiger", "Dig Deep", "Grin and Bear It", "The Warpath"])
        let library = try #require(catalog.merits.entry("library-advanced"))
        #expect(library.ratings == [1, 2, 3, 4, 5] && !library.prerequisites.contains { $0.kind == .template })
        // Chronicles of Darkness's own Merits are still its own: Beast's reprints of them aren't entered
        #expect(catalog.merits.entry("iron-skin")?.source.book == "cofd-core")
        #expect(catalog.merits.entry("giant")?.source.book == "cofd-core")
    }
}
