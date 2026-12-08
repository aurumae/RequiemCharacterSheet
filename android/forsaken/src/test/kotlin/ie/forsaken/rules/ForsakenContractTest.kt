package ie.forsaken.rules

import ie.chronicles.core.*
import java.io.File
import java.util.UUID
import kotlinx.serialization.json.*
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

internal object ForsakenFixtures {
    fun bytes(path: String) = requireNotNull(javaClass.getResource("/$path")) { "Missing Forsaken fixture $path" }.readBytes()
    fun json(path: String) = Json.parseToJsonElement(bytes(path).decodeToString())
    val manifest = json("contracts.json").jsonObject
    val platform = manifest.getValue("platforms").jsonObject.getValue("android").jsonObject
    val scenarios = manifest.getValue("scenarios").jsonObject
    val plan = System.getProperty("forsakenContractPlan")?.let { Json.parseToJsonElement(File(it).readText()).jsonObject }
    val exchange = System.getProperty("forsakenExchangeDir")?.let(::File)
    fun selected(name: String): Boolean {
        if (plan != null) {
            check(plan.getValue("game").jsonPrimitive.content == "forsaken")
            return JsonPrimitive(name) in plan.getValue("scenarios").jsonArray
        }
        val scenario = scenarios.getValue(name).jsonObject
        return scenario.getValue("requires").jsonArray.all { it in platform.getValue("capabilities").jsonArray }
    }
}

class ForsakenContractTest {
    @get:Rule val temporary = TemporaryFolder()
    private val codec = ForsakenCodec()
    private val edits = ForsakenEdits()
    private fun store() = forsakenStore(temporary.root)

    @Test fun declarationsMatchActualReaderAndConditionalWriters() {
        val platform = ForsakenFixtures.platform
        assertEquals(platform.getValue("readSchema").jsonPrimitive.int, codec.currentSchema)
        val cases = mapOf("plain" to codec.character(), "play" to codec.decode(ForsakenFixtures.bytes("characters/forsaken-v1-play.json").decodeToString()),
            "creation" to codec.decode(ForsakenFixtures.bytes("characters/forsaken-v1-creation.json").decodeToString()))
        val writers = platform.getValue("writers").jsonObject
        assertEquals(writers.keys, cases.keys)
        cases.forEach { (name, c) ->
            val raw = Json.parseToJsonElement(codec.encode(c)).jsonObject
            assertEquals(writers[name], raw["schemaVersion"])
            assertEquals(JsonPrimitive("forsaken"), raw["game"])
        }
    }

    @Test fun everyNewerScenarioIsRejectedWithoutChangingStorage() {
        val repository = store(); val original = ForsakenFixtures.bytes("characters/forsaken-v1-play.json")
        val opened = repository.importCharacter(repository.prepareImport(original))
        val newer = ForsakenFixtures.scenarios.filter { (name, value) -> name.startsWith("characters/") && value.jsonObject.getValue("schema").jsonPrimitive.int > codec.currentSchema }
            .keys.map(ForsakenFixtures::bytes)
        val rejected = newer + listOf("""{"game":"forsaken","schemaVersion":${codec.currentSchema + 1},"name":"Future"}""",
            """{"name":"Vampire"}""", """{"game":"requiem","schemaVersion":999}""", """{"game":"unknown"}""").map(String::toByteArray)
        for (bytes in rejected) {
            assertThrows(CharacterDocumentError::class.java) { repository.prepareImport(bytes) }
            assertArrayEquals(original, repository.export(opened.saved.id).bytes)
            val id = UUID.randomUUID(); val file = File(temporary.root, "$id.json"); file.writeBytes(bytes)
            assertThrows(Exception::class.java) { store().open(id) }
            assertArrayEquals(bytes, file.readBytes()); assertTrue(file.delete())
        }
    }

    @Test fun exchangesSavedCharactersThroughTheProductionStore() {
        val repository = store()
        for ((path, scenario) in ForsakenFixtures.scenarios) {
            val value = scenario.jsonObject
            if (JsonPrimitive("transfer") !in value.getValue("roles").jsonArray || value.getValue("schema").jsonPrimitive.int > codec.currentSchema) continue
            val exchange = ForsakenFixtures.exchange?.takeIf { ForsakenFixtures.selected(path) }
            val source = exchange?.resolve("swift-${File(path).name}")?.readBytes() ?: ForsakenFixtures.bytes(path)
            var opened = repository.importCharacter(repository.prepareImport(source))
            assertArrayEquals(source, store().export(opened.saved.id).bytes)
            assertTrue(repository.prepareImport(source).identical)
            assertSame(opened, repository.persist(opened, opened.saved))
            // Editing an ordinary sheet crosses the actual writer boundary. Creation stays untouched until its port.
            if (opened.saved.state.creation == null) {
                opened = repository.persist(opened, edits.change(opened.saved) { it.copy(name = it.name + " · Android") })
                assertEquals("Mara Voss · Android", store().open(opened.saved.id).saved.name)
                assertEquals(10, ForsakenRules(opened.saved.state).attribute("strength", Form.gauru))
            }
            val bytes = store().export(opened.saved.id).bytes
            assertSameJson(Json.parseToJsonElement(bytes.decodeToString()), Json.parseToJsonElement(codec.encode(codec.decode(bytes.decodeToString()))))
            exchange?.resolve("kotlin-${File(path).name}")?.writeBytes(bytes)
        }
    }

