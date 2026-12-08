//
//  MeritPickerView.swift
//  Chronicles
//

import SwiftUI

/// Chooses a Merit to add, grouped by book and then category, asking for a qualifier when the Merit needs one.
/// Unmet prerequisites are shown as warnings; they don't stop the Merit being taken.
struct MeritPickerView<C: SheetCharacter>: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.showsUnofficialContent) private var showsUnofficialContent
    let character: C
    /// For a Merit granted from elsewhere, e.g. a pack totem: prerequisites and starting dots don't apply, and
    /// Merits the character has can be chosen again, to add to their dots.
    var grantsAdvantage = false
    /// Merits left out of the list, e.g. those a totem can't grant.
    var excluding: Set<CatalogEntryID> = []
    /// Called with the chosen catalog entry and qualifier, or `nil` for a custom Merit.
    let onChoose: (MeritEntry?, String?) -> Void

    @State private var searchText = ""
    @State private var pendingEntry: MeritEntry?
    @State private var qualifierDraft = ""

    /// Alphabetical; when searching, Merits whose name matches come first, then those whose summary does, then
    /// those from a book whose name matches, e.g. "Covenants" for Secrets of the Covenants.
    private var matchingEntries: [MeritEntry] {
        let entries = Catalog.bundled.merits.all.filter { !excluding.contains($0.id) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        guard !searchText.isEmpty else { return entries }
        let nameMatches = entries.filter { $0.name.matchesSearch(searchText) }
        let summaryMatches = entries.filter {
            !$0.name.matchesSearch(searchText) && $0.summary.matchesSearch(searchText)
        }
        let bookMatches = entries.filter {
            !$0.name.matchesSearch(searchText) && !$0.summary.matchesSearch(searchText)
                && $0.source.citation().matchesSearch(searchText)
        }
        return nameMatches + summaryMatches + bookMatches
    }


    var body: some View {
        NavigationStack {
            List {
                let entries = matchingEntries
                // By book; within each, grouped by category, or while searching one list in relevance order
                let groups = searchText.isEmpty
                    ? categories(of: entries).map { category in
                        CatalogPickerGroup(character.meritCategoryTitle(category), entries.filter { $0.category == category })
                    }
                    : [CatalogPickerGroup("", entries)]
                ForEach(CatalogBookSection.sections(groups, books: Catalog.bundled.books.visible(includingUnofficial: showsUnofficialContent))) { section in
                    Section(header: section.header) {
                        ForEach(section.entries) { row(for: $0) }
                    }
                }

                // A granted Merit comes from the catalog, so it can be matched with one the character buys
                if !grantsAdvantage {
                    Section {
                        let customFits = character.creationAllowsMerit(nil, rating: 1)
                        Button {
                            onChoose(nil, nil)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Custom Merit")
                                    .themedText(.traitName)
                                Text("For homebrew, or one that isn't listed.")
                                    .themedText(.detail)
                                    .foregroundStyle(theme.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(!customFits)
                        .opacity(customFits ? 1 : 0.5)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search Merits")
            .navigationTitle("Add Merit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            // Qualifiers with a set of choices, e.g. Defensive Combat (Brawl or Weaponry), or the character's
            // Specialties for Area of Expertise
            .confirmationDialog(
                pendingEntry.map { "\($0.name): choose \($0.qualifier?.prompt.lowercased() ?? "one")" } ?? "",
                isPresented: Binding(
                    get: { pendingEntry.map { character.qualifierOptions(for: $0) != nil } ?? false },
                    set: { if !$0 { pendingEntry = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingEntry
            ) { entry in
                if entry.qualifier?.usesSpecialty == true {
                    ForEach(character.specialtyChoices, id: \.self) { choice in
                        Button("\(choice.specialty) (\(choice.skill))") { choose(entry, qualifier: choice.specialty) }
                    }
                } else {
                    ForEach(character.qualifierOptions(for: entry) ?? [], id: \.self) { option in
                        Button(option) { choose(entry, qualifier: option) }
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            // Free-text qualifiers, e.g. the language for Language
            .alert(
                pendingEntry.map { "\($0.name)" } ?? "",
                isPresented: Binding(
                    get: { pendingEntry.map { character.qualifierOptions(for: $0) == nil } ?? false },
                    set: { if !$0 { pendingEntry = nil } }
                ),
                presenting: pendingEntry
            ) { entry in
                TextField(entry.qualifier?.prompt ?? "Qualifier", text: $qualifierDraft)
                // Read when tapped: the alert doesn't redraw its button on every keystroke
                Button("Add") {
                    choose(entry, qualifier: qualifierDraft.trimmingCharacters(in: .whitespacesAndNewlines))
                }
                // The Merit needs to say what it's for, e.g. which Language
                .disabled(qualifierDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Cancel", role: .cancel) {}
            } message: { entry in
                Text("Enter the \(entry.qualifier?.prompt.lowercased() ?? "qualifier") this Merit is for.")
            }
        }
        .tint(theme.accent)
    }

    /// The game's categories in its order, then any others the books use, e.g. "beast" for the Merits of Beast: The
    /// Primordial, in the order they are met.
    private func categories(of entries: [MeritEntry]) -> [MeritEntry.Category] {
        var categories = character.meritCategoryOrder
        for entry in entries where !categories.contains(entry.category) {
            categories.append(entry.category)
        }
        return categories
    }

    @ViewBuilder
    private func row(for entry: MeritEntry) -> some View {
        let isOwned = !grantsAdvantage && !entry.repeatable && character.merits.contains { $0.source == .catalog(entry.id) }
        let unmet = grantsAdvantage ? [] : character.unmetPrerequisites(for: entry)
        // During guided creation, only Merits that fit the ten starting dots, and none Kindred can't take
        let fits = grantsAdvantage ? character.meritUnavailableReason(entry) == nil
            : character.creationAllowsMerit(entry, rating: entry.ratings.min() ?? 1)
        // e.g. Area of Expertise, which is for one of the character's Specialties
        let needsSpecialty = entry.qualifier?.usesSpecialty == true && character.specialtyChoices.isEmpty
        Button {
            if entry.qualifier != nil {
                qualifierDraft = ""
                // Close the search keyboard first, so a long list of choices, like Covenant Status's, fits on screen
                if character.qualifierOptions(for: entry) != nil {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
                pendingEntry = entry
            } else {
                choose(entry, qualifier: nil)
            }
        } label: {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(entry.name)
                            .themedText(.traitName)
                        Text(entry.ratingsText)
                            .font(.caption2)
                            .foregroundStyle(theme.accent)
                            .accessibilityLabel(ratingsAccessibilityLabel(entry))
                    }
                    Text(entry.summary)
                        .themedText(.detail)
                        .foregroundStyle(.primary)
                    if needsSpecialty {
                        Label("Needs a Skill Specialty first", systemImage: "nosign")
                            .themedText(.detail)
                            .foregroundStyle(theme.muted)
                    } else if !fits {
                        Label(character.meritUnavailableReason(entry)
                              ?? (unmet.isEmpty ? "Doesn't fit the starting Merit dots" : unmet.warningText),
                              systemImage: "nosign")
                            .themedText(.detail)
                            .foregroundStyle(theme.muted)
                    } else if !unmet.isEmpty {
                        Label(unmet.warningText, systemImage: "exclamationmark.triangle")
                            .themedText(.detail)
                            .foregroundStyle(theme.accent)
                    }
                    Text(entry.source.citation())
                        .themedText(.detail)
                        .foregroundStyle(theme.muted)
                }
                Spacer()
                if isOwned {
                    Image(systemName: "checkmark")
                        .foregroundStyle(theme.accent)
                        .accessibilityLabel("Already on the sheet")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isOwned || !fits || needsSpecialty)
        .opacity(fits && !needsSpecialty ? 1 : 0.5)
    }

    private func ratingsAccessibilityLabel(_ entry: MeritEntry) -> String {
        let ratings = entry.ratings.sorted()
        if ratings == [1] { return "1 dot" }
        return "\(ratings.map(String.init).joined(separator: ", ")) dots"
    }

    private func choose(_ entry: MeritEntry, qualifier: String?) {
        pendingEntry = nil
        onChoose(entry, qualifier)
        dismiss()
    }
}
