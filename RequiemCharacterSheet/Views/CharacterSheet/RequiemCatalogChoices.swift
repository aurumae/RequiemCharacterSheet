//
//  RequiemCatalogChoices.swift
//  RequiemCharacterSheet
//
//  The clan, bloodline, covenant and archetype choices on a Requiem sheet; see `CatalogChoiceRow`.
//

import SwiftUI

extension Character {
    var clanDetail: CatalogChoiceDetail? {
        clanEntry.map { clan in
            CatalogChoiceDetail(title: clan.name, summary: clan.summary, citation: clan.source.citation(), facts: [
                DetailFact(label: "Favoured Attributes", value: favoredAttributesDetail(clan.favoredAttributes)),
                DetailFact(label: "Disciplines", value: disciplineNames(clan.disciplines)),
                DetailFact(label: "Bane", value: "\(clan.bane.name). \(clan.bane.summary)"),
            ])
        }
    }

    var bloodlineDetail: CatalogChoiceDetail? {
        guard let bloodline = bloodlineEntry else { return nil }
        var facts = [DetailFact(label: "Parent clan", value: bloodline.parentClansText)]
        if let required = bloodline.requiredCovenant {
            let covenantName = Catalog.bundled.covenants.entry(required)?.name ?? required
            facts.append(DetailFact(label: "Covenant", value: covenantName))
        }
        facts.append(DetailFact(label: "Disciplines", value: disciplineNames(bloodline.inClanDisciplines(clan: clanEntry))))
        facts.append(DetailFact(label: "Bane", value: "\(bloodline.bane.name). \(bloodline.bane.summary)"))
        if let gift = bloodline.gift {
            facts.append(DetailFact(label: "Gift", value: "\(gift.name). \(gift.summary)"))
        }
        if !bloodline.favoredAttributes.isEmpty {
            facts.append(DetailFact(label: "Favoured Attributes", value: favoredAttributesDetail(bloodline.favoredAttributes)))
        }
        return CatalogChoiceDetail(title: bloodline.name, summary: bloodline.summary,
                                   citation: bloodline.source.citation(), facts: facts)
    }

    /// One list's favoured Attributes; with a bloodline that has its own, both lists, each marked with its source.
    /// During guided creation the bloodline's replace the clan's, so only the bloodline's are shown.
    private func favoredAttributesDetail(_ own: [AttributeKind]) -> String {
        if isInCreation { return creationFavoredAttributes.map(\.name).joined(separator: " or ") }
        if bloodlineEntry?.favoredAttributes.isEmpty == false { return favoredAttributesText }
        return own.map(\.name).joined(separator: " or ")
    }

    var covenantDetail: CatalogChoiceDetail? {
        covenantEntry.map { CatalogChoiceDetail(title: $0.name, summary: $0.summary, citation: $0.source.citation()) }
    }

    /// The book's Mask or Dirge archetype with this name, if it is one, with its sample Willpower actions.
    func archetypeDetail(named name: String) -> CatalogChoiceDetail? {
        guard let archetype = Catalog.bundled.archetypes.entry(named: name) else { return nil }
        return CatalogChoiceDetail(
            title: archetype.name,
            summary: archetype.summary,
            citation: archetype.source.citation(),
            facts: archetype.willpowerFacts.map { DetailFact(label: $0.label, value: $0.value) }
        )
    }

    /// Mask and Dirge archetypes for the picker; the same list serves both.
    func archetypePickerSections(chosen: String) -> [CatalogPickerSection] {
        let archetypes = Catalog.bundled.archetypes.all.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return CatalogPickerSection.byBook([CatalogPickerGroup("", archetypes)]) { archetype in
            CatalogPickerItem(
                id: archetype.id,
                name: archetype.name,
                summary: archetype.summary,
                details: archetype.willpowerFacts.map { "\($0.label): \($0.value)" },
                citation: archetype.source.citation(),
                isOwned: archetype.name == chosen
            )
        }
    }

    private func disciplineNames(_ ids: [CatalogEntryID]) -> String {
        ids.compactMap { Catalog.bundled.disciplines.entry($0)?.name }.joined(separator: ", ")
    }

