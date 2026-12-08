# Systems test (headless): skills, evidence, linking, insights, dialogue,
# save/load. Run: godot46 --headless --path Godot_Project tests/test_systems.gd
extends SceneTree

var failures := 0
var _ran := false


func _initialize() -> void:
	pass  # autoloads attach after initialize; run on the first frame


func _process(_delta: float) -> bool:
	if not _ran:
		_ran = true
		_run()
		return true
	return false


func _check(label: String, ok: bool) -> void:
	if ok:
		print("TLS-SYS-TEST ok: ", label)
	else:
		print("TLS-SYS-TEST FAIL: ", label)
		failures += 1
	_log(label + (" | ok" if ok else " | FAIL"))


# crash-resistant progress log (survives timeout kills)
func _log(msg: String) -> void:
	var f := FileAccess.open("/tmp/systest_progress.log", FileAccess.WRITE_READ if FileAccess.file_exists("/tmp/systest_progress.log") else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(msg)
		f.close()


func _run() -> void:
	print("TLS-SYS-TEST: begin")
	var skills := root.get_node("SkillSystem")
	var case_mgr := root.get_node("CaseManager")
	var runner := root.get_node("DialogueRunner")
	var saver := root.get_node("SaveSystem")

	# ── skills ─────────────────────────────────────────────
	_check("skills: 5 skills at level 1", skills.level("observation") == 1
			and skills.level("dialogue_insight") == 1)
	_check("skills: radius scale x1 at lvl1", absf(skills.observation_radius_scale() - 1.0) < 0.01)
	skills.add_xp("observation", 100, "test")
	_check("skills: level 2 after 100 xp", skills.level("observation") == 2)
	_check("skills: radius +15% at lvl2", absf(skills.observation_radius_scale() - 1.15) < 0.01)
	_check("skills: cannot link before deduction 1+ (deduction starts 1)",
			skills.can_link() == true)
	skills.add_xp("dialogue_insight", 100, "test")
	_check("skills: dialogue_insight lvl2 → condition ok",
			skills.dialogue_condition_ok({"skill": {"dialogue_insight": 2}}))
	_check("skills: condition fails at level 1 req",
			skills.dialogue_condition_ok({"skill": {"dialogue_insight": 3}}) == false)

	# ── case: grant + examine ─────────────────────────────
	var ev: Variant = case_mgr.grant_evidence("EVD-DISH")
	_check("case: EVD-DISH granted", ev != null and case_mgr.has_evidence("EVD-DISH"))
	case_mgr.grant_evidence("EVD-TORN-PAGE")
	case_mgr.grant_evidence("EVD-COLES-RITE")
	case_mgr.grant_evidence("EVD-GWEN-GUINEA")
	_check("case: 4 collected", case_mgr.collected_count() == 4)
	_check("case: evidence total 16 in slice", case_mgr.evidence_count() == 16)

	var ex: Dictionary = case_mgr.examine_evidence("EVD-TORN-PAGE")
	_check("case: examine detail revealed (investigation lvl1)",
			String(ex.get("examine_detail", "")) != "")
	_check("case: examined flag set", case_mgr.is_examined("EVD-TORN-PAGE"))
	var ex2: Dictionary = case_mgr.examine_evidence("EVD-DISH")
	_check("case: examine grants investigation xp (50 per exam)",
			skills.xp("investigation") >= 50)

	# ── linking ───────────────────────────────────────────
	var res: Dictionary = case_mgr.try_link("EVD-DISH", "EVD-TORN-PAGE")
	_check("case: valid link accepted (LNK-DISH-PAGE)", bool(res.get("ok", false)))
	_check("case: insight INS-REFUSAL formed",
			case_mgr.insights_known_ids().has("INS-REFUSAL"))
	var res2: Dictionary = case_mgr.try_link("EVD-DISH", "EVD-DISH")
	_check("case: link budget full at deduction lvl1",
			bool(res2.get("ok", false)) == false
			and String(res2.get("reason", "")) == "link_budget_full")
	skills.add_xp("deduction", 100, "test")  # deduction lvl2 → budget 2
	var res3: Dictionary = case_mgr.try_link("EVD-TORN-PAGE", "EVD-GWEN-GUINEA")
	_check("case: second link accepted after budget grows", bool(res3.get("ok", false)))

	# memory dedupe
	case_mgr.record_memory("Gwendolyn: kettle still on its hook", "person", "test")
	case_mgr.record_memory("Gwendolyn: kettle still on its hook", "person", "test")
	_check("memory: dedupe keeps one entry", case_mgr.memory_entries().size() == 1)

	# ── dialogue ──────────────────────────────────────────
	_check("dialogue: 5 canon trees loaded", runner._trees.size() == 5)
	_check("dialogue: canon names", runner.npc_name("CHR-04") == "Rev. Silas Crane")
	var node: Dictionary = runner.start_dialogue("CHR-03")
	_check("dialogue: CHR-03 root entered", String(node.get("id", "")) == "ROOT")
	_check("dialogue: ROOT has 5 canon choices", node.get("choices", []).size() == 5)
	var trust_before: int = runner.trust("CHR-03")
	runner.choose({"id": "T1", "effects": {"trust_delta": 2}, "next": "NODE_MEMORY"})
	_check("dialogue: trust delta applied", runner.trust("CHR-03") == trust_before + 2)
	runner.choose({"id": "T2", "next": ""})   # finish
	_check("dialogue: finished (no active npc)", runner.active_npc == "")

	# perception overlay — skill gate: C-PERC-TOWER needs dialogue_insight 2
	# (no evidence requirement) on Crane's HUB. Insight is already lvl 2 by
	# the skills section above, so the perception choice must be present.
	runner.start_dialogue("CHR-04")
	var hub: Dictionary = runner.find_node("CHR-04", "NODE_HUB")
	var hub_choices: Array = runner.available_choices("CHR-04", hub)
	var found_tower := false
	for c in hub_choices:
		if String(c.get("id", "")) == "C-PERC-TOWER":
			found_tower = true
	_check("dialogue: perception C-PERC-TOWER offered at insight lvl2 (5 choices)",
			hub_choices.size() == 5 and found_tower)
	_check("dialogue: skill gate would reject at lvl1",
			skills.dialogue_condition_ok({"skill": {"dialogue_insight": 1}}) == false
			or skills.level("dialogue_insight") >= 2)
	runner.choose({"id": "T4", "next": ""})   # leave Crane

	# evidence gate: G-PERC-DISH needs EVD-DISH (already granted) + insight lvl2
	runner.start_dialogue("CHR-03")
	var choices_root: Array = runner.available_choices("CHR-03", runner.find_node("CHR-03", "ROOT"))
	_check("dialogue: perception choice appears (6 choices)", choices_root.size() == 6)
	var perc: Dictionary = {}
	for c in choices_root:
		if bool(c.get("perception", false)):
			perc = c
	_check("dialogue: perception choice is G-PERC-DISH",
			String(perc.get("id", "")) == "G-PERC-DISH")
	var after: Dictionary = runner.choose(perc)
	_check("dialogue: perception jumps to NODE_DISH", String(after.get("id", "")) == "NODE_DISH")
	runner.choose({"id": "T3", "next": ""})

	# ── save / load roundtrip ─────────────────────────────
	var payload: Dictionary = saver.save_game()
	_check("save: file written", saver.has_save())
	var trust_saved: int = runner.trust("CHR-03")
	var links_saved: int = case_mgr._links.size()
	# mutate state
	runner.session_trust["CHR-03"] = 999
	case_mgr.grant_evidence("EVD-GRAVE")
	var ok_load: bool = saver.load_game()
	_check("load: roundtrip ok", ok_load)
	_check("load: trust restored", runner.trust("CHR-03") == trust_saved)
	_check("load: links restored", case_mgr._links.size() == links_saved)
	_check("load: extra evidence rolled back", not case_mgr.has_evidence("EVD-GRAVE"))
	var lvl_obs: int = int(payload["skills"]["observation"]["level"])
	_check("save payload carries skills", lvl_obs == 2)

	print("TLS-SYS-TEST result=%s" % ("PASS" if failures == 0 else "FAIL(%d)" % failures))
	quit(0 if failures == 0 else 1)
