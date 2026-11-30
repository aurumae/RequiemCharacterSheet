//
//  Catalog.swift
//  RequiemCharacterSheet
//

import Foundation
#if SWIFT_PACKAGE
import ChroniclesCore
#endif

/// Reference data for Disciplines, Merits, Banes, Clans, Bloodlines, Covenants, rituals, Devotions, Mysteries, Scales,
/// archetypes, Conditions and elder clan banes, merged from every catalog file. Tilts, weapons, armor and equipment
/// are held for the combat tools to come; the sheet doesn't use them yet.
struct Catalog {
    let books: [Book]
    let disciplines: CatalogIndex<DisciplineEntry>
    let merits: CatalogIndex<MeritEntry>
    let banes: CatalogIndex<BaneEntry>
    let clans: CatalogIndex<ClanEntry>
    let bloodlines: CatalogIndex<BloodlineEntry>
    let covenants: CatalogIndex<CovenantEntry>
    let rituals: CatalogIndex<RitualEntry>
    let devotions: CatalogIndex<DevotionEntry>
    let mysteries: CatalogIndex<MysteryEntry>
    let scales: CatalogIndex<ScaleEntry>
    let archetypes: CatalogIndex<ArchetypeEntry>
    let conditions: CatalogIndex<ConditionEntry>
    let elderBanes: CatalogIndex<ElderBaneEntry>
    let tilts: CatalogIndex<TiltEntry>
    let weapons: CatalogIndex<WeaponEntry>
    let weaponTags: CatalogIndex<WeaponTagEntry>
    let armor: CatalogIndex<ArmorEntry>
    let equipment: CatalogIndex<EquipmentEntry>

    /// Merges files in order; if two files use the same id for the same kind of entry, the first wins.
    init(files: [CatalogFile]) {
        books = files.map(\.book)
        let unofficial = Set(books.filter { !$0.official }.map(\.id))
        disciplines = CatalogIndex(files.flatMap(\.disciplines), unofficialBooks: unofficial)
        merits = CatalogIndex(files.flatMap(\.merits), unofficialBooks: unofficial)
        banes = CatalogIndex(files.flatMap(\.banes), unofficialBooks: unofficial)
        clans = CatalogIndex(files.flatMap(\.clans), unofficialBooks: unofficial)
        bloodlines = CatalogIndex(files.flatMap(\.bloodlines), unofficialBooks: unofficial)
        covenants = CatalogIndex(files.flatMap(\.covenants), unofficialBooks: unofficial)
        rituals = CatalogIndex(files.flatMap(\.rituals), unofficialBooks: unofficial)
        devotions = CatalogIndex(files.flatMap(\.devotions), unofficialBooks: unofficial)
        mysteries = CatalogIndex(files.flatMap(\.mysteries), unofficialBooks: unofficial)
        scales = CatalogIndex(files.flatMap(\.scales), unofficialBooks: unofficial)
        archetypes = CatalogIndex(files.flatMap(\.archetypes), unofficialBooks: unofficial)
        conditions = CatalogIndex(files.flatMap(\.conditions), unofficialBooks: unofficial)
        elderBanes = CatalogIndex(files.flatMap(\.elderBanes), unofficialBooks: unofficial)
        tilts = CatalogIndex(files.flatMap(\.tilts), unofficialBooks: unofficial)
        weapons = CatalogIndex(files.flatMap(\.weapons), unofficialBooks: unofficial)
        weaponTags = CatalogIndex(files.flatMap(\.weaponTags), unofficialBooks: unofficial)
        armor = CatalogIndex(files.flatMap(\.armor), unofficialBooks: unofficial)
        equipment = CatalogIndex(files.flatMap(\.equipment), unofficialBooks: unofficial)
    }

    func book(_ id: String) -> Book? {
        books.first { $0.id == id }
    }

    /// The catalogs bundled with the app.
    #if SWIFT_PACKAGE
    static let bundled = Catalog(files: bundledFiles(in: .module))
    #else
    static let bundled = Catalog(files: bundledFiles(in: .main))
    #endif

    /// Every catalog file in the app bundle. The core rulebook comes first so its entries take precedence, then the
    /// other books by file name, with unofficial ones after all the official books.
    private static func bundledFiles(in bundle: Bundle) -> [CatalogFile] {
        let urls = (bundle.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [])
            .map { $0 as URL }
            .sorted { lhs, rhs in
                let isCore = { (url: URL) in url.deletingPathExtension().lastPathComponent == "vtr2e-core" }
                return isCore(lhs) != isCore(rhs) ? isCore(lhs) : lhs.lastPathComponent < rhs.lastPathComponent
            }
        let files: [CatalogFile] = urls.compactMap { url in
            // Skip JSON resources that aren't catalogs
            guard let data = try? Data(contentsOf: url),
                  let probe = try? JSONDecoder().decode(FormatProbe.self, from: data),
                  probe.format == CatalogFile.format else {
                return nil
            }
            do {
                let file = try JSONDecoder().decode(CatalogFile.self, from: data)
                return file.version <= CatalogFile.supportedVersion ? file : nil
            } catch {
                // A bundled catalog that doesn't decode is a bug in the app's data
                assertionFailure("Couldn't load \(url.lastPathComponent): \(error)")
                return nil
            }
        }
        return files.filter(\.book.official) + files.filter { !$0.book.official }
    }

    private struct FormatProbe: Decodable {
        let format: String
    }
}

