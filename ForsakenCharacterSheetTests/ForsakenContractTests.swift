import Foundation
import Testing
@testable import ForsakenCharacterSheet
#if SWIFT_PACKAGE
@testable import ChroniclesCore
#endif

private final class ForsakenFixtureBundle: NSObject {}

@MainActor
enum ForsakenFixtures {
    struct Contract: Decodable {
        struct Platform: Decodable { let readSchema: Int; let writers: [String: Int] }
        struct Scenario: Decodable { let schema: Int?; let requires, roles: [String] }
        let platforms: [String: Platform]
        let scenarios: [String: Scenario]
    }
    struct Plan: Decodable { let game: String; let scenarios, catalogKinds: [String] }
    static func resource(_ path: String) throws -> Data {
        #if SWIFT_PACKAGE
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("shared/fixtures/forsaken")
        #else
        let root = try #require(Bundle(for: ForsakenFixtureBundle.self).resourceURL).appendingPathComponent("forsaken")
        #endif
        return try Data(contentsOf: root.appendingPathComponent(path))
    }
    static let contract = try! JSONDecoder().decode(Contract.self, from: resource("contracts.json"))
    static let plan: Plan? = ProcessInfo.processInfo.environment["FORSAKEN_EXCHANGE_PLAN"].map {
        try! JSONDecoder().decode(Plan.self, from: Data(contentsOf: URL(fileURLWithPath: $0)))
    }
    static var exchange: URL? { ProcessInfo.processInfo.environment["FORSAKEN_EXCHANGE_DIR"].map { URL(fileURLWithPath: $0) } }
    static func selected(_ name: String) throws -> Bool {
        if let plan { #expect(plan.game == "forsaken"); return plan.scenarios.contains(name) }
        return try #require(contract.scenarios[name]).roles.contains("transfer") || name == "ordinary-play-v1.json" || name.hasPrefix("creation-")
    }
    static func object(_ data: Data) throws -> NSDictionary {
        try #require(JSONSerialization.jsonObject(with: data) as? NSDictionary)
    }
    static func write(_ value: Any, _ name: String) throws {
        if let exchange { try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]).write(to: exchange.appendingPathComponent(name)) }
    }
}

