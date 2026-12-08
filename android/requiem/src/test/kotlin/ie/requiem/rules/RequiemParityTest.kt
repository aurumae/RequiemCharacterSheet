package ie.requiem.rules

import kotlinx.serialization.json.*
import org.junit.Assert.*
import org.junit.Test

class RequiemParityTest {
    @Test fun bloodlineLineagePreservesInheritanceAccessAndHistoricalPrices() {
        val catalog = Catalog(mapOf("vtr2e-core.json" to """{
          "format":"requiem-catalog","version":1,"book":{"id":"test","name":"Test"},
          "clans":[{"id":"clan","name":"Clan","disciplines":["a","b","c"]},
            {"id":"other","name":"Other","disciplines":["b","c","d"]}],
          "bloodlines":[{"id":"original","name":"Original","disciplines":["d"]},
            {"id":"alias","name":"Alias","disciplines":["d"],"countsAs":"original","clanDisciplinesExcept":["a"]},
            {"id":"all","name":"All","disciplines":["d"],"clanDisciplinesExcept":[]}],
          "disciplines":[{"id":"a","name":"A"},{"id":"b","name":"B"},{"id":"c","name":"C"},{"id":"d","name":"D"},
            {"id":"secret","name":"Secret","bloodline":"original"}],
          "merits":[{"id":"restricted","name":"Restricted","prerequisites":[
            {"kind":"bloodline","id":"original"},{"kind":"attribute","id":"strength","minimum":3}]}],
          "mysteries":[{"id":"own","name":"Own","bloodline":"original"},
            {"id":"second","name":"Second","bloodline":"original"}]
        }"""))
        val c = CharacterSave(clan = TraitSource(catalog = "clan"), bloodline = TraitSource(catalog = "alias"))
        assertEquals(listOf("d", "b", "c"), c.inClanDisciplines(catalog))
        assertEquals(listOf("d", "a", "b", "c"), c.copy(bloodline = TraitSource(catalog = "all")).inClanDisciplines(catalog))
        assertEquals(listOf("d"), c.copy(bloodline = TraitSource(catalog = "original")).inClanDisciplines(catalog))
        assertEquals(listOf("d", "b", "c"), c.copy(clan = TraitSource(catalog = "other")).inClanDisciplines(catalog))
        assertEquals(listOf("d"), c.copy(clan = TraitSource(custom = "Unknown")).inClanDisciplines(catalog))
        val alias = catalog.entry(CatalogKind.bloodlines, "alias")!!
        assertEquals("D, B, C", c.bookDetail(alias, catalog).facts.single { it.label == "Disciplines" }.value)
        assertNull(c.reasonCantLearn(catalog.entry(CatalogKind.disciplines, "secret")!!, catalog))
        assertNotNull(c.copy(bloodline = TraitSource(catalog = "all")).reasonCantLearn(catalog.entry(CatalogKind.disciplines, "secret")!!, catalog))
        assertEquals(listOf(true, false), c.prerequisites(catalog.entry(CatalogKind.merits, "restricted")!!, catalog).map { it.met })

        var play = c.copy(xpMode = true).edit(SheetEdit.AddEntry(EntryKind.Discipline, TraitSource(catalog = "a")), catalog)
        val id = play.disciplines.single().id
        play = play.edit(SheetEdit.Identity(CharacterDetail.Bloodline, TraitSource(catalog = "all")), catalog)
            .edit(SheetEdit.EntryRating(EntryKind.Discipline, id, 2), catalog)
        val codec = CharacterCodec(catalog)
        play = codec.decode(codec.encode(play)).edit(SheetEdit.RemoveEntry(EntryKind.Discipline, id), catalog)
        assertEquals(listOf(4, 3, -7), play.changeLog.map { it.experiences })
        assertTrue(play.paidDots.isEmpty())

        assertTrue(c.showsCoils(catalog))
        assertFalse(CharacterSave().showsCoils(catalog))
        val own = Coil(TraitSource(catalog = "own"), 1)
        assertNull(c.coilWarning(own, catalog))
        assertEquals("Only the Original bloodline can learn this", CharacterSave().coilWarning(own, catalog))
        val guided = c.copy(creation = CreationState()).edit(SheetEdit.Mystery(own.mystery), catalog)
        val rated = guided.edit(SheetEdit.EntryRating(EntryKind.Coil, guided.coils.single().id, 1), catalog)
        assertEquals(1, rated.coils.single().rating)
        assertFalse(rated.creationReport(catalog).problems.any { it.kind == CreationProblemKind.CoilStatus })
        assertTrue(rated.copy(bloodline = TraitSource(custom = "Other")).creationReport(catalog).problems.any { it.kind == CreationProblemKind.CoilStatus })
        var advanced = c.copy(xpMode = true).edit(SheetEdit.Mystery(own.mystery), catalog)
        advanced = advanced.edit(SheetEdit.EntryRating(EntryKind.Coil, advanced.coils.single().id, 1), catalog)
            .edit(SheetEdit.AddEntry(EntryKind.Coil, TraitSource(catalog = "second")), catalog)
        advanced = advanced.edit(SheetEdit.EntryRating(EntryKind.Coil, advanced.coils.last().id, 1), catalog)
        assertEquals(listOf(3, 4), advanced.changeLog.map { it.experiences })
    }

