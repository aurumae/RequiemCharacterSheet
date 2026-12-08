import Foundation
import Testing
@testable import ForsakenCharacterSheet
#if SWIFT_PACKAGE
@testable import ChroniclesCore
#endif

@MainActor
enum ForsakenCreationExchange {
    struct Step: Decodable { let action: String; let id, text: String?; let rating: Int?; let skills: Bool? }
    struct Scenario: Decodable { let game, start: String; let swiftSteps: Int; let steps: [Step] }
    static func store(_ directory: URL) -> CharacterFileStore<ForsakenCharacter> {
        CharacterFileStore(directory: directory, legacyDefaults: UserDefaults(suiteName: "forsaken-creation-\(UUID())")!)
    }
    static func semantic(_ c: ForsakenCharacter) -> NSDictionary {
        func budget(_ b: CreationBudget) -> [String: Int] { ["used": b.used, "allowed": b.allowed, "priority": b.priority?.rawValue ?? -1] }
        var result: [String: Any] = [
            "creation": c.isInCreation, "xpMode": c.xpMode, "available": c.experiencesAvailable, "strength": c.attribute(.strength)!.rating,
            "name": c.name,
            "attributes": Dictionary(uniqueKeysWithValues: c.attributes.map { ($0.kind.rawValue, $0.rating) }),
            "skills": Dictionary(uniqueKeysWithValues: c.skills.map { ($0.skillID.rawValue, $0.rating) }),
            "specialties": Dictionary(uniqueKeysWithValues: c.skills.map { ($0.skillID.rawValue, $0.specialties) }),
            "renown": Dictionary(uniqueKeysWithValues: Renown.allCases.filter { c.renown($0) > 0 }.map { ($0.rawValue, c.renown($0)) }),
            "credits": Dictionary(uniqueKeysWithValues: c.renownFacetCredits.filter { $0.value > 0 }.map { ($0.key.rawValue, $0.value) }),
            "grants": c.creation?.grantedRenown.map(\.rawValue) ?? [], "freeSkill": c.creation?.freeSkill?.rawValue ?? "",
            "attributePriorities": Dictionary(uniqueKeysWithValues: (c.creation?.attributePriorities ?? [:]).map { ($0.key.rawValue, $0.value) }),
            "skillPriorities": Dictionary(uniqueKeysWithValues: (c.creation?.skillPriorities ?? [:]).map { ($0.key.rawValue, $0.value) }),
            "merits": c.merits.map { ["name": $0.name, "rating": $0.rating] as [String: Any] },
            "facets": c.facets.map(c.facetName), "rites": c.rites.map(c.riteRating), "primalUrge": c.primalUrge, "harmony": c.harmony,
            "history": c.changeLog.map { ["kind": $0.trait.kind.rawValue, "from": $0.from, "to": $0.to, "cost": $0.experiences,
                                         "creation": $0.duringCreation == true, "xpMode": $0.xpMode] as [String: Any] },
        ]
        if c.isInCreation {
            let r = c.creationReport
            result["report"] = ["withinLimits": r.isWithinLimits, "overspend": r.overspend,
                "attributes": Dictionary(uniqueKeysWithValues: r.attributes.map { ($0.key.rawValue, budget($0.value)) }),
                "skills": Dictionary(uniqueKeysWithValues: r.skills.map { ($0.key.rawValue, budget($0.value)) }),
                "specialties": budget(r.specialties), "renown": budget(r.renown), "shadow": budget(r.shadowFacets),
                "wolf": budget(r.wolfFacets), "rites": budget(r.rites), "merits": budget(r.merits),
                "steps": c.creationSteps.map { step in
                    switch step.status { case .done: "done"; case .inProgress: "inProgress"; case .problem: "problem" }
                }] as [String: Any]
        }
        return NSDictionary(dictionary: result)
    }
    static func apply(_ step: Step, to c: ForsakenCharacter, index: Int) throws {
        let before = c.traitSnapshot
        switch step.action {
        case "identity":
            if step.id == "tribe" { c.tribeSource = .catalog(step.text!); c.pureHuntersAspect = "" }
            else { c.auspiceSource = .catalog(step.text!); c.moonGiftSource = nil }
            c.applyCreationGrants()
        case "name": c.name = step.text!
        case "priority": c.setPriority(CreationPriority(rawValue: step.rating!)!, for: TraitCategory(rawValue: step.id!)!, skills: step.skills == true)
        case "freeSkill": c.chooseFreeSkill(SkillID(rawValue: step.id!))
        case "attribute": try #require(c.attribute(AttributeKind(rawValue: step.id!)!)).rating = step.rating!
        case "skill": try #require(c.skill(SkillID(rawValue: step.id!))).rating = step.rating!
        case "specialty": try #require(c.skill(SkillID(rawValue: step.id!))).specialties.append(step.text!)
        case "renown": c.setRenown(Renown(rawValue: step.id!)!, to: step.rating!)
        case "learn": let found = try #require(Catalog.bundled.facet(step.id!)); c.learn(found.facet, of: found.gift)
        case "rite": c.rites.append(OwnedRite(source: .custom(step.text!), customRating: step.rating!))
        case "merit": c.merits.append(Merit(source: .custom(step.text!), rating: step.rating!))
        case "primalUrge": c.primalUrge = step.rating!
        case "finish": #expect(c.creationReport.isWithinLimits); c.finishCreation(bonusExperiences: step.rating!)
        case "leave": c.leaveCreation()
        default: Issue.record("Unknown creation action \(step.action)")
        }
        c.recordChanges(since: before, at: Date(timeIntervalSinceReferenceDate: 800_200_000 + Double(index)))
    }
    static func consume(_ name: String, actual: ForsakenCharacter, exchange: URL) throws {
        let scenario = try JSONDecoder().decode(Scenario.self, from: ForsakenFixtures.resource(name))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("forsaken-creation-consumer-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let repository = store(directory)
        let id = try repository.importCharacter(repository.prepareImport(of: Data(contentsOf: exchange.appendingPathComponent("swift-" + name))))
        var expected = try store(directory).load(id)
        let androidTrace = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: exchange.appendingPathComponent("kotlin-trace-" + name))) as? [NSDictionary])
        #expect(androidTrace.count == scenario.steps.count)
        for index in scenario.swiftSteps..<scenario.steps.count {
            try apply(scenario.steps[index], to: expected, index: index)
            try repository.save(expected, at: Date(timeIntervalSinceReferenceDate: 800_200_000 + Double(index)))
            expected = try store(directory).load(id)
            #expect(semantic(expected) == androidTrace[index], "\(name) step \(index)")
        }
        #expect(semantic(expected) == semantic(actual), "\(name) final save")
    }
}