@MainActor
struct ForsakenContractTests {
    private func store(_ directory: URL) -> CharacterFileStore<ForsakenCharacter> {
        CharacterFileStore(directory: directory, legacyDefaults: UserDefaults(suiteName: "forsaken-contract-\(UUID())")!)
    }
    private func temporary() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("forsaken-contract-\(UUID())") }

    @Test func declarationsMatchActualReaderAndConditionalWriters() throws {
        let platform = ForsakenFixtures.contract.platforms["ios"]!
        #expect(platform.readSchema == ForsakenCharacter.currentSchemaVersion)
        let cases = ["plain": ForsakenCharacter(),
                     "play": try JSONDecoder().decode(ForsakenCharacter.self, from: ForsakenFixtures.resource("characters/forsaken-v1-play.json")),
                     "creation": try JSONDecoder().decode(ForsakenCharacter.self, from: ForsakenFixtures.resource("characters/forsaken-v1-creation.json"))]
        #expect(Set(cases.keys) == Set(platform.writers.keys))
        for (name, c) in cases {
            let raw = try ForsakenFixtures.object(JSONEncoder().encode(c))
            #expect(raw["schemaVersion"] as? Int == platform.writers[name])
            #expect(raw["game"] as? String == "forsaken")
        }
    }

    @Test func everyNewerScenarioIsRejectedWithoutChangingStorage() throws {
        let directory = temporary(); defer { try? FileManager.default.removeItem(at: directory) }
        let repository = store(directory)
        let bytes = try ForsakenFixtures.resource("characters/forsaken-v1-play.json")
        let id = try repository.importCharacter(repository.prepareImport(of: bytes))
        var rejected = try ForsakenFixtures.contract.scenarios.filter {
            $0.key.hasPrefix("characters/") && ($0.value.schema ?? 1) > ForsakenCharacter.currentSchemaVersion
        }.keys.map { try ForsakenFixtures.resource($0) }
        rejected.append(Data("{\"game\":\"forsaken\",\"schemaVersion\":\(ForsakenCharacter.currentSchemaVersion + 1),\"name\":\"Future\"}".utf8))
        rejected += [Data("{\"name\":\"Vampire\"}".utf8), Data("{\"game\":\"requiem\",\"schemaVersion\":999}".utf8), Data("{\"game\":\"unknown\"}".utf8)]
        for data in rejected {
            #expect(throws: (any Error).self) { try repository.prepareImport(of: data) }
            #expect(try repository.exportData(for: id) == bytes)
            let futureID = UUID()
            let actual = directory.appendingPathComponent(futureID.uuidString + ".json")
            try data.write(to: actual)
            #expect(throws: (any Error).self) { try repository.load(futureID) }
            #expect(try Data(contentsOf: actual) == data)
            try FileManager.default.removeItem(at: actual)
        }
    }

    @Test func exchangesSavedCharactersThroughTheProductionStore() throws {
        let directory = temporary(); defer { try? FileManager.default.removeItem(at: directory) }
        let repository = store(directory)
        for (path, scenario) in ForsakenFixtures.contract.scenarios where scenario.roles.contains("transfer") && (scenario.schema ?? 1) <= ForsakenCharacter.currentSchemaVersion {
            let bytes = try ForsakenFixtures.resource(path)
            let id = try repository.importCharacter(repository.prepareImport(of: bytes))
            let loaded = try store(directory).load(id)
            #expect(try !repository.save(loaded))
            #expect(try repository.exportData(for: id) == bytes)
            #expect(try repository.prepareImport(of: bytes).isAlreadyHere)
            if try ForsakenFixtures.selected(path), let exchange = ForsakenFixtures.exchange {
                try repository.exportData(for: id).write(to: exchange.appendingPathComponent("swift-" + URL(fileURLWithPath: path).lastPathComponent))
            }
        }
        let original = try ForsakenFixtures.resource("characters/forsaken-v1-play.json")
        var incoming = try #require(JSONSerialization.jsonObject(with: original) as? [String: Any]); incoming["name"] = "Incoming"
        let bytes = try JSONSerialization.data(withJSONObject: incoming)
        let pending = try repository.prepareImport(of: bytes)
        let id = pending.character.id
        #expect(try repository.exportData(for: id) == original) // Cancelling preparation leaves the stored bytes alone.
        let copied = try repository.importCharacter(pending, keepingBoth: true)
        #expect(copied != id)
        var copiedFields = try #require(JSONSerialization.jsonObject(with: repository.exportData(for: copied)) as? [String: Any])
        for key in ["id", "name"] { incoming.removeValue(forKey: key); copiedFields.removeValue(forKey: key) }
        #expect(NSDictionary(dictionary: incoming) == NSDictionary(dictionary: copiedFields))
        #expect(try repository.exportData(for: id) == original)
        _ = try repository.importCharacter(repository.prepareImport(of: bytes))
        #expect(try store(directory).exportData(for: id) == bytes)
    }

    @Test func typedNamesNeverLinkUnofficialEntries() throws {
        let catalog = Catalog.bundled
        let books = Set(catalog.books.filter { !$0.official }.map(\.id))
        let gift = try #require(catalog.gifts.all.first { books.contains($0.source.book) })
        #expect(catalog.gifts.source(named: gift.name) == .custom(gift.name))
        #expect(catalog.gifts.entry(gift.id)?.id == gift.id)
    }

    @Test func catalogInventoryMatchesAndroid() throws {
        let c = Catalog.bundled
        let inventory = ["books": c.books.map(\.id), "auspices": c.auspices.all.map(\.id), "tribes": c.tribes.all.map(\.id),
                         "lodges": c.lodges.all.map(\.id), "archetypes": c.archetypes.all.map(\.id), "gifts": c.gifts.all.map(\.id),
                         "rites": c.rites.all.map(\.id), "merits": c.merits.all.map(\.id), "conditions": c.conditions.all.map(\.id),
                         "fetishes": c.fetishes.all.map(\.id), "kuruthTriggers": c.kuruthTriggers.all.map(\.id), "tilts": c.tilts.all.map(\.id),
                         "weapons": c.weapons.all.map(\.id), "weaponTags": c.weaponTags.all.map(\.id), "armor": c.armor.all.map(\.id), "equipment": c.equipment.all.map(\.id)]
        if let exchange = ForsakenFixtures.exchange {
            let expected = try JSONDecoder().decode([String: [String]].self, from: Data(contentsOf: exchange.appendingPathComponent("inventory.json")))
            for (kind, ids) in expected { #expect(inventory[kind] == ids, "\(kind)") }
            try ForsakenFixtures.write(inventory, "swift-catalog.json")
        }
        #expect(inventory.values.allSatisfy { !$0.isEmpty })
    }

    struct Step: Decodable { let action: String; let id, text: String?; let rating, index: Int?; let enabled: Bool?; let costs: [Int]; let available: Int }
    @Test func ordinaryPlayMatchesAndroid() throws {
        let steps = try JSONDecoder().decode([Step].self, from: ForsakenFixtures.resource("ordinary-play-v1.json"))
        let directory = temporary(); defer { try? FileManager.default.removeItem(at: directory) }
        let repository = store(directory)
        var c = ForsakenCharacter(), trace: [[String: Any]] = []
        for (index, step) in steps.enumerated() {
            let before = c.traitSnapshot
            let date = Date(timeIntervalSinceReferenceDate: 800_100_000.25 + Double(index))
            switch step.action {
            case "setup": c.name = "Exchange wolf"; c.auspiceSource = .catalog("rahu"); c.tribeSource = .catalog("blood-talons"); c.experiences = 60; c.xpMode = true
            case "attribute": try #require(c.attribute(AttributeKind(rawValue: step.id!)!)).rating = step.rating!
            case "skill": try #require(c.skill(SkillID(rawValue: step.id!))).rating = step.rating!
            case "renown": c.setRenown(Renown(rawValue: step.id!)!, to: step.rating!)
            case "learn": let found = try #require(Catalog.bundled.facet(step.id!)); c.learn(found.facet, of: found.gift)
            case "forget": c.forget(try #require(c.facets.first { $0.source == .catalog(step.id!) }))
            case "active": try #require(c.facets.first { $0.source == .catalog(step.id!) }).isActive = step.enabled!
            case "form": c.form = Form(rawValue: step.id!)!
            case "wound": c.setHealthBox(at: step.index!, to: .bashing)
            case "specialty": try #require(c.skill(SkillID(rawValue: step.id!))).specialties = [step.text!]
            case "removeSpecialty": try #require(c.skill(SkillID(rawValue: step.id!))).specialties = []
            case "rite": c.rites.append(OwnedRite(source: .catalog(step.id!)))
            case "lodge": c.lodgeSource = .catalog(step.id!)
            case "removeRite": c.rites.removeAll { $0.source == .catalog(step.id!) }
            case "condition": c.addCondition(CharacterCondition(source: .catalog(step.id!)), at: date)
            case "resolve": c.resolveCondition(try #require(c.conditions.first { $0.source == .catalog(step.id!) }), at: date)
            default: Issue.record("Unknown Forsaken action: \(step.action)")
            }
            if !["condition", "resolve"].contains(step.action) { c.recordChanges(since: before, at: date) }
            try repository.save(c, at: date)
            c = try store(directory).load(c.id)
            #expect(c.changeLog.map(\.experiences) == step.costs, "\(index): \(step.action)")
            #expect(c.experiencesAvailable == step.available, "\(index): \(step.action)")
            trace.append(["action": step.action, "costs": c.changeLog.map(\.experiences), "available": c.experiencesAvailable,
                          "health": c.health, "strength": c.rating(.strength, in: c.form), "beats": c.beats,
                          "credits": Dictionary(uniqueKeysWithValues: c.renownFacetCredits.filter { $0.value > 0 }.map { ($0.key.rawValue, $0.value) }),
                          "wounds": c.healthBoxes.map(\.rawValue)])
        }
        #expect(c.healthBoxes.filter { $0 == .bashing }.count == 1 && c.beats == 1)
        if try ForsakenFixtures.selected("ordinary-play-v1.json"), let exchange = ForsakenFixtures.exchange {
            try repository.exportData(for: c.id).write(to: exchange.appendingPathComponent("swift-ordinary-play-v1.json"))
            try ForsakenFixtures.write(trace, "swift-ordinary-trace.json")
        }
    }

    @Test func readsKotlinForsaken() throws {
        guard ProcessInfo.processInfo.environment["FORSAKEN_CHECK_KOTLIN"] == "1" else { return }
        let exchange = try #require(ForsakenFixtures.exchange), plan = try #require(ForsakenFixtures.plan)
        let directory = temporary(); defer { try? FileManager.default.removeItem(at: directory) }
        let repository = store(directory)
        for scenario in plan.scenarios {
            let file = "kotlin-" + URL(fileURLWithPath: scenario).lastPathComponent
            let bytes = try Data(contentsOf: exchange.appendingPathComponent(file))
            let id = try repository.importCharacter(repository.prepareImport(of: bytes))
            let c = try store(directory).load(id)
            #expect(try repository.exportData(for: id) == bytes)
            #expect(try ForsakenFixtures.object(JSONEncoder().encode(c)) == ForsakenFixtures.object(bytes))
            if scenario == "ordinary-play-v1.json" {
                let steps = try JSONDecoder().decode([Step].self, from: ForsakenFixtures.resource(scenario))
                #expect(c.experiencesAvailable == steps.last?.available && c.changeLog.map(\.experiences) == steps.last?.costs)
                #expect(c.beats == 1 && c.healthBoxes.filter { $0 == .bashing }.count == 1)
            } else if scenario.hasPrefix("creation-") {
                try ForsakenCreationExchange.consume(scenario, actual: c, exchange: exchange)
            } else if scenario.contains("creation") { #expect(c.creation?.freeSkill == .survival && c.creation?.grantedRenown == [.purity]) }
            else { #expect(c.name == "Mara Voss · Android" && c.rating(.strength, in: .gauru) == 10) }
        }
        try ForsakenFixtures.write(["game": "forsaken", "scenarios": plan.scenarios], "swift-consumed.json")
    }
}