    private fun visibilityCatalog(): Catalog {
        fun book(id: String, official: Boolean) = buildJsonObject {
            put("format", "requiem-catalog"); put("version", 1)
            put("book", buildJsonObject { put("id", id); put("name", id); put("official", official) })
            CatalogKind.entries.forEach { kind -> put(kind.name, buildJsonArray {
                add(buildJsonObject {
                    put("id", "${kind.name}-$id"); put("name", "${kind.name} $id")
                    put("source", buildJsonObject { put("book", id); put("page", 1) })
                    if (kind == CatalogKind.disciplines) put("kind", "ritual")
                    if (kind == CatalogKind.merits) put("qualifier", buildJsonObject {
                        put("prompt", "Covenant"); put("fromCovenants", true)
                    })
                })
            }) }
        }.toString()
        return Catalog(mapOf("vtr2e-core.json" to book("core", true),
            "a.json" to book("fan", false), "z.json" to book("official", true)))
    }

    @Test fun unofficialBooksAreOrderedLabelledAndFilteredWithoutRemovingOwnedTraits() {
        val catalog = visibilityCatalog()
        assertEquals(listOf("core", "official", "fan"), catalog.books.keys.toList())
        val off = CharacterSave(covenant = TraitSource(catalog = "covenants-fan"),
            disciplines = listOf(Discipline(TraitSource(catalog = "disciplines-fan"), 2)))
        val on = off.edit(SheetEdit.UnofficialContent(true), catalog)
        for (kind in CatalogKind.entries) {
            assertEquals(listOf("core", "official"), off.visibleEntries(kind, catalog).map { it.bookId })
            assertEquals(listOf("core", "official", "fan"), on.visibleEntries(kind, catalog).map { it.bookId })
            assertNull(catalog.source(kind, "${kind.name} fan").catalog)
        }
        for (kind in EntryKind.entries) {
            assertTrue(off.catalogOptions(kind, catalog, "fan").isEmpty())
            assertTrue(on.catalogOptions(kind, catalog, "fan").isNotEmpty())
        }
        assertTrue(off.catalogOptions(EntryKind.Coil, catalog, "fan", choosingMystery = true).isEmpty())
        assertTrue(off.identityOptions(CharacterDetail.Clan, catalog, "fan").isEmpty())
        assertEquals("fan (Unofficial)", catalog.bookSections(on.visibleEntries(CatalogKind.clans, catalog), { it }).last().book)
        val hiddenAgain = on.edit(SheetEdit.UnofficialContent(false), catalog)
        assertEquals(off.disciplines, hiddenAgain.disciplines)
        assertEquals("disciplines fan", hiddenAgain.entryRows(EntryKind.Discipline, catalog).single().name)
        val status = catalog.entry(CatalogKind.merits, "merits-core")!!
        assertTrue(hiddenAgain.qualifierChoices(status, catalog)!!.contains("covenants fan"))
        assertFalse(hiddenAgain.copy(covenant = TraitSource(custom = "")).qualifierChoices(status, catalog)!!.contains("covenants fan"))
    }

