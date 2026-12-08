package ie.forsaken.rules

import ie.chronicles.core.*
import kotlinx.serialization.json.*
import org.junit.Assert.*
import org.junit.Test
import java.nio.file.Files
import java.util.Locale

class ForsakenCreationExchangeTest {
    private val codec=ForsakenCodec()
    private val edits=ForsakenEdits()
    private fun semantic(c: ForsakenState): JsonObject {
        val rules=ForsakenRules(c); val report=rules.creationReport
        fun ints(values: Map<String,Int>)=JsonObject(values.mapValues { JsonPrimitive(it.value) })
        fun strings(values: List<String>)=JsonArray(values.map(::JsonPrimitive))
        fun budget(b: CreationBudget)=buildJsonObject { put("used",b.used);put("allowed",b.allowed);put("priority",b.priority ?: -1) }
        return buildJsonObject {
            put("creation",c.creation!=null);put("xpMode",c.xpMode);put("available",rules.experiencesAvailable);put("strength",c.attributeRating("strength"))
            put("name",c.name);put("attributes",ints(c.attributes.associate { it.attribute to it.rating }));put("skills",ints(c.skills.associate { it.skill to it.rating }))
            put("specialties",JsonObject(c.skills.associate { it.skill to strings(it.specialties) }))
            put("renown",ints(c.renown.filterValues { it>0 }));put("credits",ints(c.renownFacetCredits.filterValues { it>0 }))
            put("grants",strings(c.creation?.grantedRenown.orEmpty().map { it.name }));put("freeSkill",c.creation?.freeSkill.orEmpty())
            put("attributePriorities",ints(c.creation?.attributePriorities.orEmpty()));put("skillPriorities",ints(c.creation?.skillPriorities.orEmpty()))
            put("merits",JsonArray(c.merits.map { buildJsonObject { put("name",rules.meritName(it));put("rating",it.rating) } }))
            put("facets",strings(c.facets.map(rules::facetName)));put("rites",JsonArray(c.rites.map { JsonPrimitive(rules.riteRating(it)) }))
            put("primalUrge",c.primalUrge);put("harmony",c.harmony)
            put("history",JsonArray(c.changeLog.map { buildJsonObject {
                put("kind",it.trait.substringBefore(':'));put("from",it.from);put("to",it.to);put("cost",it.experiences)
                put("creation",it.duringCreation==true);put("xpMode",it.xpMode)
            } }))
            if(c.creation!=null) put("report",buildJsonObject {
                put("withinLimits",report.isWithinLimits);put("overspend",report.overspend)
                put("attributes",JsonObject(report.attributes.mapKeys { it.key.name.lowercase(Locale.ROOT) }.mapValues { budget(it.value) }))
                put("skills",JsonObject(report.skills.mapKeys { it.key.name.lowercase(Locale.ROOT) }.mapValues { budget(it.value) }))
                put("specialties",budget(report.specialties));put("renown",budget(report.renown));put("shadow",budget(report.shadowFacets))
                put("wolf",budget(report.wolfFacets));put("rites",budget(report.rites));put("merits",budget(report.merits))
                put("steps",strings(rules.creationSteps.map { it.status.name }))
            })
        }
    }
    private fun apply(c: ForsakenCharacter, step: JsonObject, index: Int): ForsakenCharacter {
        val action=step.getValue("action").jsonPrimitive.content;val id=step["id"]?.jsonPrimitive?.content.orEmpty()
        val text=step["text"]?.jsonPrimitive?.content.orEmpty();val rating=step["rating"]?.jsonPrimitive?.int ?: 0;val at=800_200_000.0+index
        return when(action) {
            "identity" -> edits.change(c,at) { if(id=="tribe") it.copy(tribe=TraitSource(catalog=text)) else it.copy(auspice=TraitSource(catalog=text)) }
            "name" -> edits.change(c,at) { it.copy(name=text) }
            "priority" -> edits.priority(c,rating,TraitCategory.entries.first { it.name.equals(id,true) },step["skills"]?.jsonPrimitive?.boolean==true,at)
            "freeSkill" -> edits.freeSkill(c,id,at)
            "attribute" -> edits.change(c,at) { it.copy(attributes=it.attributes.map { a -> if(a.attribute==id) a.copy(rating=rating) else a }) }
            "skill" -> edits.change(c,at) { it.copy(skills=it.skills.map { sk -> if(sk.skill==id) sk.copy(rating=rating) else sk }) }
            "specialty" -> edits.specialty(c,id,-1,"",text,at)
            "renown" -> edits.renown(c,Renown.valueOf(id),rating,at)
            "learn" -> edits.learn(c,ForsakenCatalog.bundled.facet(id)!!,at)
            "rite" -> edits.change(c,at) { it.copy(rites=it.rites+OwnedRite(TraitSource(custom=text),customRating=rating)) }
            "merit" -> edits.change(c,at) { it.copy(merits=it.merits+Merit(TraitSource(custom=text),rating=rating)) }
            "primalUrge" -> edits.change(c,at) { it.copy(primalUrge=rating) }
            "finish" -> edits.finishCreation(c,rating,at)
            "leave" -> edits.leaveCreation(c,at)
            else -> error("Unknown creation action $action")
        }
    }
    @Test fun creationMatchesSwift() {
        for(name in ForsakenFixtures.scenarios.keys.filter { it.startsWith("creation-") }) {
            val directory=Files.createTempDirectory("forsaken-creation-exchange").toFile()
            try {
                val scenario=ForsakenFixtures.json(name).jsonObject
                val steps=scenario.getValue("steps").jsonArray;val split=scenario.getValue("swiftSteps").jsonPrimitive.int
                val repository=forsakenStore(directory);val start=scenario.getValue("start").jsonPrimitive.content
                var opened=if(start=="guided") repository.create(true) else repository.importCharacter(repository.prepareImport(ForsakenFixtures.bytes(start)))
                val trace=mutableListOf<JsonElement>()
                val exchange=ForsakenFixtures.exchange?.takeIf { ForsakenFixtures.selected(name) }
                for((index,step) in steps.withIndex()) {
                    if(index==split && exchange!=null) {
                        assertSameJson(Json.parseToJsonElement(exchange.resolve("swift-trace-$name").readText()),JsonArray(trace),"$name prefix")
                        // Continue the actual unfinished iOS save, with its identifiers and creation history.
                        opened=repository.importCharacter(repository.prepareImport(exchange.resolve("swift-$name").readBytes()))
                        assertSameJson(trace.last(),semantic(opened.saved.state),"$name imported prefix")
                    }
                    opened=repository.persist(opened,apply(opened.saved,step.jsonObject,index))
                    opened=forsakenStore(directory).open(opened.saved.id)
                    trace+=semantic(opened.saved.state)
                }
                val final=semantic(opened.saved.state)
                scenario.getValue("expected").jsonObject.forEach { (key,value) -> assertSameJson(value,final.getValue(key),"$name/$key") }
                exchange?.resolve("kotlin-$name")?.writeBytes(repository.export(opened.saved.id).bytes)
                exchange?.resolve("kotlin-trace-$name")?.writeText(JsonArray(trace).toString())
            } finally { directory.deleteRecursively() }
        }
    }
}
