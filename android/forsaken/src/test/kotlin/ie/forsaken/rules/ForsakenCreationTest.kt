package ie.forsaken.rules

import ie.chronicles.core.*
import org.junit.Assert.*
import org.junit.Test
import java.nio.file.Files

class ForsakenCreationTest {
    private val catalog = ForsakenCatalog.bundled
    private val codec = ForsakenCodec(catalog)
    private val edits = ForsakenEdits(catalog)
    private fun rahu(tribe: String = "blood-talons") = guidedForsakenState().copy(
        auspice = TraitSource(catalog = "rahu"), tribe = TraitSource(catalog = tribe))
    private fun rules(s: ForsakenState) = ForsakenRules(s, catalog)
    private fun facet(id: String) = OwnedFacet(TraitSource(catalog = id))

    @Test fun guidedCharactersStartWithTheFreeMerits() {
        val directory = Files.createTempDirectory("forsaken-guided").toFile()
        try {
            val store = forsakenStore(directory); val c = store.create(true)
            val reopened = forsakenStore(directory).open(c.saved.id).saved
            assertNotNull(reopened.state.creation)
            assertEquals(listOf("Totem", "Language (First Tongue)"), reopened.state.merits.map(rules(reopened.state)::meritName))
            assertEquals(0, rules(reopened.state).creationReport.merits.used)
            assertTrue(rules(reopened.state).creationReport.isWithinLimits)
            assertEquals(7, reopened.state.essence); assertEquals(7, reopened.state.harmony)
            assertFalse(reopened.state.xpMode)
        } finally { directory.deleteRecursively() }
    }
    @Test fun factionRenownAndMoonLimitsMatchTheBooks() {
        val forsaken = rahu().applyingCreationGrants(catalog)
        assertEquals(mapOf("purity" to 1, "glory" to 1), forsaken.renown)
        assertEquals(2, rules(forsaken).creationMaximum("renown:purity", 5))
        val full = forsaken.copy(renown = mapOf("purity" to 1,"glory" to 1,"honor" to 1))
        assertEquals(1, rules(full).creationMaximum("renown:glory",5))
        val ghost = rahu("ghost-wolves").applyingCreationGrants(catalog)
        assertEquals(2, rules(ghost).creationReport.renown.allowed)
        assertEquals(1, rules(ghost).creationMaximum("renown:purity",5))
        assertEquals(1, rules(ghost).creationMaximum("renown:glory",5))
        assertTrue(rules(ghost.copy(renown = mapOf("honor" to 2))).creationReport.problems.any { it.code.startsWith("renownMissing") })
        val pure = rahu("predator-kings").applyingCreationGrants(catalog)
        assertEquals(mapOf("glory" to 1), pure.renown)
        assertEquals(2, pure.merits.first { it.source.catalog == "totem" }.rating)
        assertTrue(rules(pure.copy(renown = mapOf("glory" to 1,"cunning" to 1))).creationReport.problems.any { it.code == "pureRenown" })
        val c = codec.character(ghost)
        assertSame(c, edits.renown(c,Renown.purity,2)); assertSame(c,edits.renown(c,Renown.purity,0))
        // A hand-edited save can disagree with its grant provenance. Unrelated edits must still work.
        val inconsistent=codec.character(ghost.copy(renown=mapOf("glory" to 2)))
        assertEquals("Still editable",edits.change(inconsistent) { it.copy(name="Still editable") }.name)
    }
    @Test fun affinitiesDistinctShadowGiftsAndWolfFacetsAreEnforced() {
        val forsaken = rahu().copy(renown = mapOf("purity" to 1,"glory" to 2),
            facets = listOf(facet("rage-berserkers-might"),facet("dominance-snarl-of-the-predator")))
        assertTrue(rules(forsaken).creationReport.isWithinLimits)
        assertNotNull(rules(forsaken).creationReason(PendingCreationTrait.Facet(catalog.facet("death-barghest")!!)))
        val sameGift = forsaken.copy(facets = listOf(facet("dominance-snarl-of-the-predator"),facet("dominance-glorious-lunacy")))
        assertEquals(setOf("distinctGifts"),rules(sameGift).creationReport.problems.map { it.code }.toSet())
        val ghost = rahu("ghost-wolves").copy(renown = mapOf("glory" to 1),facets = listOf(facet("rage-berserkers-might")))
        assertTrue(rules(ghost).creationReport.problems.any { it.code == "affinities" })
        assertTrue(rules(ghost.copy(facets = listOf(facet("dominance-glorious-lunacy")))).creationReport.isWithinLimits)
        val wolf = rahu().copy(renown = mapOf("cunning" to 1),facets = listOf(facet("hunting-honed-senses")))
        assertTrue(rules(wolf).creationReport.isWithinLimits)
        assertTrue(rules(wolf.copy(renown = wolf.renown + ("purity" to 2))).creationReport.problems.any { it.code == "wolf/0" })
        val pure = rahu("predator-kings").copy(renown = mapOf("glory" to 1,"purity" to 1),facets = listOf(
            facet("rage-berserkers-might"),facet("strength-predators-unmatched-pursuit"),facet("dominance-snarl-of-the-predator"),facet("hunting-cow-the-prey")))
        assertTrue(rules(pure).creationReport.isWithinLimits)
        assertEquals(3,rules(pure).creationReport.shadowFacets.allowed)
        assertTrue(rules(pure.copy(facets = listOf(facet("rage-berserkers-might"),facet("rage-slaughterer")))).creationReport.isWithinLimits)
    }
    @Test fun grantsMoveOnlyOnExplicitIdentityChangesAndDoNotCreatePaidDots() {
        var c = codec.character(rahu().applyingCreationGrants(catalog))
        c = edits.freeSkill(c,"brawl")
        assertEquals(1,c.state.skillRating("brawl")); assertEquals(0,rules(c.state).creationReport.skills.getValue(TraitCategory.Physical).used)
        c = edits.change(c) { it.copy(auspice = TraitSource(catalog = "cahalith")) }
        assertEquals(0,c.state.skillRating("brawl")); assertTrue(rules(c.state).needsFreeSkill)
        c = edits.change(c) { it.copy(tribe = TraitSource(catalog = "storm-lords")) }
        assertEquals(mapOf("glory" to 1,"honor" to 1),c.state.renown.filterValues { it>0 })
        c = edits.change(c) { it.copy(tribe = TraitSource(catalog = "ghost-wolves")) }
        assertEquals(1,rules(c.state).creationReport.renown.used)
        c = edits.change(c) { it.copy(tribe = TraitSource(catalog = "predator-kings")) }
        assertEquals(mapOf("glory" to 1),c.state.renown.filterValues { it>0 })
        assertEquals(2,c.state.merits.first { it.source.catalog=="totem" }.rating)
        assertEquals(c.state,c.state.applyingCreationGrants(catalog))
        assertTrue(c.state.paidDots.isEmpty()); assertTrue(c.state.renownFacetCredits.isEmpty())
        assertTrue(c.state.changeLog.all { it.duringCreation==true && it.experiences==0 && !it.xpMode })
    }
    @Test fun prioritiesSwapAndIncreasingTraitsCannotOverspend() {
        var c = codec.character(guidedForsakenState())
        c = edits.priority(c,0,TraitCategory.Mental,false)
        c = edits.priority(c,1,TraitCategory.Physical,false)
        c = edits.priority(c,0,TraitCategory.Physical,false)
        assertEquals(mapOf("mental" to 1,"physical" to 0),c.state.creation!!.attributePriorities)
        c = edits.change(c) { it.copy(attributes = it.attributes.map { a -> if(a.attribute=="strength") a.copy(rating=5) else a }) }
        assertEquals(2,rules(c.state).creationMaximum("attribute:stamina",5))
        assertSame(c,edits.change(c) { it.copy(attributes = it.attributes.map { a -> if(a.attribute=="stamina") a.copy(rating=3) else a }) })
        c = edits.specialty(c,"brawl",-1,"","Grappling")
        c = edits.specialty(c,"athletics",-1,"","Running")
        c = edits.specialty(c,"survival",-1,"","Tracking")
        assertSame(c,edits.specialty(c,"stealth",-1,"","Hiding"))
        assertSame(c,edits.change(c) { it.copy(extraMoonGifts = listOf(OwnedMoonGift(TraitSource(catalog="full-moon")))) })
    }
    @Test fun meritDotsCoverPrimalUrgeAndRitesAndTotemGrantsIgnorePrerequisites() {
        var state=rahu().copy(primalUrge=2,rites=listOf(OwnedRite(TraitSource(custom="My rite"),customRating=3)))
        assertEquals(6,rules(state).creationReport.merits.used)
        assertEquals(2,rules(state).creationMaximum("primalUrge:primalUrge",10))
        assertNotNull(rules(state).creationReason(PendingCreationTrait.Rite(5)))
        val mortal=catalog.all(CatalogKind.merits).first { it.text("category")=="supernatural" }
        assertNotNull(rules(state).creationReason(PendingCreationTrait.Merit(mortal,1)))
        var c=edits.change(codec.character(state)) { it.copy(totem=Totem(advantages=listOf(TotemAdvantage(TotemKind.merit,"fleet-of-foot",dots=2)))) }
        val row=c.state.merits.first { it.source.catalog=="fleet-of-foot" }
        assertEquals(0,row.rating); assertTrue(rules(c.state).creationReport.isWithinLimits)
        c=edits.change(c) { it.copy(totem=Totem()) }
        assertFalse(c.state.merits.any { it.id==row.id })
    }
    @Test fun finishAwardsOnceAndLeaveKeepsUnfinishedTraitsWithoutAnAward() {
        var c=codec.character(rahu().applyingCreationGrants(catalog))
        c=edits.freeSkill(c,"brawl")
        val unfinished=rules(c.state).creationSteps.filter { it.status!=CreationStep.Status.done }
        assertTrue(unfinished.isNotEmpty()); assertTrue(rules(c.state).creationReport.isWithinLimits)
        val finished=edits.finishCreation(c,5)
        assertNull(finished.state.creation); assertTrue(finished.state.xpMode); assertEquals(5,finished.state.experiences)
        assertSame(finished,edits.finishCreation(finished,5))
        val raised=edits.renown(finished,Renown.honor,1)
        assertEquals(2,rules(raised.state).experiencesAvailable); assertEquals(1,raised.state.renownFacetCredits["honor"])
        val left=edits.leaveCreation(c)
        assertEquals(c.state.copy(creation=null),left.state); assertFalse(left.state.xpMode)
        val invalid=codec.character(c.state.copy(harmony=6))
        assertSame(invalid,edits.finishCreation(invalid,5))
    }
    @Test fun aFullyAllocatedCharacterCompletesAllSevenStepsAndSurvivesReopening() {
        val attributes=mapOf("intelligence" to 3,"wits" to 2,"resolve" to 2,"strength" to 3,"dexterity" to 2,
            "stamina" to 3,"presence" to 2,"manipulation" to 2,"composure" to 2)
        val skills=mapOf("brawl" to 3,"athletics" to 4,"stealth" to 3,"survival" to 2,"academics" to 3,
            "investigation" to 2,"medicine" to 2,"animal-ken" to 2,"empathy" to 2)
        val specialties=mapOf("brawl" to listOf("Grappling"),"athletics" to listOf("Running"),"survival" to listOf("Tracking"))
        val start=rahu().applyingCreationGrants(catalog).withFreeSkill("brawl")
        val full=start.copy(concept="Pack guardian",aspirations=listOf(Aspiration("Protect the pack"),Aspiration("Find the spirit"),Aspiration("Make peace")),
            blood=TraitSource(catalog="challenger"),bone=TraitSource(custom="Loyal"),fleshTouchstone="The pack",spiritTouchstone="The river",
            kuruthTriggerSet=TraitSource(custom="Threats to the pack"),renown=mapOf("purity" to 1,"glory" to 2),
            creation=start.creation!!.copy(attributePriorities=mapOf("physical" to 0,"mental" to 1,"social" to 2),
                skillPriorities=mapOf("physical" to 0,"mental" to 1,"social" to 2)),
            attributes=start.attributes.map { it.copy(rating=attributes.getValue(it.attribute)) },
            skills=start.skills.map { it.copy(rating=skills[it.skill] ?: 0,specialties=specialties[it.skill].orEmpty()) },
            facets=listOf(facet("rage-berserkers-might"),facet("dominance-snarl-of-the-predator"),facet("hunting-cow-the-prey")),
            rites=listOf(OwnedRite(TraitSource(custom="Pack welcome"),customRating=2)),
            merits=start.merits+listOf(Merit(TraitSource(custom="Contacts"),rating=5),Merit(TraitSource(custom="Resources"),rating=5)))
        val directory=Files.createTempDirectory("forsaken-complete").toFile()
        try {
            val store=forsakenStore(directory)
            val opened=store.importCharacter(store.prepareImport(codec.encode(codec.character(full)).toByteArray()))
            assertTrue(rules(opened.saved.state).creationReport.isWithinLimits)
            assertEquals(List(7) { CreationStep.Status.done },rules(opened.saved.state).creationSteps.map { it.status })
            val finished=store.persist(opened,edits.finishCreation(opened.saved,0))
            val reopened=forsakenStore(directory).open(finished.saved.id).saved
            assertNull(reopened.state.creation);assertTrue(reopened.state.xpMode)
            assertEquals(full.facets,reopened.state.facets);assertEquals(full.skills,reopened.state.skills)
        } finally { directory.deleteRecursively() }
    }
}