@MainActor
struct ForsakenCreationExchangeTests {
    @Test func creationMatchesAndroid() throws {
        for name in ForsakenFixtures.contract.scenarios.keys.sorted() where name.hasPrefix("creation-") {
            let scenario = try JSONDecoder().decode(ForsakenCreationExchange.Scenario.self, from: ForsakenFixtures.resource(name))
            #expect(scenario.game == "forsaken")
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent("forsaken-creation-producer-\(UUID())")
            defer { try? FileManager.default.removeItem(at: directory) }
            let repository = ForsakenCreationExchange.store(directory)
            var c: ForsakenCharacter
            if scenario.start == "guided" { c = .guided(); try repository.save(c) }
            else { let id = try repository.importCharacter(repository.prepareImport(of: ForsakenFixtures.resource(scenario.start))); c = try repository.load(id) }
            var trace: [NSDictionary] = []
            for (index, step) in scenario.steps.enumerated() {
                try ForsakenCreationExchange.apply(step, to: c, index: index)
                try repository.save(c, at: Date(timeIntervalSinceReferenceDate: 800_200_000 + Double(index)))
                c = try ForsakenCreationExchange.store(directory).load(c.id)
                trace.append(ForsakenCreationExchange.semantic(c))
                if index + 1 == scenario.swiftSteps, try ForsakenFixtures.selected(name), let exchange = ForsakenFixtures.exchange {
                    try repository.exportData(for: c.id).write(to: exchange.appendingPathComponent("swift-" + name))
                    try ForsakenFixtures.write(trace, "swift-trace-" + name)
                }
            }
            let raw = try #require(JSONSerialization.jsonObject(with: ForsakenFixtures.resource(name)) as? [String: Any])
            let expected = try #require(raw["expected"] as? [String: Any]), actual = ForsakenCreationExchange.semantic(c)
            for (key, value) in expected {
                #expect(NSDictionary(dictionary: [key: value]) == NSDictionary(dictionary: [key: actual[key]!]), "\(name)/\(key)")
            }
        }
    }
}
