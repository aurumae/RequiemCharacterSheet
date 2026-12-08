package ie.requiem.rules

import kotlinx.serialization.json.*
import org.junit.Assert.*
import org.junit.Test

class RequiemParityTest {
    @Test fun bloodlineGiftsAppearInChoicesAndDetailsWithTheirSource() {
        val catalog = Catalog(mapOf("vtr2e-core.json" to """{
          "format":"requiem-catalog","version":1,"book":{"id":"test","name":"Test"},
          "bloodlines":[{"id":"gifted","name":"Gifted","source":{"book":"test","page":20},
            "gift":{"name":"A Gift","summary":"Its effect","page":21}}]
        }"""))
        val c = CharacterSave()
        assertTrue(c.identityOptions(CharacterDetail.Bloodline, catalog).single().details.contains("Gift: A Gift"))
        val detail = c.bookDetail(catalog.entry(CatalogKind.bloodlines, "gifted")!!, catalog)
        assertEquals("A Gift. Its effect", detail.facts.single { it.label == "Gift" }.value)
        assertEquals("Test, p. 21", detail.facts.single { it.label == "Gift source" }.value)
        assertEquals("Test, p. 20", detail.citation)
    }

    @Test fun styleTagsAndSameRatingManeuversRemainVisibleAndUnknownCategoriesFollowKnownOnes() {
        val catalog = Catalog(mapOf("vtr2e-core.json" to """{
          "format":"requiem-catalog","version":1,"book":{"id":"test","name":"Test"},
          "merits":[{"id":"style","name":"Style","category":"fighting","source":{"book":"test"},
            "styleTags":["Striking","Tactical"],"styleManeuvers":[
              {"dots":4,"name":"First","summary":"First effect"},{"dots":4,"name":"Second","summary":"Second effect"},
              {"dots":5,"name":"Third","summary":"Third effect"},{"dots":5,"name":"Fourth","summary":"Fourth effect"}]},
            {"id":"unknown-z","name":"Unknown Z","category":"zeta","source":{"book":"test"}},
            {"id":"known","name":"Known","category":"mental","source":{"book":"test"}},
            {"id":"unknown-a","name":"Unknown A","category":"alpha","source":{"book":"test"}}]
        }"""))
        val c = CharacterSave()
        val detail = c.bookDetail(catalog.entry(CatalogKind.merits, "style")!!, catalog, 4)
        assertEquals("Striking, Tactical", detail.facts.single { it.label == "Style Tags" }.value)
        assertEquals(listOf("First", "Second", "Third", "Fourth"), detail.blocks.map { it.title })
        assertEquals(listOf(true, true, false, false), detail.blocks.map { it.learned })
        assertEquals(listOf("Mental", "Fighting", "Zeta", "Alpha"), c.catalogSections(EntryKind.Merit, catalog).map { it.title })
    }

    @Test fun combatReferenceKindsKeepAllSourceFieldsAndPrecedence() {
        val catalog = Catalog.bundled()
        for (kind in listOf(CatalogKind.tilts, CatalogKind.weapons, CatalogKind.weaponTags, CatalogKind.armor, CatalogKind.equipment)) {
            val expected = sourceEntries(kind)
            assertTrue("Missing reference entries: $kind", expected.isNotEmpty())
            assertEquals(expected, catalog.entries(kind))
            assertEquals(expected.keys.toList(), catalog.entries(kind).keys.toList())
            for ((id, fields) in expected) {
                assertEquals(fields, catalog.entry(kind, id)!!.raw)
                assertEquals(fields.getValue("name").jsonPrimitive.content, catalog.name(kind, TraitSource(catalog = id)))
            }
        }
    }

    @Test fun templateMeritGrantsAreScopedAndCreationEnforcesThemWhilePlayWarns() {
        val catalog = Catalog(mapOf("vtr2e-core.json" to """{
          "format":"requiem-catalog","version":1,"book":{"id":"test","name":"Test"},
          "bloodlines":[{"id":"donor","name":"Donor","templateAccess":[{"template":"beast","merits":["exclusive","limited"]}]},
            {"id":"alias","name":"Alias","countsAs":"donor"}],
          "clans":[{"id":"clan","name":"Clan","templateAccess":[{"template":"beast","merits":["other"]}]}],
          "merits":[{"id":"exclusive","name":"Exclusive","ratings":[1],"prerequisites":[{"kind":"template","id":"beast","text":"Beast"}]},
            {"id":"limited","name":"Limited","ratings":[1],"prerequisites":[{"kind":"template","id":"beast","text":"Beast"},{"kind":"attribute","id":"strength","minimum":3}]},
            {"id":"other","name":"Other","ratings":[1],"prerequisites":[{"kind":"template","id":"beast","text":"Beast"}]},
            {"id":"vampire","name":"Vampire","ratings":[1],"prerequisites":[{"kind":"template","id":"vampire"}]}]
        }"""))
        val exclusive = catalog.entry(CatalogKind.merits, "exclusive")!!
        val add = SheetEdit.AddEntry(EntryKind.Merit, exclusive.source())
        val plain = CharacterSave()
        assertEquals("Only for Beasts", plain.prerequisites(exclusive, catalog).warningText())
        assertTrue(plain.prerequisites(exclusive, catalog).single().unavailable)
        assertNotNull(plain.copy(creation = CreationState()).creationEntryRejection(add, catalog))
        val guided = plain.copy(creation = CreationState())
        assertSame(guided, guided.edit(add, catalog))
        assertEquals(1, plain.edit(add, catalog).merits.size)
        val donor = plain.copy(bloodline = TraitSource(catalog = "donor"))
        assertEquals(PrerequisiteCheck("Bloodline: Donor", true), donor.prerequisites(exclusive, catalog).single())
        assertNull(donor.copy(creation = CreationState()).creationEntryRejection(add, catalog))
        assertEquals(1, donor.copy(creation = CreationState()).edit(add, catalog).merits.size)
        assertEquals(listOf(true, false), donor.prerequisites(catalog.entry(CatalogKind.merits, "limited")!!, catalog).map { it.met })
        assertFalse(donor.prerequisites(catalog.entry(CatalogKind.merits, "other")!!, catalog).single().met!!)
        assertFalse(donor.copy(bloodline = TraitSource(catalog = "alias")).prerequisites(exclusive, catalog).single().met!!)
        assertEquals(PrerequisiteCheck("Clan: Clan", true), plain.copy(clan = TraitSource(catalog = "clan"))
            .prerequisites(catalog.entry(CatalogKind.merits, "other")!!, catalog).single())
        assertEquals(PrerequisiteCheck("Kindred", true), plain.prerequisites(catalog.entry(CatalogKind.merits, "vampire")!!, catalog).single())
        val retained = donor.copy(showsUnofficialContent = true).edit(add, catalog).edit(SheetEdit.UnofficialContent(false), catalog)
        assertTrue(retained.prerequisites(exclusive, catalog).single().met!!)
        val removed = retained.edit(SheetEdit.Identity(CharacterDetail.Bloodline, TraitSource(custom = "")), catalog)
        assertFalse(removed.prerequisites(exclusive, catalog).single().met!!)
        assertEquals(retained.merits, removed.merits)
    }