    /// Clans for the picker, each with its favoured Attributes and in-clan Disciplines.
    func clanPickerSections() -> [CatalogPickerSection] {
        let clans = Catalog.bundled.clans.all.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return CatalogPickerSection.byBook([CatalogPickerGroup("", clans)]) { clan in
            let attributes = clan.favoredAttributes.map(\.name).joined(separator: " or ")
            let disciplines = clan.disciplines.compactMap { Catalog.bundled.disciplines.entry($0)?.name }.joined(separator: ", ")
            return CatalogPickerItem(
                id: clan.id,
                name: clan.name,
                summary: clan.summary,
                details: ["Favoured: \(attributes)", "Disciplines: \(disciplines)"],
                citation: clan.source.citation(),
                isOwned: clanSource == .catalog(clan.id)
            )
        }
    }

    func covenantPickerSections() -> [CatalogPickerSection] {
        let covenants = Catalog.bundled.covenants.all.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return CatalogPickerSection.byBook([CatalogPickerGroup("", covenants)]) { covenant in
            CatalogPickerItem(
                id: covenant.id,
                name: covenant.name,
                summary: covenant.summary,
                citation: covenant.source.citation(),
                isOwned: covenantSource == .catalog(covenant.id)
            )
        }
    }

    /// By book; within each, bloodlines of the character's clan first. Others are listed with their parent clan as a
    /// reminder.
    func bloodlinePickerSections() -> [CatalogPickerSection] {
        let all = Catalog.bundled.bloodlines.all.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        func item(_ bloodline: BloodlineEntry) -> CatalogPickerItem {
            let parents = bloodline.parentClansText
            let disciplines = bloodline.disciplines.compactMap { Catalog.bundled.disciplines.entry($0)?.name }.joined(separator: ", ")
            let fits = clanEntry.map { bloodline.accepts(clan: $0.id) } ?? true
            // Some bloodlines take members from one covenant only, e.g. the Penumbrae from the Circle of the Crone
            let covenantWarning = bloodline.requiredCovenant.flatMap { required -> String? in
                guard covenantSource != .catalog(required), statusStandIn(for: required) == nil else { return nil }
                return "Members must belong to the \(Catalog.bundled.covenants.entry(required)?.name ?? required)"
            }
            var details = ["Parent clan: \(parents)"]
            if let required = bloodline.requiredCovenant {
                let covenantName = Catalog.bundled.covenants.entry(required)?.name ?? required
                details.append("Covenant: \(covenantName)")
            }
            details.append("Disciplines: \(disciplines)")
            details.append("Bane: \(bloodline.bane.name)")
            if let gift = bloodline.gift {
                details.append("Gift: \(gift.name)")
            }
            if !bloodline.favoredAttributes.isEmpty {
                let attributes = bloodline.favoredAttributes.map(\.name).joined(separator: " or ")
                details.append("Favoured: \(attributes)")
            }
            return CatalogPickerItem(
                id: bloodline.id,
                name: bloodline.name,
                summary: bloodline.summary,
                details: details,
                warning: fits ? covenantWarning : "A bloodline of the \(parents)",
                citation: bloodline.source.citation(),
                isOwned: bloodlineSource == .catalog(bloodline.id)
            )
        }
        guard let clan = clanEntry else {
            return CatalogPickerSection.byBook([CatalogPickerGroup("", all)], item: item)
        }
        let own = all.filter { $0.accepts(clan: clan.id) }
        let others = all.filter { !$0.accepts(clan: clan.id) }
        return CatalogPickerSection.byBook([
            CatalogPickerGroup("\(clan.name) Bloodlines", own),
            CatalogPickerGroup(own.isEmpty ? "" : "Other Bloodlines", others),
        ], item: item)
    }
}

extension CatalogPickerSection {
    /// One section per book of Requiem's catalog; see `byBook(_:books:item:)`.
    static func byBook<Entry: CatalogEntry>(
        _ groups: [CatalogPickerGroup<Entry>],
        item: (Entry) -> CatalogPickerItem
    ) -> [CatalogPickerSection] {
        byBook(groups, books: Catalog.bundled.books, item: item)
    }
}