    @Test fun unofficialContentUsesSchema13OnlyWhileOnAndPreservesSavedState() {
        val catalog = visibilityCatalog()
        val codec = CharacterCodec(catalog)
        fun fields(c: CharacterSave) = Json.parseToJsonElement(codec.encode(c)).jsonObject
        val blank = CharacterSave()
        val condition = blank.edit(SheetEdit.AddCondition(TraitSource(custom = "Example")), catalog)
        val history = condition.edit(SheetEdit.ConditionAction(condition.conditions.single().id, ConditionEvent.ended), catalog)
        for ((base, schema) in listOf(blank to 10, condition to 11, history to 11, blank.copy(elderBaneActive = true) to 12)) {
            val on = base.edit(SheetEdit.UnofficialContent(true), catalog)
            assertEquals(JsonPrimitive(13), fields(on)["schemaVersion"])
            assertEquals(JsonPrimitive(true), fields(on)["showsUnofficialContent"])
            assertTrue(codec.decode(codec.encode(on)).showsUnofficialContent)
            assertEquals(base.changeLog, on.changeLog)
            assertEquals(base.paidDots, on.paidDots)
            val off = on.edit(SheetEdit.UnofficialContent(false), catalog)
            assertEquals(JsonPrimitive(schema), fields(off)["schemaVersion"])
            assertFalse(fields(off).containsKey("showsUnofficialContent"))
            assertEquals(fields(base), fields(off))
        }
        assertThrows(UnsupportedSchema::class.java) { codec.decode("""{"name":"Future","schemaVersion":14}""") }
    }

    private fun identityCatalog(): Catalog {
        fun book(id: String, official: Boolean, suffix: String) = """{
          "format":"requiem-catalog","version":1,"book":{"id":"$id","name":"$id","official":$official},
          "clans":[{"id":"clan-$suffix","name":"Same Clan","source":{"book":"$id","page":1}}],
          "bloodlines":[{"id":"line-$suffix","name":"Same Line","source":{"book":"$id","page":2}},
            {"id":"unique-$suffix","name":"Unique $suffix","source":{"book":"$id","page":3}}]
        }"""
        return Catalog(mapOf("vtr2e-core.json" to book("core", true, "core"),
            "unofficial-a.json" to book("fan-a", false, "a"), "unofficial-b.json" to book("fan-b", false, "b")))
    }

    @Test fun selectedIdentitiesKeepTheirIdsAcrossDuplicateNamesAndReopening() {
        val catalog = identityCatalog()
        val codec = CharacterCodec(catalog)
        for (suffix in listOf("core", "a", "b")) {
            val c = CharacterSave().edit(SheetEdit.Identity(CharacterDetail.Clan, TraitSource(catalog = "clan-$suffix")), catalog)
                .edit(SheetEdit.Identity(CharacterDetail.Bloodline, TraitSource(catalog = "line-$suffix")), catalog)
            val reopened = codec.decode(codec.encode(c))
            assertEquals("clan-$suffix", reopened.clan.catalog)
            assertEquals("line-$suffix", reopened.bloodline.catalog)
            assertEquals(c.clan, CharacterDetail.Clan.source(reopened, catalog))
            assertEquals(c.bloodline, CharacterDetail.Bloodline.source(reopened, catalog))
            assertEquals(if (suffix == "core") "core" else "fan-$suffix",
                catalog.entry(CatalogKind.bloodlines, CharacterDetail.Bloodline.source(reopened, catalog))!!.bookId)
        }
        val c = CharacterSave()
        assertSame(c, c.edit(SheetEdit.Identity(CharacterDetail.Clan, TraitSource(catalog = "missing")), catalog))
    }

    @Test fun customAndLegacyNamesNeverAcquireUnofficialRules() {
        val catalog = identityCatalog()
        val codec = CharacterCodec(catalog)
        val c = CharacterSave().edit(SheetEdit.Detail(CharacterDetail.Bloodline, "Unique a"), catalog)
        assertEquals(TraitSource(custom = "Unique a"), c.bloodline)
        assertEquals(c.bloodline, codec.decode(codec.encode(c)).bloodline)
        assertEquals(c.bloodline, codec.decode("""{"schemaVersion":9,"name":"Legacy","bloodline":"Unique a"}""").bloodline)
        assertEquals("line-core", catalog.source(CatalogKind.bloodlines, "Same Line").catalog)
        // Choosing an unofficial entry explicitly still works; only name linking excludes it.
        assertEquals("unique-a", c.edit(SheetEdit.Identity(CharacterDetail.Bloodline, TraitSource(catalog = "unique-a")), catalog).bloodline.catalog)
    }
}