    @Test fun covenantFreeSorceryMatchesCreationCastingFactsAndRecordedRitualPrices() {
        val catalog = Catalog(mapOf("vtr2e-core.json" to """{
          "format":"requiem-catalog","version":1,"book":{"id":"test","name":"Test"},
          "disciplines":[{"id":"necro","name":"Necro","kind":"ritual","ritualRules":{
            "humanity":"breakingPointAtSeven","castingCost":{"vitae":"varies"}}},
            {"id":"suikast","name":"Suikast","kind":"ritual","ritualRules":{"humanity":"capAtTenMinusDots"}},
            {"id":"restricted","name":"Restricted","kind":"ritual","ritualRules":{"covenant":"circle","covenantStatusMinimum":0}}],
          "rituals":[{"id":"focus","name":"Focus","discipline":"necro","dots":1,"focus":"An urn"},
            {"id":"sacrifice","name":"Sacrifice","discipline":"necro","dots":1,"sacrifice":"A memory"},
            {"id":"both","name":"Both","discipline":"necro","dots":2,"focus":"Ash","sacrifice":"Blood"},
            {"id":"plain","name":"Plain","discipline":"necro","dots":3}]
        }"""))
        val blank = CharacterSave()
        for (id in listOf("necro", "suikast")) {
            val entry = catalog.entry(CatalogKind.disciplines, id)!!
            assertTrue(blank.hasRitualStatus(entry, catalog))
            assertNull(blank.ritualLearningWarning(entry, catalog))
            assertEquals("", entry.ritualRequirementText(catalog))
            assertFalse(blank.bookDetail(entry, catalog).facts.any { it.label == "Learned with" })
            assertNull(blank.copy(creation = CreationState()).creationEntryRejection(SheetEdit.AddEntry(EntryKind.Discipline, entry.source()), catalog))
        }
        assertFalse(blank.hasRitualStatus(catalog.entry(CatalogKind.disciplines, "restricted")!!, catalog))
        assertEquals("Casting a ritual is a breaking point at Humanity 7 or higher.",
            blank.bookDetail(catalog.entry(CatalogKind.disciplines, "necro")!!, catalog).facts.single { it.label == "Humanity" }.value)
        for ((id, cost) in mapOf("focus" to "2 Vitae", "sacrifice" to "1 Vitae", "both" to "2 Vitae", "plain" to "3 Vitae")) {
            val facts = blank.bookDetail(catalog.entry(CatalogKind.rituals, id)!!, catalog).facts
            assertEquals(cost, facts.single { it.label == "Casting cost" }.value)
            if (id == "both") {
                assertEquals("Ash", facts.single { it.label == "Material focus" }.value)
                assertEquals("Blood", facts.single { it.label == "Sacrifice" }.value)
            }
        }
        assertEquals(8, blank.copy(disciplines = listOf(Discipline(TraitSource(catalog = "suikast"), 2))).humanityCap(catalog)!!.limit)
        var play = blank.copy(xpMode = true).edit(SheetEdit.AddEntry(EntryKind.Discipline, TraitSource(catalog = "necro")), catalog)
            .edit(SheetEdit.AddEntry(EntryKind.Ritual, TraitSource(catalog = "focus")), catalog)
            .edit(SheetEdit.AddEntry(EntryKind.Ritual, TraitSource(catalog = "sacrifice")), catalog)
        assertEquals(listOf(4, 0, 2), play.changeLog.map { it.experiences })
        val codec = CharacterCodec(catalog)
        play = codec.decode(codec.encode(play)).edit(SheetEdit.RemoveEntry(EntryKind.Ritual, play.rituals.last().id), catalog)
        assertEquals(-2, play.changeLog.last().experiences)
        assertEquals(7, play.humanity)
    }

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