    @Test fun catalogInventoryMatchesSwift() {
        val c = ForsakenCatalog.bundled
        val inventory = buildJsonObject {
            put("books", JsonArray(c.books.keys.map(::JsonPrimitive)))
            CatalogKind.entries.forEach { kind -> put(kind.name, JsonArray(c.all(kind).map { JsonPrimitive(it.id) })) }
        }
        assertEquals(ForsakenFixtures.platform.getValue("catalogKinds").jsonArray.map { it.jsonPrimitive.content }.toSet(), CatalogKind.entries.map { it.name }.toSet())
        ForsakenFixtures.exchange?.let { directory ->
            assertSameJson(Json.parseToJsonElement(directory.resolve("inventory.json").readText()), inventory)
            assertSameJson(Json.parseToJsonElement(directory.resolve("swift-catalog.json").readText()), inventory)
            directory.resolve("kotlin-catalog.json").writeText(inventory.toString())
        }
    }

    @Test fun ordinaryPlayMatchesSwift() {
        val steps = ForsakenFixtures.json("ordinary-play-v1.json").jsonArray
        val repository = store(); var opened = repository.create(); val trace = mutableListOf<JsonElement>()
        for ((index, raw) in steps.withIndex()) {
            val step = raw.jsonObject; val action = step.getValue("action").jsonPrimitive.content
            val id = step["id"]?.jsonPrimitive?.content.orEmpty()
            val rating = step["rating"]?.jsonPrimitive?.int ?: 0
            val time = 800_100_000.25 + index
            val current = opened.saved
            val changed = when (action) {
                "setup" -> edits.change(current, time) { it.copy(name = "Exchange wolf", auspice = TraitSource(catalog = "rahu"), tribe = TraitSource(catalog = "blood-talons"), experiences = 60, xpMode = true) }
                "attribute" -> edits.change(current, time) { s -> s.copy(attributes = s.attributes.map { if (it.attribute == id) it.copy(rating = rating) else it }) }
                "skill" -> edits.change(current, time) { s -> s.copy(skills = s.skills.map { if (it.skill == id) it.copy(rating = rating) else it }) }
                "renown" -> edits.renown(current, Renown.valueOf(id), rating, time)
                "learn" -> edits.learn(current, ForsakenCatalog.bundled.facet(id)!!, time)
                "forget" -> edits.forget(current, current.state.facets.first { it.source.catalog == id }.id, time)
                "active" -> edits.change(current, time) { s -> s.copy(facets = s.facets.map { if (it.source.catalog == id) it.copy(active = step.getValue("enabled").jsonPrimitive.boolean) else it }) }
                "form" -> edits.change(current, time) { it.copy(form = Form.valueOf(id)) }
                "wound" -> edits.change(current, time) { it.copy(healthTrack = it.healthTrack.editBox(ForsakenRules(it).health(), step.getValue("index").jsonPrimitive.int, Damage.none) { Damage.bashing }) }
                "specialty", "removeSpecialty" -> {
                    val previous = current.state.skills.first { it.skill == id }.specialties.firstOrNull()
                    edits.specialty(current, id, if (previous == null) -1 else 0, previous.orEmpty(), step["text"]?.jsonPrimitive?.content.orEmpty(), time)
                }
                "rite" -> edits.change(current, time) { it.copy(rites = it.rites + OwnedRite(TraitSource(catalog = id))) }
                "lodge" -> edits.change(current, time) { it.copy(lodge = TraitSource(catalog = id)) }
                "removeRite" -> edits.change(current, time) { it.copy(rites = it.rites.filterNot { row -> row.source.catalog == id }) }
                "condition" -> edits.condition(current, CharacterCondition(TraitSource(catalog = id)), ConditionEvent.added, time)
                "resolve" -> edits.condition(current, current.state.conditions.first { it.source.catalog == id }, ConditionEvent.resolved, time)
                else -> error("Unknown Forsaken action $action")
            }
            opened = repository.persist(opened, changed)
            opened = store().open(opened.saved.id)
            val c = opened.saved.state; val rules = ForsakenRules(c)
            assertEquals("$index: $action", step.getValue("costs").jsonArray.map { it.jsonPrimitive.int }, c.changeLog.map { it.experiences })
            assertEquals("$index: $action", step.getValue("available").jsonPrimitive.int, rules.experiencesAvailable)
            trace += buildJsonObject {
                put("action", action); put("costs", JsonArray(c.changeLog.map { JsonPrimitive(it.experiences) })); put("available", rules.experiencesAvailable)
                put("health", rules.health()); put("strength", rules.attribute("strength")); put("beats", c.beats)
                put("credits", JsonObject(c.renownFacetCredits.filterValues { it > 0 }.mapValues { JsonPrimitive(it.value) }))
                put("wounds", JsonArray((0 until rules.health()).map { JsonPrimitive((c.healthTrack.getOrNull(it) ?: Damage.none).name) }))
            }
        }
        assertEquals(1, opened.saved.state.beats)
        assertEquals(1, opened.saved.state.healthTrack.count { it == Damage.bashing })
        ForsakenFixtures.exchange?.takeIf { ForsakenFixtures.selected("ordinary-play-v1.json") }?.let { directory ->
            assertSameJson(Json.parseToJsonElement(directory.resolve("swift-ordinary-trace.json").readText()), JsonArray(trace), "ordinary-play trace")
            // Consume Swift's real exported character through the same file store used by the app.
            val swift = repository.importCharacter(repository.prepareImport(directory.resolve("swift-ordinary-play-v1.json").readBytes()))
            assertEquals(ForsakenRules(opened.saved.state).experiencesAvailable, ForsakenRules(swift.saved.state).experiencesAvailable)
            assertEquals(opened.saved.state.changeLog.map { it.experiences }, swift.saved.state.changeLog.map { it.experiences })
            directory.resolve("kotlin-ordinary-play-v1.json").writeBytes(repository.export(opened.saved.id).bytes)
            directory.resolve("kotlin-ordinary-trace.json").writeText(JsonArray(trace).toString())
        }
    }
}
