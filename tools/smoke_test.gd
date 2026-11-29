extends SceneTree
## Automated checks for Milestone 1.
## Run:  godot --headless --path . -s tools/smoke_test.gd
## Exit code 0 = all passed. Uses user://test_* files, never the real save.

var failures := 0
const TMP := "user://test_content.json"
const SAVE_TMP := "user://test_progress.json"


func check(condition: bool, name: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", name])
	if not condition:
		failures += 1


func write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _initialize() -> void:
	_test_loader()
	_test_review_gate()
	_test_save()
	_test_home_data()
	await _test_character()
	_test_handwashing_data()
	_test_gate_and_links()
	await _test_brushing()
	await _test_sequence_game()
	await _test_brush_game()
	await _test_sort_game()
	await _test_plate_game()
	await _test_tidy_game()
	_test_every_game_can_earn_three_stars()
	await _test_journal()
	_test_gentle_transitions()
	await _test_listen_gate()
	_test_narration()
	await _test_hover_priority()
	await _test_why_screen()
	_test_narration_script()
	await _test_pictures()
	await _test_title_greeting()
	await _test_screens()
	print("\n%s (%d failure%s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures, "" if failures == 1 else "s"])
	quit(1 if failures > 0 else 0)


func _test_loader() -> void:
	var missing := ContentLoader.load_items("user://nope.json", "x", ["id"])
	check(missing.items.is_empty() and missing.errors.size() == 1, "loader: missing file gives error, no crash")

	write_text(TMP, "{ this is not json")
	var bad := ContentLoader.load_items(TMP, "x", ["id"])
	check(bad.items.is_empty() and bad.errors.size() == 1, "loader: malformed JSON gives error, no crash")

	write_text(TMP, '{"x": "not an array"}')
	check(not ContentLoader.load_items(TMP, "x", ["id"]).errors.is_empty(), "loader: wrong shape gives error")

	write_text(TMP, '{"x": [{"id":"a","t":"ok"}, {"t":"no id"}, {"id":"a","t":"dup"}, 5, {"id":"b","t":""}]}')
	var mixed := ContentLoader.load_items(TMP, "x", ["id", "t"])
	check(mixed.items.size() == 1 and mixed.items[0].id == "a", "loader: keeps good entry, skips missing/dup/non-object/empty")
	check(mixed.errors.size() == 4, "loader: reports each skipped entry (%d)" % mixed.errors.size())

	var real_a := ContentLoader.load_items("res://data/content/activities.json", "activities", ["id", "title", "mechanic"])
	var real_q := ContentLoader.load_items("res://data/content/questions.json", "questions", ["id", "question", "answers"])
	var real_p := ContentLoader.load_items("res://data/content/parent_info.json", "sections", ["id", "heading", "body"])
	check(real_a.errors.is_empty() and real_a.items.size() == 5, "real data: 5 activities load cleanly")
	check(real_q.errors.is_empty() and real_q.items.size() == 26, "real data: 20 knowledge-base and 6 hand-written questions load cleanly")
	var real_s := ContentLoader.load_items("res://data/content/sources.json", "sources", ["id", "organisation", "title", "url"])
	check(real_s.errors.is_empty() and real_s.items.size() == 19, "real data: 19 sources load cleanly")
	var real_r := ContentLoader.load_items("res://data/content/regions.json", "regions", ["id", "name"])
	check(real_r.errors.is_empty() and real_r.items.size() == 2, "real data: regions (GB, IN) load cleanly")
	var cross := ContentLoader.cross_problems(real_q.items, real_s.items, real_a.items)
	check(cross.is_empty(), "real data: every source, related-question and activity link points at something real %s" % [cross])

	var answers_ok := true
	var no_numerals := true
	var all_uk := true
	var digits := RegEx.create_from_string("\\d")
	for q in real_q.items:
		var found := false
		for answer in q.answers:
			if answer.age_band == "4-6" and String(answer.short_answer).strip_edges() != "":
				found = true
				if digits.search(answer.short_answer) != null:
					no_numerals = false
		if not found:
			answers_ok = false
		if not ContentLoader.applies_to_region(q, "GB"):
			all_uk = false
	check(answers_ok, "real data: every question has a child answer for ages 4-6")
	check(no_numerals, "real data: no child answer contains numerals (figures live in the grown-ups note)")
	check(all_uk, "real data: every imported question applies to GB")
	var draft_only := true
	for q in real_q.items:
		if ContentLoader.status_of(q) == "approved" and not ContentLoader.review_problems(q).is_empty():
			draft_only = false
	check(draft_only, "real data: nothing is approved without a complete, current review record")
	check(real_p.errors.is_empty() and real_p.items.size() == 4, "real data: parent info loads cleanly")


func _test_review_gate() -> void:
	var good := {"id": "q", "question": "Why?", "sensitivity": "health", "review": {"status": "approved", "reviewer": "R", "review_date": "2026-11-08", "version": 1, "sources": ["WHO"]}}
	good.review.reviewed_hash = ContentLoader.content_hash(good)
	check(ContentLoader.is_publishable(good, false), "gate: complete approved item is published")

	var no_sources: Dictionary = good.duplicate(true)
	no_sources.review.sources = []
	check(not ContentLoader.is_publishable(no_sources, false), "gate: approved health item without sources is blocked")

	var no_reviewer: Dictionary = good.duplicate(true)
	no_reviewer.review.reviewer = ""
	check(not ContentLoader.is_publishable(no_reviewer, false), "gate: approved without reviewer is blocked")

	var general_ok := {"id": "g", "title": "T", "review": {"status": "approved", "reviewer": "R", "review_date": "2026-11-08", "version": 1, "sources": []}}
	general_ok.review.reviewed_hash = ContentLoader.content_hash(general_ok)
	check(ContentLoader.is_publishable(general_ok, false), "gate: general item needs no sources")

	# Editing approved wording voids the approval until it is reviewed again.
	var edited: Dictionary = good.duplicate(true)
	edited.question = "Why not?"
	check(not ContentLoader.is_publishable(edited, false), "gate: wording changed after approval is blocked")
	check("content changed since it was reviewed" in ContentLoader.review_problems(edited), "gate: says why it was blocked")
	var unstamped: Dictionary = good.duplicate(true)
	unstamped.review.reviewed_hash = ""
	check(not ContentLoader.is_publishable(unstamped, false), "gate: approved item with no reviewed_hash is blocked")

	# Several reviewers: every required role must have signed off.
	var multi := {"id": "m", "question": "Q", "sensitivity": "health", "review": {
		"status": "approved", "version": 1, "sources": ["S1"],
		"required_roles": ["dental", "paediatric_public_health"],
		"records": [{"role": "dental", "reviewer": "A", "date": "2026-11-08", "decision": "approved"}],
	}}
	multi.review.reviewed_hash = ContentLoader.content_hash(multi)
	check(not ContentLoader.is_publishable(multi, false), "gate: blocked while one required role has not approved")
	multi.review.records.append({"role": "paediatric_public_health", "reviewer": "B", "date": "2026-11-09", "decision": "approved"})
	check(ContentLoader.is_publishable(multi, false), "gate: published once every required role has approved")
	multi.review.records[1].decision = "needs_changes"
	check(not ContentLoader.is_publishable(multi, false), "gate: a role that asked for changes does not count as approval")
	multi.review.records[1] = {"role": "paediatric_public_health", "reviewer": "", "date": "2026-11-09", "decision": "approved"}
	check(not ContentLoader.is_publishable(multi, false), "gate: an approval with no reviewer name does not count")

	# Review dates are reported, but never hide content by themselves.
	var due := {"id": "d", "review": {"status": "approved", "next_review_date": "2026-01-01"}}
	check(not ContentLoader.due_problems(due, "2026-11-08").is_empty(), "dates: overdue review is reported")
	check(ContentLoader.due_problems(due, "2025-12-31").is_empty(), "dates: not yet due is fine")

	# Regions: untagged content applies everywhere; tagged content only where listed.
	check(ContentLoader.applies_to_region({"id": "x"}, "IN"), "region: untagged item applies everywhere")
	check(ContentLoader.applies_to_region({"applies_to": ["GB"]}, "GB"), "region: tagged item shows in its region")
	check(not ContentLoader.applies_to_region({"applies_to": ["GB"]}, "IN"), "region: tagged item hidden elsewhere")

	var draft := {"id": "d", "review": {"status": "draft"}}
	check(not ContentLoader.is_publishable(draft, false), "gate: draft hidden in release mode")
	check(ContentLoader.is_publishable(draft, true), "gate: draft visible in development mode")
	var retired := {"id": "r", "review": {"status": "retired"}}
	check(not ContentLoader.is_publishable(retired, true), "gate: retired always hidden")
	check(not ContentLoader.is_publishable({"id": "x"}, true), "gate: item with no review block is hidden")


func _test_save() -> void:
	var script: GDScript = load("res://scripts/core/save_store.gd")
	for suffix in ["", ".tmp", ".corrupt"]:
		DirAccess.remove_absolute(SAVE_TMP + suffix)

	var store: Node = script.new()
	store.save_path = SAVE_TMP
	store.load_progress()
	check(store.total_stars() == 0, "save: fresh start has no progress")
	check(store.complete_activity("wash_hands", 2), "save: complete_activity writes file")
	store.complete_activity("wash_hands", 1)
	check(store.stars_for("wash_hands") == 2, "save: stars never go down")
	store.complete_activity("brush_teeth", 99)
	check(store.stars_for("brush_teeth") == store.MAX_STARS_PER_ACTIVITY, "save: stars are capped")

	var reloaded: Node = script.new()
	reloaded.save_path = SAVE_TMP
	reloaded.load_progress()
	check(reloaded.is_completed("wash_hands") and reloaded.total_stars() == 5, "save: progress survives reload")

	write_text(SAVE_TMP, "garbage{{")
	var damaged: Node = script.new()
	damaged.save_path = SAVE_TMP
	damaged.load_progress()
	check(damaged.total_stars() == 0 and damaged.last_load_problem != "", "save: corrupt file is discarded, no crash")
	check(FileAccess.file_exists(SAVE_TMP + ".corrupt"), "save: corrupt file is kept as .corrupt")
	check(damaged.complete_activity("sort_waste", 1), "save: can save again after corruption")

	write_text(SAVE_TMP, '{"completed": {"a": "x", "b": 2, "c": -4}}')
	var odd: Node = script.new()
	odd.save_path = SAVE_TMP
	odd.load_progress()
	check(odd.total_stars() == 2 and not odd.is_completed("a"), "save: bad values ignored, negatives clamped")

	# Settings: default off, persisted, kept alongside progress, bad values ignored.
	for suffix in ["", ".tmp", ".corrupt"]:
		DirAccess.remove_absolute(SAVE_TMP + suffix)
	var prefs: Node = script.new()
	prefs.save_path = SAVE_TMP
	prefs.load_progress()
	check(not prefs.reduced_motion, "settings: reduce motion defaults to off")
	check(prefs.set_reduced_motion(true), "settings: reduce motion saves")
	prefs.complete_activity("wash_hands", 2)
	var prefs2: Node = script.new()
	prefs2.save_path = SAVE_TMP
	prefs2.load_progress()
	check(prefs2.reduced_motion and prefs2.stars_for("wash_hands") == 2, "settings: reduce motion survives reload alongside progress")
	write_text(SAVE_TMP, '{"completed": {"a": 1}, "settings": {"reduced_motion": "yes"}}')
	var prefs3: Node = script.new()
	prefs3.save_path = SAVE_TMP
	prefs3.load_progress()
	check(not prefs3.reduced_motion and prefs3.is_completed("a"), "settings: malformed value ignored, progress kept")
	write_text(SAVE_TMP, '{"completed": {"a": 1}}')
	var prefs4: Node = script.new()
	prefs4.save_path = SAVE_TMP
	prefs4.load_progress()
	check(not prefs4.reduced_motion, "settings: a save from before settings existed still loads")

	for suffix in ["", ".tmp", ".corrupt"]:
		DirAccess.remove_absolute(SAVE_TMP + suffix)
	DirAccess.remove_absolute(TMP)
	for n in [prefs, prefs2, prefs3, prefs4]:
		n.free()
	for n in [store, reloaded, damaged, odd]:
		n.free()


func _test_home_data() -> void:
	var activities := ContentLoader.load_items("res://data/content/activities.json", "activities", ["id"])
	var activity_ids := []
	for a in activities.items:
		activity_ids.append(a.id)
	var spot_ids := []
	for spot in HomeStage.HOTSPOTS:
		spot_ids.append(spot.id)
	var every_activity_has_spot := true
	for id in activity_ids:
		if not spot_ids.has(id):
			every_activity_has_spot = false
	var every_spot_has_activity := true
	for id in spot_ids:
		if not activity_ids.has(id):
			every_spot_has_activity = false
	check(every_activity_has_spot, "home: every activity has a tappable object")
	check(every_spot_has_activity, "home: every tappable object maps to a real activity")
	var overlap := false
	for i in HomeStage.HOTSPOTS.size():
		for j in range(i + 1, HomeStage.HOTSPOTS.size()):
			if (HomeStage.HOTSPOTS[i].rect as Rect2).intersects(HomeStage.HOTSPOTS[j].rect):
				overlap = true
	check(not overlap, "home: tappable objects do not overlap")
	for spot in HomeStage.HOTSPOTS:
		var rect: Rect2 = spot.rect
		check(rect.size.x >= 120.0 and rect.size.y >= 100.0, "home: '%s' touch target is large enough" % spot.id)
	var store := root.get_node("ContentStore")
	store.set_region("GB")
	check(store.questions.size() == 26, "store: 26 questions are served for GB")
	check(store.questions_for_activity("wash_hands").size() == 5, "store: Wash Your Hands has 5 linked questions")
	check(store.questions_for_activity("brush_teeth").size() == 3, "store: Brush Your Teeth has 3 linked questions")
	check(store.questions_for_activity("eat_vegetables").size() == 3, "store: Eat Your Vegetables has 3 linked questions")
	check(store.questions_for_activity("clean_room").size() == 3, "store: Clean Your Room has 3 linked questions")
	var first: Dictionary = store.get_question("Q-HYGIENE-001")
	check(store.answer_for(first).get("short_answer", "") != "", "store: answer_for returns the 4-6 answer")
	check(store.answer_for({"answers": [{"age_band": "7-8", "short_answer": "x"}]}).is_empty(), "store: no answer for a band that has none")
	check(store.sources_for(first).size() == 2, "store: question cites its 2 registered sources")
	store.set_region("IN")
	check(store.questions.is_empty(), "store: nothing is served for IN until India content exists")
	check(store.get_activity("clean_room").is_empty() == false, "store: activities without a region tag still load for IN")
	check(store.get_activity("brush_teeth").is_empty(), "store: Brush Your Teeth is UK-only until it has India sources")
	check(store.get_activity("wash_hands").is_empty(), "store: Wash Your Hands is UK-only until it has India sources")
	store.set_region("GB")
	check(store.questions.size() == 26, "store: switching back to GB restores the questions")
	var lines := ContentLoader.load_items("res://data/content/dialogue.json", "lines", ["id", "text"])
	check(lines.errors.is_empty() and lines.items.size() == 16, "real data: dialogue loads cleanly")


func _test_character() -> void:
	var slot := CharacterSlot.new()
	slot.size = Vector2(300, 445)  # sized before entering the tree, like the home scene does
	root.add_child(slot)
	await process_frame
	var c: YuktiCharacter = slot.character
	check(c.position.is_equal_approx(Vector2(150, 441)), "character: fits the slot when sized before entering the tree")
	var all_expressions_ok := true
	for expression_name in YuktiCharacter.EXPRESSIONS:
		c.set_expression(expression_name)
		await process_frame
		if c.get_expression() != expression_name:
			all_expressions_ok = false
	check(all_expressions_ok, "character: all %d expressions can be set and drawn" % YuktiCharacter.EXPRESSIONS.size())
	var all_poses_ok := true
	for pose_name in YuktiCharacter.POSES:
		c.set_pose(pose_name)
		await process_frame
		if c.get_pose() != pose_name:
			all_poses_ok = false
	check(all_poses_ok, "character: all %d poses can be set and drawn" % YuktiCharacter.POSES.size())
	c.animated = false
	c.show_state("celebrate", "excited")
	await process_frame
	check(c.get_pose() == "celebrate", "character: reduced-motion mode still changes pose")
	c.set_pose("no_such_pose")
	check(c.get_pose() == "idle", "character: unknown pose falls back to idle")
	c.set_expression("no_such_expression")
	check(c.get_expression() == "happy", "character: unknown expression falls back to happy")
	_test_moods_and_motion(c)
	slot.queue_free()

	var bubble := SpeechBubble.new("Hello!", 400.0, SpeechBubble.Tail.LEFT)
	root.add_child(bubble)
	await process_frame
	check(bubble.get_combined_minimum_size().x > 0.0 and bubble.get_combined_minimum_size().y > 0.0, "bubble: sizes itself to its text")
	bubble.queue_free()
	await process_frame


func _test_moods_and_motion(c: YuktiCharacter) -> void:
	var moods_ok := true
	for mood_name in YuktiCharacter.MOODS:
		var pair: Array = YuktiCharacter.MOODS[mood_name]
		if not YuktiCharacter.POSES.has(pair[0]) or not YuktiCharacter.EXPRESSIONS.has(pair[1]):
			moods_ok = false
	check(moods_ok, "moods: every mood names a real pose and expression")
	c.animated = true
	c.show_mood("thinking")
	check(c.get_pose() == "think" and c.get_expression() == "thinking", "moods: 'thinking' = Think pose + Thinking face")
	c.show_mood("done")
	check(c.get_pose() == "celebrate" and c.get_expression() == "proud", "moods: 'done' = Celebrate pose + Proud face")
	c.show_mood("no_such_mood")
	check(c.get_pose() == "idle" and c.get_expression() == "happy", "moods: unknown mood falls back to resting")
	var hand_kinds_ok := true
	for pose_name in YuktiCharacter.POSES:
		for key in ["rhand", "lhand"]:
			if (YuktiCharacter.POSES[pose_name] as Dictionary).get(key, "relaxed") not in ["relaxed", "open", "point", "fist", "namaste"]:
				hand_kinds_ok = false
	check(hand_kinds_ok, "poses: every hand style is one of relaxed/open/point/fist/namaste")

	# Yukti is right-handed: facing us, her right hand is on the screen's left,
	# so waving, pointing and thinking raise the LEFT-side arm (negative x).
	for pose_name in ["wave", "point", "think"]:
		c.set_pose(pose_name)
		var raised: Vector2 = c._goal["lh"]
		var resting: Vector2 = c._goal["rh"]
		check(raised.x < 0.0 and raised.y < -250.0 and resting.y > -200.0, "right-handed: '%s' uses her right hand (screen left)" % pose_name)
	c.set_pose("namaste")
	var gap := ((c._goal["rh"] as Vector2) - (c._goal["lh"] as Vector2)).length()
	check(gap < 30.0, "namaste: the two hands meet in the middle")
	c.show_mood("namaste")
	check(c.get_pose() == "namaste", "moods: 'namaste' is available")

	# Eye tracking: look at a point far to the right, then far to the left.
	c.show_mood("resting")
	c.gaze_target = c.to_global(Vector2(600, -336))
	for i in 40:
		c._update_gaze(0.05)
	check(c.get_gaze().x > 0.8, "gaze: looks toward a target on the right")
	c.gaze_target = c.to_global(Vector2(-600, -336))
	for i in 40:
		c._update_gaze(0.05)
	check(c.get_gaze().x < -0.8, "gaze: looks toward a target on the left")
	c.gaze_target = null

	# Fidgets play while idle, stop when the pose changes, and never run in reduced motion.
	c.show_mood("resting")
	c.play_idle("tilt")
	check(c.is_idle_playing(), "idle: a fidget starts while standing")
	c.set_pose("celebrate")
	check(not c.is_idle_playing(), "idle: changing pose cancels the fidget")
	c.play_idle("tilt")
	check(not c.is_idle_playing(), "idle: no fidgets while celebrating")
	c.show_mood("resting")
	c.gaze_target = c.to_global(Vector2(600, -336))
	for i in 20:
		c._update_gaze(0.05)
	c.animated = false
	check(c.get_gaze() == Vector2.ZERO, "reduced motion: eyes stop following and centre")
	c.play_idle("look")
	check(not c.is_idle_playing(), "reduced motion: no fidgets")
	c.set_pose("point")
	c.show_mood("done")
	check(c.get_pose() == "celebrate", "reduced motion: poses still change (snap)")
	c.gaze_target = null
	c.animated = true


func _test_handwashing_data() -> void:
	var loaded := ContentLoader.load_items("res://data/content/activities.json", "activities", ["id", "title", "mechanic"])
	var activity := {}
	for a in loaded.items:
		if a.id == "wash_hands":
			activity = a
	check(not activity.is_empty(), "handwashing: the activity exists")
	var steps: Array = activity.get("steps", [])
	check(steps.size() == 10, "handwashing: 10 steps")
	var ids := {}
	var all_known := true
	var nhs_covered := {}
	var wording_ok := true
	for step in steps:
		ids[step.id] = true
		if not HandsAnimation.STEP_IDS.has(step.anim):
			all_known = false
		for n in step.get("nhs_step", []):
			nhs_covered[int(n)] = true
		for key in ["id", "label", "text", "say", "anim"]:
			if String(step.get(key, "")).strip_edges() == "":
				wording_ok = false
	check(ids.size() == steps.size(), "handwashing: step ids are unique")
	check(all_known, "handwashing: every step has an animation that exists")
	check(wording_ok, "handwashing: every step has an id, label, text, spoken line and animation")
	var all_nhs := true
	for n in range(1, 12):
		if not nhs_covered.has(n):
			all_nhs = false
	check(all_nhs and nhs_covered.size() == 11, "handwashing: the steps cover all 11 NHS steps exactly")
	check(steps[0].id == "wet" and steps[steps.size() - 1].id == "dry", "handwashing: starts with wetting hands, ends with drying")
	check(ContentLoader.review_problems(activity).is_empty() or ContentLoader.status_of(activity) != "approved", "handwashing: not approved without a complete review")

	# The steps are part of what a reviewer approves: editing one voids the approval.
	var approved := activity.duplicate(true)
	approved.review.status = "approved"
	for role in approved.review.required_roles:
		approved.review.records.append({"role": role, "reviewer": "T", "date": "2026-11-08", "decision": "approved"})
	approved.review.reviewed_hash = ContentLoader.content_hash(approved)
	check(ContentLoader.review_problems(approved).is_empty(), "handwashing: a fully signed-off copy passes the gate")
	approved.steps[0].text = "Something else."
	check(not ContentLoader.review_problems(approved).is_empty(), "handwashing: editing a step voids the approval")

	var anim := HandsAnimation.new()
	anim.show_step("no_such_animation")
	check(anim.step == "ready", "animation: an unknown id falls back to the ready pose")
	anim.animated = false
	check(is_equal_approx(anim._time(), HandsAnimation.STILL_TIME), "animation: reduced motion shows one still frame")
	anim.free()


func _test_brushing() -> void:
	var loaded := ContentLoader.load_items("res://data/content/activities.json", "activities", ["id", "title", "mechanic"])
	var activity := {}
	for a in loaded.items:
		if a.id == "brush_teeth":
			activity = a
	check(not activity.is_empty() and activity.get("animation") == "teeth", "brushing: the activity exists and uses the teeth pictures")
	var steps: Array = activity.get("steps", [])
	check(steps.size() == 7, "brushing: 7 steps")
	var ids := {}
	var all_known := true
	var complete := true
	var has_basis := true
	for step in steps:
		ids[step.id] = true
		if not TeethAnimation.STEP_IDS.has(step.anim):
			all_known = false
		for key in ["id", "label", "text", "say", "anim"]:
			if String(step.get(key, "")).strip_edges() == "":
				complete = false
		if String(step.get("nhs_basis", "")).strip_edges() == "":
			has_basis = false
	check(ids.size() == steps.size(), "brushing: step ids are unique")
	check(all_known and complete, "brushing: every step is complete and has a picture that exists")
	check(has_basis, "brushing: every step records the NHS advice it rests on")
	check(steps[0].id == "paste" and steps[steps.size() - 1].id == "spit", "brushing: starts with toothpaste, ends with spitting")
	var text_all := ""
	for step in steps:
		text_all += " " + String(step.text) + " " + String(step.say)
	var digits := RegEx.create_from_string("\\d")
	check(digits.search(text_all) == null, "brushing: no figures (ppm, minutes as numerals) in what Yukti says")
	check(not "rinse with water" in text_all.replace("Don't rinse with water", ""), "brushing: the only rinse advice is 'don't rinse'")
	var sources := ContentLoader.load_items("res://data/content/sources.json", "sources", ["id", "organisation", "title", "url"])
	var source_urls := {}
	for s in sources.items:
		source_urls[s.id] = s.url
	var cited: Array = activity.review.sources
	check(cited.has("SRC-002") and cited.has("SRC-018") and source_urls.has("SRC-018"), "brushing: cites both NHS pages, and both are in the source register")
	check(String(source_urls.get("SRC-018", "")).begins_with("https://www.nhs.uk/"), "brushing: the added source is an https NHS page")
	check("dental" in activity.review.required_roles, "brushing: needs a dental reviewer before it can be approved")
	check(ContentLoader.status_of(activity) != "approved", "brushing: not approved (draft until a dentist reviews it)")
	check(String(activity.grown_ups_text).contains("ppm"), "brushing: the toothpaste strength is in the grown-ups text, not Yukti's lines")

	# Every picture draws, and an unknown id falls back to the ready scene.
	var holder := Control.new()
	holder.size = Vector2(600, 400)
	root.add_child(holder)
	for id in TeethAnimation.STEP_IDS:
		var picture := TeethAnimation.new()
		picture.size = Vector2(400, 250)
		picture.show_step(id)
		holder.add_child(picture)
		var thumb := TeethAnimation.new()
		thumb.size = Vector2(300, 100)
		thumb.preview = true
		thumb.show_step(id)
		holder.add_child(thumb)
	await process_frame
	await process_frame
	check(holder.get_child_count() == TeethAnimation.STEP_IDS.size() * 2, "brushing: every picture draws, big and small (%d)" % TeethAnimation.STEP_IDS.size())
	holder.queue_free()
	var odd := TeethAnimation.new()
	odd.show_step("no_such_picture")
	check(odd.step == "ready", "brushing: an unknown picture falls back to the ready scene")
	odd.animated = false
	check(is_equal_approx(odd._time(), TeethAnimation.STILL_TIME), "brushing: reduced motion shows one still frame")
	odd.free()


func _test_brush_game() -> void:
	var store := root.get_node("SaveStore")
	var old_path: String = store.save_path
	store.save_path = "user://test_brush_progress.json"
	DirAccess.remove_absolute(store.save_path)
	store.load_progress()
	var content := root.get_node("ContentStore")
	content.set_region("GB")
	var activity: Dictionary = content.get_activity("brush_teeth")
	var sources: Array = content.sources_for(activity)
	check(sources.size() == 2, "brush game: cites its two NHS sources")
	check(content.questions_for_activity("brush_teeth").size() == 3, "brush game: 3 linked Ask Yukti Why questions")

	var script: GDScript = load("res://scripts/activities/sequence_game.gd")
	var game: Control = script.new(activity, sources)
	game.show_seconds = 0.03
	game.finish_delay = 0.05
	game.size = Vector2(1180, 560)
	root.add_child(game)
	await process_frame
	await process_frame
	check(game._stage is TeethAnimation, "brush game: shows the teeth pictures, not the hands")
	check(game._cards.get_child_count() == 3, "brush game: the first round offers three picture cards")
	var steps: Array = activity.steps
	var done := 0
	for i in steps.size():
		if game._correct_card == null:
			break
		game._on_card(steps[i], game._correct_card)
		done += 1
		await create_timer(0.2).timeout
	check(done == steps.size() and game.progress_dots.filled == steps.size(), "brush game: all %d steps can be completed in order" % steps.size())
	await create_timer(0.3).timeout
	check(store.stars_for("brush_teeth") == 1 and game._end_panel != null, "brush game: finishing earns a star and shows the end panel")
	check(WhyUnlocks.is_unlocked("brush_teeth"), "brush game: finishing it unlocks its Ask Yukti Why questions")
	game.queue_free()
	await process_frame

	# The wash game must still use the hands.
	var wash: Dictionary = content.get_activity("wash_hands")
	var wash_game: Control = script.new(wash, content.sources_for(wash))
	wash_game.size = Vector2(1180, 560)
	root.add_child(wash_game)
	await process_frame
	check(wash_game._stage is HandsAnimation, "brush game: the handwashing game still shows hands")
	wash_game.queue_free()
	await process_frame

	store.save_path = old_path
	DirAccess.remove_absolute("user://test_brush_progress.json")
	DirAccess.remove_absolute("user://test_brush_progress.json.tmp")
	store.load_progress()


func _test_gate_and_links() -> void:
	var sources := [{"id": "SRC-001", "url": "https://www.nhs.uk/live-well/best-way-to-wash-your-hands/"}]
	check(ExternalLinks.is_allowed("https://www.nhs.uk/live-well/best-way-to-wash-your-hands/", sources), "links: a registered https source may be opened")
	check(not ExternalLinks.is_allowed("https://example.com/", sources), "links: an unregistered address is refused")
	check(not ExternalLinks.is_allowed("http://www.nhs.uk/live-well/best-way-to-wash-your-hands/", sources), "links: plain http is refused")
	check(not ExternalLinks.open("javascript:alert(1)", sources), "links: other schemes are refused")

	var button := InfoButton.new()
	var opened := [false]
	button.opened.connect(func() -> void: opened[0] = true)
	button._holding = true
	button._process(0.5)
	check(not opened[0], "gate: a short press does not open the grown-ups sheet")
	button._process(InfoButton.HOLD_SECONDS)
	check(opened[0], "gate: holding long enough opens it")
	button.free()


func _test_sequence_game() -> void:
	var store := root.get_node("SaveStore")
	var old_path: String = store.save_path
	store.save_path = "user://test_game_progress.json"
	DirAccess.remove_absolute(store.save_path)
	store.load_progress()
	var content := root.get_node("ContentStore")
	content.set_region("GB")
	var activity: Dictionary = content.get_activity("wash_hands")
	var sources: Array = content.sources_for(activity)
	check(sources.size() == 1 and sources[0].id == "SRC-001", "game: Wash Your Hands cites the NHS source")

	var script: GDScript = load("res://scripts/activities/sequence_game.gd")
	var game: Control = script.new(activity, sources)
	game.show_seconds = 0.03
	game.finish_delay = 0.05
	game.size = Vector2(1180, 560)
	root.add_child(game)
	await process_frame
	await process_frame
	check(game._cards.get_child_count() == 3, "game: the first round offers three cards")

	# A wrong card is never a dead end: it is disabled, nothing is counted against the child.
	var steps: Array = activity.steps
	var wrong_card: Button = null
	var wrong_step := {}
	for card in game._cards.get_children():
		if card != game._correct_card and wrong_card == null:
			wrong_card = card
	for s in steps:
		if s.id != steps[0].id:
			wrong_step = s
			break
	game._on_card(wrong_step, wrong_card)
	check(wrong_card.disabled and not game._locked and game.progress_dots.filled == 0, "game: a wrong card is gently set aside and play continues")
	var wrong_card_2: Button = null
	for card in game._cards.get_children():
		if card != game._correct_card and not (card as Button).disabled:
			wrong_card_2 = card
	if wrong_card_2 != null:
		game._on_card(wrong_step, wrong_card_2)
	check(game._tries == 2 and not game._locked, "game: after two wrong tries the right card gets a hint, still no penalty")

	# Play every step through, always choosing correctly.
	var chosen := 0
	for i in steps.size():
		var cards: Array = game._cards.get_children()
		if cards.size() < 2 or game._correct_card == null:
			break
		game._on_card(steps[i], game._correct_card)
		chosen += 1
		await create_timer(0.2).timeout
	check(chosen == steps.size() and game.progress_dots.filled == steps.size(), "game: all %d steps can be completed in order" % steps.size())
	await create_timer(0.3).timeout
	check(store.stars_for("wash_hands") == 1, "game: finishing earns the first star")
	check(game._end_panel != null, "game: the end panel (Ask Yukti Why? / Play again / All done) appears at the end")
	check(WhyUnlocks.is_unlocked("wash_hands"), "game: finishing it unlocks its Ask Yukti Why questions")
	var texts: Array = []
	for b in game._end_panel.get_children():
		if b is Button:
			texts.append((b as Button).text)
	check(texts == ["Ask Yukti Why?", "Play again", "All done"], "game: the end panel offers exactly Ask Yukti Why?, Play again, All done (%s)" % [texts])

	# Play again: the button asks for a restart; a fresh game starts from step one and keeps the best stars.
	var replay_asked := [false]
	game.replay_requested.connect(func() -> void: replay_asked[0] = true)
	for b in game._end_panel.get_children():
		if b is Button and (b as Button).text == "Play again":
			(b as Button).pressed.emit()
	check(replay_asked[0], "replay: pressing it asks the activity screen to restart")
	var fresh: Control = script.new(activity, sources)
	fresh.size = Vector2(1180, 560)
	root.add_child(fresh)
	await process_frame
	await process_frame
	check(fresh.progress_dots.filled == 0 and fresh._cards.get_child_count() == 3, "replay: a fresh game starts again from the first question")
	fresh.queue_free()
	var bounds: Rect2 = game.get_global_rect()
	var end_rect: Rect2 = game._end_panel.get_global_rect()
	check(end_rect.end.y <= bounds.end.y + 2.0 and end_rect.position.y >= bounds.position.y, "layout: the end panel fits on screen (%s in %s)" % [end_rect, bounds])
	game.queue_free()
	await process_frame

	store.save_path = old_path
	DirAccess.remove_absolute("user://test_game_progress.json")
	DirAccess.remove_absolute("user://test_game_progress.json.tmp")
	store.load_progress()  # back to the real progress; the test never touched it


func _test_narration() -> void:
	var narrator := root.get_node("Narrator")
	var store := root.get_node("SaveStore")
	var heard: Array = []
	narrator.speak_hook = func(text: String, id: String) -> void:
		heard.append([text, id])
	store.read_aloud = true

	narrator.speak("Hello", "line.x")
	check(heard.size() == 1 and heard[0][0] == "Hello" and heard[0][1] == "line.x", "narrator: speaks a line with its id")
	check(narrator.is_speaking(), "narrator: is speaking until the line ends")
	narrator._on_utterance_done(narrator._current_utterance)
	check(not narrator.is_speaking(), "narrator: stops being 'speaking' when the line ends")

	heard.clear()
	narrator.speak_all([{"text": "One", "id": "a"}, {"text": "Two", "id": "b"}, {"text": "  ", "id": "c"}])
	check(heard.size() == 1 and heard[0][0] == "One", "narrator: a list starts with the first line")
	narrator._on_utterance_done(narrator._current_utterance)
	check(heard.size() == 2 and heard[1][0] == "Two", "narrator: then the next line, one after another")
	narrator._on_utterance_done(narrator._current_utterance)
	check(not narrator.is_speaking(), "narrator: blank lines are skipped and the list ends")

	heard.clear()
	narrator.speak("First", "a")
	narrator.speak("Second", "b")
	check(heard.size() == 2 and heard[1][0] == "Second", "narrator: a new line interrupts the old one")
	narrator.replay()
	check(heard.size() == 3 and heard[2][0] == "Second", "narrator: replay says the last thing again")
	narrator.stop()
	check(not narrator.is_speaking(), "narrator: stop silences everything")

	heard.clear()
	store.read_aloud = false
	narrator.speak("Quiet", "q")
	check(heard.is_empty() and not narrator.is_enabled(), "narrator: Read aloud off means silence (text stays on screen)")
	store.read_aloud = true

	# Choosing the voice: a female English voice is preferred (it can sound younger than a male one).
	var windows_voices: Array = [
		{"name": "Microsoft David", "language": "en_US", "id": "david"},
		{"name": "Microsoft Heera", "language": "en_IN", "id": "heera"},
		{"name": "Microsoft Zira", "language": "en_US", "id": "zira"},
		{"name": "Microsoft Mark", "language": "en_US", "id": "mark"},
		{"name": "Microsoft Ravi", "language": "en_IN", "id": "ravi"},
		{"name": "Microsoft Hedda", "language": "de_DE", "id": "hedda"},
	]
	var ranked: Array = narrator.rank_voices(windows_voices)
	check(ranked.size() == 5, "voice: only English voices are considered")
	check(ranked[0].name == "Microsoft Heera", "voice: Heera, the chosen voice, comes first when installed (%s)" % ranked[0].name)
	check(ranked[1].name == "Microsoft Zira" and ranked[ranked.size() - 1].name in ["Microsoft David", "Microsoft Mark", "Microsoft Ravi"], "voice: female voices come first, male voices last")
	var with_british: Array = windows_voices.duplicate()
	with_british.append({"name": "Microsoft Hazel", "language": "en_GB", "id": "hazel"})
	check(narrator.rank_voices(with_british)[0].name == "Microsoft Heera", "voice: Heera still wins over a British voice")
	var no_heera: Array = []
	for v in with_british:
		if v.name != "Microsoft Heera":
			no_heera.append(v)
	check(narrator.rank_voices(no_heera)[0].name == "Microsoft Hazel", "voice: without Heera a British female voice is preferred")
	check(narrator.choose_voice(ranked, "Microsoft Zira").name == "Microsoft Zira", "voice: the grown-up's saved choice wins")
	check(narrator.choose_voice(ranked, "Not On This Phone").name == "Microsoft Heera", "voice: an unknown saved choice falls back to the best voice")
	check(narrator.choose_voice([], "").is_empty(), "voice: no voices at all is handled")
	check(narrator.pitch() > 1.2, "voice: the default pitch is raised so it sounds younger")

	# If the engine cancels a line we did not stop, say it again once instead of losing it.
	heard.clear()
	narrator.speak_hook = func(text: String, id: String) -> void:
		heard.append([text, id])
	narrator.speak_all([{"text": "Why should I wash my hands?", "id": "q"}, {"text": "Because.", "id": "a"}])
	narrator._on_utterance_canceled(narrator._current_utterance)
	check(heard.size() == 2 and heard[1][0] == "Why should I wash my hands?", "narrator: a cancelled question is spoken again, not skipped")
	narrator._on_utterance_canceled(narrator._current_utterance)
	check(heard.size() == 3 and heard[2][0] == "Because.", "narrator: if it fails twice it moves on to the next line")
	narrator.stop()
	narrator.speak_hook = Callable()

	# A recording is only used while its text is unchanged; otherwise fall back to the voice.
	narrator._manifest = {"x": {"file": "missing.ogg", "text_hash": NarrationScript.text_hash("Hi")}}
	check(narrator._clip_for("x", "Hi") == null, "narrator: a clip whose file is missing falls back to the voice")
	check(narrator._clip_for("x", "Hi there") == null, "narrator: a clip is not used once its text has changed")
	narrator._manifest = {}
	narrator.speak_hook = Callable()

	# Settings.
	var script: GDScript = load("res://scripts/core/save_store.gd")
	var path := "user://test_aloud.json"
	var fresh: Node = script.new()
	fresh.save_path = path
	DirAccess.remove_absolute(path)
	fresh.load_progress()
	check(fresh.read_aloud, "settings: Read aloud is on by default")
	check(fresh.set_read_aloud(false), "settings: Read aloud off saves")
	var reload: Node = script.new()
	reload.save_path = path
	reload.load_progress()
	check(not reload.read_aloud, "settings: Read aloud off survives a restart")
	var bad_file := FileAccess.open(path, FileAccess.WRITE)
	bad_file.store_string('{"completed": {}, "settings": {"read_aloud": "no", "voice_pitch": "high", "voice_name": 5}}')
	bad_file.close()
	var bad: Node = script.new()
	bad.save_path = path
	bad.load_progress()
	check(bad.read_aloud, "settings: a malformed Read aloud value is ignored (stays on)")
	check(is_equal_approx(bad.voice_pitch, 1.5) and bad.voice_name == "", "settings: malformed voice settings are ignored")
	check(fresh.voice_name == "" and is_equal_approx(fresh.voice_pitch, 1.5), "settings: voice defaults are automatic choice and child-like pitch")
	fresh.set_voice_name("Microsoft Zira")
	fresh.set_voice_pitch(1.8)
	var voice_reload: Node = script.new()
	voice_reload.save_path = path
	voice_reload.load_progress()
	check(voice_reload.voice_name == "Microsoft Zira" and is_equal_approx(voice_reload.voice_pitch, 1.8), "settings: the chosen voice and pitch survive a restart")
	fresh.set_voice_pitch(9.0)
	check(fresh.voice_pitch <= 2.0, "settings: pitch is kept within a sensible range")
	voice_reload.free()
	DirAccess.remove_absolute(path)
	for n in [fresh, reload, bad]:
		n.free()


func _test_hover_priority() -> void:
	var narrator := root.get_node("Narrator")
	var store := root.get_node("SaveStore")
	store.read_aloud = true
	var heard: Array = []
	narrator.speak_hook = func(text: String, id: String) -> void:
		heard.append(text)
	var on := [true]  # is the pointer still on the choice?
	var still := func() -> bool: return on[0]

	# 1. Hovering must not cut Yukti off; the choice is read when she has finished.
	narrator.speak("What comes next?", "p")
	narrator.speak_hover("Is it soap?", "o2", still)
	check(heard == ["What comes next?"] and narrator.is_speaking(), "hover: hovering a choice does not interrupt Yukti's question")
	narrator._on_utterance_done(narrator._current_utterance)
	check(heard == ["What comes next?", "Is it soap?"], "hover: when she has finished, the choice under the pointer is read")
	narrator._on_utterance_done(narrator._current_utterance)

	# 2. Only the LATEST choice is read, not one the pointer passed over earlier.
	heard.clear()
	narrator.speak("What comes next?", "p")
	narrator.speak_hover("Is it wet hands?", "o1", still)
	narrator.speak_hover("Is it soap?", "o2", still)
	narrator._on_utterance_done(narrator._current_utterance)
	check(heard == ["What comes next?", "Is it soap?"], "hover: she reads the choice the pointer is on now, not the earlier one")
	narrator._on_utterance_done(narrator._current_utterance)

	# 3. If the pointer has left the choices by then, she stays quiet.
	heard.clear()
	narrator.speak("What comes next?", "p")
	narrator.speak_hover("Is it soap?", "o2", still)
	on[0] = false
	narrator._on_utterance_done(narrator._current_utterance)
	check(heard == ["What comes next?"], "hover: if the pointer has moved away, nothing extra is read")
	on[0] = true

	# 4. Moving from one choice to another cuts the first one short, as it should.
	heard.clear()
	narrator.stop()
	narrator.speak_hover("Is it wet hands?", "o1", still)
	narrator.speak_hover("Is it soap?", "o2", still)
	check(heard == ["Is it wet hands?", "Is it soap?"], "hover: moving to another choice interrupts the first choice at once")
	narrator.stop()

	# 5. A hover read is not what Yukti repeats when the child taps her.
	heard.clear()
	narrator.speak("What comes next?", "p")
	narrator._on_utterance_done(narrator._current_utterance)
	narrator.speak_hover("Is it soap?", "o2", still)
	narrator.replay()
	check(heard.size() == 3 and heard[2] == "What comes next?", "hover: tapping Yukti repeats HER last line, not the choice that was hovered")
	narrator.stop()

	# 6. A new line from Yukti makes a waiting hover out of date.
	heard.clear()
	narrator.speak("First question", "p1")
	narrator.speak_hover("Is it soap?", "o2", still)
	narrator.speak("Second question", "p2")
	narrator._on_utterance_done(narrator._current_utterance)
	check(heard == ["First question", "Second question"], "hover: a waiting hover is dropped when Yukti says something new")

	# 7. A deliberate tap is not held back: it interrupts even Yukti.
	heard.clear()
	narrator.stop()
	narrator.speak("What comes next?", "p")
	narrator.speak("Is it soap?", "o2")
	check(heard == ["What comes next?", "Is it soap?"], "hover: a deliberate tap on a choice reads it at once")
	narrator.stop()

	# Hearing a hovered question counts as 'just heard' (so it is not repeated before its answer).
	narrator.speak_hover("Why should I wash my hands?", "q.Q-HYGIENE-001", still)
	check(narrator.last_id() == "q.Q-HYGIENE-001", "hover: a hovered question counts as just heard")
	narrator.stop()

	# Through a real ListenGate on a button.
	var holder := Control.new()
	root.add_child(holder)
	var button := Button.new()
	holder.add_child(button)
	var gate := ListenGate.attach(button, "Is it wet hands?", "opt.x.wet", func() -> void: pass, true)
	await process_frame
	heard.clear()
	narrator.speak("What comes next?", "p")
	gate._speak_hover()
	check(heard == ["What comes next?"] and not narrator._pending_hover.is_empty(), "hover: a choice's gate waits for Yukti too")
	holder.queue_free()
	narrator.stop()
	narrator.speak_hook = Callable()
	await process_frame


func _gate_of(button: Button) -> ListenGate:
	for child in button.get_children():
		if child is ListenGate:
			return child
	return null


func _test_why_screen() -> void:
	var narrator := root.get_node("Narrator")
	var store := root.get_node("SaveStore")
	var content := root.get_node("ContentStore")
	var nav := root.get_node("SceneNav")
	content.set_region("GB")
	store.read_aloud = true
	var old_path: String = store.save_path
	store.save_path = "user://test_why_screen.json"
	store.reset_all()
	var heard: Array = []
	narrator.speak_hook = func(text: String, id: String) -> void:
		heard.append(id)

	# Nothing finished: nothing unlocked.
	check(not WhyUnlocks.any_unlocked() and WhyUnlocks.unlocked_questions().is_empty(), "why: with no game finished there is nothing to ask")
	var scene: PackedScene = load("res://scenes/home.tscn")
	nav.params = {}
	var home: Node = scene.instantiate()
	root.add_child(home)
	await process_frame
	var why_button: Button = home.find_child("WhyButton", true, false)
	check(why_button != null and why_button.get_child_count() > 0, "why: Home has an Ask Yukti Why? button")
	home.queue_free()
	await process_frame

	# Wash Hands finished: only handwashing questions.
	store.complete_activity("wash_hands", 1)
	var wash_ids := []
	for q in content.questions_for_activity("wash_hands"):
		wash_ids.append(q.id)
	var open_ids := []
	for q in WhyUnlocks.unlocked_questions():
		open_ids.append(q.id)
	check(WhyUnlocks.any_unlocked() and open_ids == wash_ids and not wash_ids.is_empty(), "why: finishing Wash Hands unlocks only its questions (%s)" % [open_ids])
	check(not WhyUnlocks.is_unlocked("brush_teeth"), "why: Brush Teeth questions stay locked until it is finished")

	# Opened from Home: only the names of finished games are offered first.
	nav.params = {}
	var tasks_screen: Node = (load("res://scenes/why.tscn") as PackedScene).instantiate()
	root.add_child(tasks_screen)
	await process_frame
	await process_frame
	var task_names: Array = []
	for b in tasks_screen._tasks_grid.get_children():
		task_names.append((b as Button).text)
	check(tasks_screen._tasks_view.visible and not tasks_screen._list_view.visible and task_names == ["Wash Your Hands"], "why: first step shows only the finished games (%s)" % [task_names])
	tasks_screen._show_questions("wash_hands")
	check(tasks_screen._list_view.visible and not tasks_screen._tasks_view.visible, "why: choosing a game shows its questions")
	tasks_screen.queue_free()
	await process_frame

	nav.params = {"activity_id": "wash_hands"}
	var screen: Node = (load("res://scenes/why.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	var grid: GridContainer = screen._grid
	check(grid.get_child_count() == wash_ids.size(), "why: the list shows exactly the finished game's questions (%d)" % grid.get_child_count())

	# Hovering a question in the list reads it.
	narrator.stop()  # Yukti's greeting is over
	heard.clear()
	var first: Button = grid.get_child(0)
	_gate_of(first)._speak_hover()
	check(heard.size() == 1 and heard[0].begins_with("q."), "why: hovering a question in the list reads it aloud")

	# Choosing one opens its answer on its own page: the list is hidden.
	var questions: Array = content.questions_for_activity("wash_hands")
	heard.clear()
	narrator.stop()
	screen._ask(questions[0])
	check(screen.is_answer_open() and not screen._list_view.visible and screen._answer_view.visible, "why: choosing a question shows its answer and hides the list")
	check(store.stars_for("wash_hands") == 2, "why: asking a question earns the second star")
	# A pointer resting on a (now hidden) question reads nothing.
	var before := heard.size()
	_gate_of(first)._speak_hover()
	check(heard.size() == before and narrator._pending_hover.is_empty(), "why: while an answer is open no other question can be read")
	# Nothing but this question, its answer and the try-it idea is read.
	var guard := 0
	while narrator.is_speaking() and guard < 10:
		narrator._on_utterance_done(narrator._current_utterance)
		guard += 1
	var qid := str(questions[0].id)
	check(heard == ["q." + qid, "a." + qid, "r." + qid], "why: the whole question, then its answer and the try-it idea, in order; nothing else, its answer and the try-it idea are read, in order (%s)" % [heard])

	screen._on_try_it()
	check(store.stars_for("wash_hands") == 3, "why: taking the real-life challenge earns the third star")
	# Arrows: next / previous question of the same game.
	screen._ask(questions[0])
	check(screen._prev_button.disabled and not screen._next_button.disabled, "why: on the first question Previous is off and Next is on")
	screen._step(1)
	check(screen._answer_question.text == str(questions[1].question) and not screen._prev_button.disabled, "why: the Next arrow opens the next question")
	screen._step(-1)
	check(screen._answer_question.text == str(questions[0].question), "why: the Previous arrow goes back")
	# A placeholder game finished with the test button must not unlock anything.
	check(not WhyUnlocks.is_playable({"mechanic": "drag_drop"}) and not WhyUnlocks.is_playable({"mechanic": "nothing", "items": [1]}), "why: a game with no content, or an unknown mechanic, never unlocks anything")
	# All questions: back to the list, and the old answer stops.
	narrator.speak("pretend answer", "a.x")
	screen._on_all()
	check(not screen.is_answer_open() and screen._list_view.visible and not screen._answer_view.visible, "why: All questions returns to the list")
	check(narrator.last_id() != "a.x", "why: returning to the list stops the old answer")
	narrator.stop()
	screen.queue_free()
	await process_frame

	# Even when the child has just heard the question on hover, it is read again in full before the answer.
	var again: Array = []
	narrator.speak_hook = func(text: String, id: String) -> void:
		again.append(id)
	var screen2: Node = (load("res://scenes/why.tscn") as PackedScene).instantiate()
	root.add_child(screen2)
	await process_frame
	narrator.stop()
	narrator.speak_hover("Why?", "q." + str(questions[1].id), Callable())
	again.clear()
	screen2._ask(questions[1])
	var guard2 := 0
	while narrator.is_speaking() and guard2 < 10:
		narrator._on_utterance_done(narrator._current_utterance)
		guard2 += 1
	check(again.size() >= 2 and again[0] == "q." + str(questions[1].id) and again[1] == "a." + str(questions[1].id), "why: a question heard only in part on hover is read in full before its answer (%s)" % [again])
	screen2.queue_free()
	await process_frame

	# Brush Teeth finished as well: its questions join.
	store.complete_activity("brush_teeth", 1)
	check(WhyUnlocks.unlocked_activities().size() == 2 and WhyUnlocks.is_unlocked("brush_teeth"), "why: finishing Brush Teeth adds its questions")

	DirAccess.remove_absolute("user://test_why_screen.json")
	DirAccess.remove_absolute("user://test_why_screen.json.tmp")
	store.save_path = old_path
	store.load_progress()
	narrator.stop()
	narrator.speak_hook = Callable()
	await process_frame


func _test_narration_script() -> void:
	var items := NarrationScript.collect()
	var ids := {}
	var unique := true
	var all_text := true
	for item in items:
		if ids.has(item.id):
			unique = false
		ids[item.id] = true
		if String(item.text).strip_edges() == "":
			all_text = false
	check(items.size() >= 60, "script: collects every spoken line (%d)" % items.size())
	check(unique and all_text, "script: ids are unique and no line is empty")
	var needed := ["line.home_greeting", "line.title_welcome", "line.sequence_ask", "line.sequence_oops", "line.sequence_hint",
		"line.tap_again", "act.wash_hands.ask_first", "act.wash_hands.finish_line", "act.wash_hands.try_it_line",
		"step.wash_hands.wet", "step.wash_hands.dry", "step.brush_teeth.paste", "step.brush_teeth.spit", "act.brush_teeth.ask_first", "act.brush_teeth.finish_line", "act.brush_teeth.try_it_line", "q.Q-HYGIENE-001", "a.Q-HYGIENE-001", "r.Q-HYGIENE-001"]
	var found_all := true
	for id in needed:
		if not ids.has(id):
			found_all = false
			print("   missing narration id: ", id)
	check(found_all, "script: every line the game speaks is in the recording script")

	# Reading load: Yukti's prompts stay short for children who are just learning to read.
	var short_ok := true
	for item in items:
		var limit := 99
		if item.kind == "Yukti line":
			limit = 10
		elif String(item.kind).begins_with("Activity: ") and item.kind != "Activity: instructions":
			limit = 8
		if int(item.words) > limit:
			short_ok = false
			print("   too long for a young child (%d words > %d): %s" % [item.words, limit, item.text])
	check(short_ok, "script: Yukti's prompts stay short (10 words or fewer; activity lines 8 or fewer)")


func _test_pictures() -> void:
	var holder := Control.new()
	holder.size = Vector2(600, 400)
	root.add_child(holder)
	var kinds: Array = []
	for action in Glyphs.ACTIONS:
		kinds.append(action)
	for topic in Glyphs.TOPICS:
		kinds.append("topic:" + topic)
	kinds.append("topic:something_unknown")  # falls back to a question mark
	for kind in kinds:
		var button := GlyphButton.new(kind)
		button.text = "Test"
		button.custom_minimum_size = Vector2(280, 96)
		holder.add_child(button)
	await process_frame
	await process_frame
	check(holder.get_child_count() == kinds.size(), "pictures: every button picture draws (%d kinds)" % kinds.size())
	holder.queue_free()

	var questions := ContentLoader.load_items("res://data/content/questions.json", "questions", ["id", "question", "answers"])
	var every_topic_has_picture := true
	for q in questions.items:
		if not Glyphs.TOPICS.has(str(q.get("topic", ""))):
			every_topic_has_picture = false
			print("   no picture for topic: ", q.get("topic"))
	check(every_topic_has_picture, "pictures: every Ask Yukti Why topic has its own picture")

	var bubble := SpeechBubble.new("Hi", 300.0, SpeechBubble.Tail.DOWN_LEFT)
	root.add_child(bubble)
	await process_frame
	check(bubble.mouse_filter == Control.MOUSE_FILTER_IGNORE, "bubble: not tappable by default")
	bubble.set_tappable(true)
	check(bubble.mouse_filter == Control.MOUSE_FILTER_STOP and bubble._speaker_node.visible, "bubble: tappable shows a speaker picture")
	var narrator := root.get_node("Narrator")
	var heard: Array = []
	narrator.speak_hook = func(text: String, id: String) -> void:
		heard.append(text)
	narrator.speak("Hear me", "x")
	narrator._on_utterance_done(narrator._current_utterance)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	bubble._gui_input(press)
	check(heard.size() == 2 and heard[1] == "Hear me", "bubble: tapping it replays what Yukti said")
	narrator.stop()
	narrator.speak_hook = Callable()
	bubble.queue_free()
	await process_frame


func _press(button: Button, from_touch: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.device = InputEvent.DEVICE_ID_EMULATION if from_touch else 0
	button.gui_input.emit(event)
	button.pressed.emit()


func _test_listen_gate() -> void:
	var narrator := root.get_node("Narrator")
	var store := root.get_node("SaveStore")
	var heard: Array = []
	narrator.speak_hook = func(text: String, id: String) -> void:
		heard.append([text, id])
	store.read_aloud = true

	var holder := Control.new()
	root.add_child(holder)
	var chosen: Array = []
	var a := Button.new()
	var b := Button.new()
	holder.add_child(a)
	holder.add_child(b)
	var gate_a := ListenGate.attach(a, "Is it wet hands?", "opt.x.wet", func() -> void: chosen.append("a"), true)
	var gate_b := ListenGate.attach(b, "Is it soap?", "opt.x.soap", func() -> void: chosen.append("b"), true)
	await process_frame

	# Touch: the first tap says it and highlights; the second tap chooses.
	ListenGate._hints_spoken = 0
	_press(a, true)
	check(chosen.is_empty() and heard.size() == 1 and heard[0][0] == "Is it wet hands?", "listen: a first touch only reads the choice aloud, in Yukti's voice")
	check(gate_a.is_armed() and a.self_modulate != Color.WHITE, "listen: the touched choice is highlighted")
	check(gate_a.has_badge(), "listen: a green 'Tap again' tick appears on the highlighted choice")
	narrator._on_utterance_done(narrator._current_utterance)
	check(heard.size() == 2 and heard[1][0] == "Tap again if it's this one!", "listen: Yukti then says how to choose it (tap again), for a child who cannot read")
	ListenGate._hints_spoken = ListenGate.HINT_TIMES
	check(true, "listen: (the spoken hint stops after %d times; the badge stays)" % ListenGate.HINT_TIMES)
	var before := heard.size()
	narrator.stop()
	_press(b, true)  # b is armed now; a is relaxed
	check(heard.size() == before + 1, "listen: after the first few times only the question is spoken, not the hint again")
	check(not gate_a.has_badge() and gate_b.has_badge(), "listen: the badge moves with the highlight")
	gate_b._disarm()
	check(not gate_b.has_badge(), "listen: the badge disappears when the highlight relaxes")
	ListenGate._hints_spoken = 0
	_press(a, true)
	_press(a, true)
	check(chosen == ["a"] and not gate_a.is_armed() and a.self_modulate == Color.WHITE, "listen: a second touch on the same choice chooses it")
	# Moving the highlight.
	_press(a, true)
	_press(b, true)
	check(gate_b.is_armed() and not gate_a.is_armed() and chosen == ["a"], "listen: touching another choice moves the highlight and chooses nothing")
	_press(b, true)
	check(chosen == ["a", "b"], "listen: and the second touch on that one chooses it")
	# Mouse: hovering reads, clicking chooses at once.
	heard.clear()
	chosen.clear()
	narrator.stop()  # Yukti is not mid-sentence, so a hover is read straight away
	gate_a._speak_hover()
	check(heard.size() == 1 and heard[0][1] == "opt.x.wet", "listen: hovering with a mouse reads the choice")
	_press(a, false)
	check(chosen == ["a"], "listen: a mouse click chooses at once (hover already read it)")
	# A touch that is not followed by a second tap relaxes after a while.
	_press(b, true)
	gate_b._disarm()
	_press(b, true)
	check(gate_b.is_armed() and chosen == ["a"], "listen: after the highlight relaxes, a tap reads it again")
	gate_b._disarm()
	# Readers are not slowed down: Read aloud off means one tap chooses.
	chosen.clear()
	store.read_aloud = false
	_press(a, true)
	check(chosen == ["a"], "listen: with Read aloud off one touch chooses at once")
	store.read_aloud = true
	# So is a device that has no voice at all.
	narrator.speak_hook = Callable()
	chosen.clear()
	_press(a, true)
	check(not narrator.is_available(), "listen: (this test machine has no voice in headless mode)")
	check(chosen == ["a"], "listen: with no voice on the device one touch chooses at once")

	# A button that is only read (no action) keeps its own pressed connection.
	var plain := Button.new()
	holder.add_child(plain)
	var presses := [0]
	plain.pressed.connect(func() -> void: presses[0] += 1)
	ListenGate.attach(plain, "Back", "btn.back", Callable(), false)
	await process_frame
	narrator.speak_hook = func(text: String, id: String) -> void:
		heard.append([text, id])
	_press(plain, true)
	check(presses[0] == 1, "listen: a hover-only button still acts on one tap")
	holder.queue_free()
	narrator.stop()
	narrator.speak_hook = Callable()
	await process_frame

	# The recording script now includes what Yukti says about each choice, and each button.
	var ids := {}
	for item in NarrationScript.collect():
		ids[item.id] = item.text
	check(ids.get("opt.wash_hands.wet", "") == "Is it wet hands?", "listen: choice cards are in the recording script ('%s')" % ids.get("opt.wash_hands.wet", ""))
	check(ids.has("opt.brush_teeth.spit") and ids.has("act.wash_hands.title") and ids.has("btn.play") and ids.has("btn.all_done"), "listen: titles of the objects and the buttons are in the recording script too")
	var every_option := true
	var loaded := ContentLoader.load_items("res://data/content/activities.json", "activities", ["id", "title", "mechanic"])
	for activity in loaded.items:
		for step in activity.get("steps", []):
			if not ids.has(NarrationScript.option_id(activity.id, step.id)):
				every_option = false
	check(every_option, "listen: every step of every game has a spoken choice line")


func _test_sort_game() -> void:
	var store := root.get_node("SaveStore")
	var old_path: String = store.save_path
	store.save_path = "user://test_sort_progress.json"
	DirAccess.remove_absolute(store.save_path)
	store.load_progress()
	var content := root.get_node("ContentStore")
	content.set_region("GB")
	var activity: Dictionary = content.get_activity("sort_waste")
	var bins: Array = activity.get("bins", [])
	var things: Array = activity.get("items", [])
	check(bins.size() == 3 and things.size() == 7, "sort game: 3 bins and 7 things to sort in the data")
	var bin_ids := []
	for b in bins:
		bin_ids.append(b.id)
	var data_ok := true
	var used := {}
	for t in things:
		if not bin_ids.has(t.bin) or str(t.say).strip_edges() == "" or not WastePictures.ITEM_IDS.has(t.id):
			data_ok = false
		used[t.bin] = true
	check(data_ok and used.size() == 3, "sort game: every thing has a picture, an explanation and a real bin; every bin is used")
	check(content.sources_for(activity).size() == 1 and ContentLoader.status_of(activity) == "draft", "sort game: cites its source and is still a draft (nothing approved)")
	check(not content.get_activity("sort_waste").is_empty() and content.get_activity("sort_waste").get("applies_to", []) == ["GB"], "sort game: UK only until India rules are added")

	# Every picture draws, big and small.
	var holder := Control.new()
	holder.size = Vector2(400, 400)
	root.add_child(holder)
	for id in WastePictures.ITEM_IDS:
		var pic := WastePictures.ItemPicture.new(id)
		pic.size = Vector2(160, 160)
		holder.add_child(pic)
	for b in bins:
		var bp := WastePictures.BinPicture.new(str(b.id), Color(str(b.color)))
		bp.size = Vector2(120, 120)
		holder.add_child(bp)
	await process_frame
	check(holder.get_child_count() == WastePictures.ITEM_IDS.size() + bins.size(), "sort game: every item and bin picture draws")
	holder.queue_free()

	var script: GDScript = load("res://scripts/activities/classify_game.gd")
	var game: Control = script.new(activity, content.sources_for(activity))
	game.show_seconds = 0.03
	game.finish_delay = 0.05
	game.size = Vector2(1180, 560)
	root.add_child(game)
	await process_frame
	await process_frame
	check(game._bin_buttons.size() == 3 and game.progress_dots.count == 7, "sort game: three bins to choose from and seven dots")

	# A wrong bin is never a dead end.
	var wrong_id := ""
	for id in game._bin_buttons:
		if id != game._correct_bin and wrong_id == "":
			wrong_id = id
	game._on_bin(wrong_id, game._bin_buttons[wrong_id])
	check((game._bin_buttons[wrong_id] as Button).disabled and not game._locked and game.progress_dots.filled == 0, "sort game: a wrong bin is gently set aside and play continues")
	var wrong_2 := ""
	for id in game._bin_buttons:
		if id != game._correct_bin and id != wrong_id:
			wrong_2 = id
	game._on_bin(wrong_2, game._bin_buttons[wrong_2])
	check(game._tries == 2 and not game._locked, "sort game: after two wrong tries the right bin glows, still no penalty")

	# Play everything through, always right.
	var done := 0
	var right_things := true
	for i in things.size():
		var item: Dictionary = game._items[game._index]
		if item.bin != game._correct_bin:
			right_things = false
		game._on_bin(game._correct_bin, game._bin_buttons[game._correct_bin])
		done += 1
		await create_timer(0.25).timeout
	check(done == 7 and game.progress_dots.filled == 7 and right_things, "sort game: all seven things can be sorted")
	await create_timer(0.3).timeout
	check(store.stars_for("sort_waste") == 1 and WhyUnlocks.is_unlocked("sort_waste") and content.questions_for_activity("sort_waste").size() == 3, "sort game: finishing earns a star and unlocks its 3 Ask Yukti Why questions")
	var texts: Array = []
	if game._end_panel != null:
		for b in game._end_panel.get_children():
			if b is Button:
				texts.append((b as Button).text)
	check(texts == ["Ask Yukti Why?", "Play again", "All done"], "sort game: the end panel offers Ask Yukti Why?, Play again and All done (%s)" % [texts])
	game.queue_free()
	await process_frame

	# The screen picks the right game for the activity.
	var nav := root.get_node("SceneNav")
	nav.params = {"activity_id": "sort_waste"}
	var screen: Node = (load("res://scenes/activity.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	check(_has_class(screen, "ClassifyGame"), "sort game: the activity screen opens the real game, not the placeholder")
	screen.queue_free()
	await process_frame

	DirAccess.remove_absolute("user://test_sort_progress.json")
	DirAccess.remove_absolute("user://test_sort_progress.json.tmp")
	store.save_path = old_path
	store.load_progress()


func _test_plate_game() -> void:
	var store := root.get_node("SaveStore")
	var old_path: String = store.save_path
	store.save_path = "user://test_plate_progress.json"
	DirAccess.remove_absolute(store.save_path)
	store.load_progress()
	var content := root.get_node("ContentStore")
	content.set_region("GB")
	var activity: Dictionary = content.get_activity("eat_vegetables")
	var colours: Array = activity.get("colours", [])
	var foods: Array = activity.get("items", [])
	check(colours.size() == 5 and foods.size() == 10, "plate game: 5 colours and 10 fruits and vegetables in the data")
	var colour_ids := []
	for c in colours:
		colour_ids.append(c.id)
	var per_colour := {}
	var data_ok := true
	for f in foods:
		if not colour_ids.has(f.colour) or not FoodPictures.ITEM_IDS.has(f.id) or str(f.say).strip_edges() == "":
			data_ok = false
		per_colour[f.colour] = int(per_colour.get(f.colour, 0)) + 1
	var two_each := true
	for id in colour_ids:
		if int(per_colour.get(id, 0)) != 2:
			two_each = false
	check(data_ok and two_each, "plate game: every food has a picture, a line and a real colour; two foods per colour")
	check(ContentLoader.status_of(activity) == "draft" and content.sources_for(activity).size() == 3, "plate game: still a draft with its three sources (nothing approved)")
	check(content.questions_for_activity("eat_vegetables").size() == 3, "plate game: 3 Ask Yukti Why questions")

	var holder := Control.new()
	holder.size = Vector2(400, 400)
	root.add_child(holder)
	for id in FoodPictures.ITEM_IDS:
		var pic := FoodPictures.FoodPicture.new(id)
		pic.size = Vector2(160, 160)
		holder.add_child(pic)
	var plate := FoodPictures.PlatePicture.new()
	plate.size = Vector2(300, 300)
	for id in FoodPictures.ITEM_IDS.slice(0, 5):
		plate.add_food(id)
	holder.add_child(plate)
	await process_frame
	check(holder.get_child_count() == FoodPictures.ITEM_IDS.size() + 1 and plate.foods.size() == 5, "plate game: every food and the plate draw")
	holder.queue_free()

	var script: GDScript = load("res://scripts/activities/plate_game.gd")
	var game: Control = script.new(activity, content.sources_for(activity))
	game.show_seconds = 0.03
	game.finish_delay = 0.05
	game.size = Vector2(1180, 560)
	root.add_child(game)
	await process_frame
	await process_frame
	check(game._cards.get_child_count() == 3 and game.progress_dots.count == 5, "plate game: three cards to choose from and five dots")
	var asked := str(colours[0].id)
	var right_count := 0
	for card in game._cards.get_children():
		if card == game._correct_card:
			right_count += 1
	check(right_count == 1 and game._correct_item.colour == asked, "plate game: exactly one card matches the asked colour")

	# A wrong card is never a dead end.
	var wrong_card: Button = null
	for card in game._cards.get_children():
		if card != game._correct_card and wrong_card == null:
			wrong_card = card
	var wrong_item := {}
	for f in foods:
		if f.colour != asked:
			wrong_item = f
			break
	game._on_card(wrong_item, wrong_card)
	check(wrong_card.disabled and not game._locked and game.progress_dots.filled == 0, "plate game: a wrong card is gently set aside and play continues")

	# Play all five colours, always right.
	var placed_ok := true
	for i in colours.size():
		if game._correct_card == null:
			break
		if game._correct_item.colour != colours[i].id:
			placed_ok = false
		game._on_card(game._correct_item, game._correct_card)
		await create_timer(0.25).timeout
	check(placed_ok and game.progress_dots.filled == 5 and game._plate.foods.size() == 5, "plate game: five colours put five foods on the plate")
	await create_timer(0.3).timeout
	check(store.stars_for("eat_vegetables") == 1 and WhyUnlocks.is_unlocked("eat_vegetables"), "plate game: finishing earns a star and unlocks Ask Yukti Why?")
	var texts: Array = []
	if game._end_panel != null:
		for b in game._end_panel.get_children():
			if b is Button:
				texts.append((b as Button).text)
	check(texts == ["Ask Yukti Why?", "Play again", "All done"], "plate game: the end panel offers Ask Yukti Why?, Play again and All done (%s)" % [texts])
	game.queue_free()
	await process_frame

	var nav := root.get_node("SceneNav")
	nav.params = {"activity_id": "eat_vegetables"}
	var screen: Node = (load("res://scenes/activity.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	check(_has_class(screen, "PlateGame"), "plate game: the activity screen opens the real game, not the placeholder")
	screen.queue_free()
	await process_frame

	DirAccess.remove_absolute("user://test_plate_progress.json")
	DirAccess.remove_absolute("user://test_plate_progress.json.tmp")
	store.save_path = old_path
	store.load_progress()


func _test_tidy_game() -> void:
	var store := root.get_node("SaveStore")
	var old_path: String = store.save_path
	store.save_path = "user://test_tidy_progress.json"
	DirAccess.remove_absolute(store.save_path)
	store.load_progress()
	var content := root.get_node("ContentStore")
	content.set_region("GB")
	var activity: Dictionary = content.get_activity("clean_room")
	var places: Array = activity.get("bins", [])
	var things: Array = activity.get("items", [])
	check(places.size() == 3 and things.size() == 6, "tidy game: 3 places and 6 things in the data")
	var place_ids := []
	for p in places:
		place_ids.append(p.id)
	var data_ok := true
	var used := {}
	for t in things:
		if not place_ids.has(t.bin) or not RoomPictures.THING_IDS.has(t.id) or str(t.say).strip_edges() == "":
			data_ok = false
		used[t.bin] = true
	check(data_ok and used.size() == 3, "tidy game: every thing has a picture, a line and a real place; every place is used")
	check(ContentLoader.status_of(activity) == "draft" and content.questions_for_activity("clean_room").size() == 3, "tidy game: still a draft, with 3 Ask Yukti Why questions")

	var holder := Control.new()
	holder.size = Vector2(400, 400)
	root.add_child(holder)
	for id in RoomPictures.THING_IDS:
		var pic := RoomPictures.ThingPicture.new(id)
		pic.size = Vector2(150, 150)
		holder.add_child(pic)
	for id in RoomPictures.PLACE_IDS:
		var pp := RoomPictures.PlacePicture.new(id)
		pp.size = Vector2(150, 150)
		holder.add_child(pp)
	await process_frame
	check(holder.get_child_count() == 9, "tidy game: every thing and place picture draws")
	holder.queue_free()

	var script: GDScript = load("res://scripts/activities/tidy_game.gd")
	var game: Control = script.new(activity, content.sources_for(activity))
	game.show_seconds = 0.03
	game.finish_delay = 0.05
	game.size = Vector2(1180, 560)
	root.add_child(game)
	await process_frame
	await process_frame
	var all_things: Array = []
	for child in game._yard.get_children():
		if child.has_method("is_dragging"):
			all_things.append(child)
	check(all_things.size() == 6 and game._place_buttons.size() == 3 and game.progress_dots.count == 6, "tidy game: six things in the room, three places to choose from")
	var inside := true
	for t in all_things:
		if not Rect2(Vector2.ZERO, game._yard.size).grow(2.0).encloses(Rect2(t.position, t.size)):
			inside = false
	check(inside, "tidy game: every thing lies inside the room (%s)" % [game._yard.size])

	# Tapping a place with nothing picked asks to pick something first.
	var wrong_place := ""
	var t0: Control = all_things[0]
	for id in game._place_buttons:
		if id != t0.data.bin and wrong_place == "":
			wrong_place = id
	game._on_place_tapped(wrong_place)
	check(game._placed_count == 0 and not game._finishing, "tidy game: tapping a place before picking a thing does nothing but ask")

	# Tap route: pick a thing, tap the wrong place: it is refused and nothing is lost.
	game._on_thing_tapped(t0)
	check(game._selected == t0, "tidy game: tapping a thing picks it up")
	game._on_place_tapped(wrong_place)
	check(game._placed_count == 0 and not t0.placed and not game._finishing, "tidy game: a wrong place sends the thing back, no penalty")
	game._on_thing_tapped(t0)
	game._on_place_tapped(wrong_place)
	check(int(game._tries.get(t0.data.id, 0)) == 2, "tidy game: after two wrong tries the right place glows")

	# Drag route: drop a thing on its place, then on empty space.
	var right_button: Button = game._place_buttons[t0.data.bin]
	game._on_thing_dropped(t0, right_button.get_global_rect().get_center())
	check(t0.placed and game._placed_count == 1 and game.progress_dots.filled == 1, "tidy game: dropping a thing on its place puts it away")
	# Nothing is locked while Yukti is still talking: the next thing can be dropped at once.
	var quick: Control = all_things[1]
	game._on_thing_dropped(quick, game._place_buttons[quick.data.bin].get_global_rect().get_center())
	check(quick.placed and game._placed_count == 2, "tidy game: a thing dropped while Yukti is still speaking is accepted, not sent back")
	var quick2: Control = all_things[2]
	game._on_thing_tapped(quick2)
	game._on_place_tapped(quick2.data.bin)
	check(quick2.placed and game._placed_count == 3, "tidy game: the tap route also works straight away")
	var t3: Control = all_things[3]
	game._on_thing_dropped(t3, Vector2(2, 2))
	check(not t3.placed and game._placed_count == 3, "tidy game: dropping a thing on empty space just sends it back")

	# Put everything else away (alternating tap and drag).
	for i in range(3, all_things.size()):
		var t: Control = all_things[i]
		var button: Button = game._place_buttons[t.data.bin]
		if i % 2 == 0:
			game._on_thing_dropped(t, button.get_global_rect().get_center())
		else:
			game._on_thing_tapped(t)
			game._on_place_tapped(t.data.bin)
		await create_timer(0.25).timeout
	check(game._placed_count == 6 and game.progress_dots.filled == 6, "tidy game: all six things can be put away")
	await create_timer(0.3).timeout
	check(store.stars_for("clean_room") == 1 and WhyUnlocks.is_unlocked("clean_room"), "tidy game: finishing earns a star and unlocks Ask Yukti Why?")
	var texts: Array = []
	if game._end_panel != null:
		for b in game._end_panel.get_children():
			if b is Button:
				texts.append((b as Button).text)
	check(texts == ["Ask Yukti Why?", "Play again", "All done"], "tidy game: the end panel offers Ask Yukti Why?, Play again and All done (%s)" % [texts])
	game.queue_free()
	await process_frame

	var nav := root.get_node("SceneNav")
	nav.params = {"activity_id": "clean_room"}
	var screen: Node = (load("res://scenes/activity.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	check(_has_class(screen, "TidyGame"), "tidy game: the activity screen opens the real game, not the placeholder")
	screen.queue_free()
	await process_frame

	DirAccess.remove_absolute("user://test_tidy_progress.json")
	DirAccess.remove_absolute("user://test_tidy_progress.json.tmp")
	store.save_path = old_path
	store.load_progress()


## Three stars must be reachable in every playable game: the third needs the
## "Try it for real!" button on the Why page, which needs a try_it_line.
func _test_every_game_can_earn_three_stars() -> void:
	var content := root.get_node("ContentStore")
	content.set_region("GB")
	var missing := []
	for activity in content.activities:
		if WhyUnlocks.is_playable(activity):
			if str(activity.get("try_it_line", "")).strip_edges() == "" or content.questions_for_activity(str(activity.id)).is_empty():
				missing.append(activity.id)
	check(missing.is_empty(), "stars: every playable game has questions and a try-it line, so all three stars can be earned %s" % [missing])


func _test_journal() -> void:
	var store := root.get_node("SaveStore")
	var content := root.get_node("ContentStore")
	var nav := root.get_node("SceneNav")
	content.set_region("GB")
	var old_path: String = store.save_path
	store.save_path = "user://test_journal_progress.json"
	DirAccess.remove_absolute(store.save_path)
	store.load_progress()
	nav.params = {}
	var scene: PackedScene = load("res://scenes/journal.tscn")

	var empty: Node = scene.instantiate()
	root.add_child(empty)
	await process_frame
	await process_frame
	check(empty.cards.size() == 5, "journal: a card for each of the five games")
	check(empty.stage_bar.maximum == 15 and empty.stage_bar.total == 0 and empty.stage_bar.current_stage() == 0, "journal: the stage path starts at the first stage with no stars won")
	check(empty._message_id == "journal_empty", "journal: before any game Yukti says to play one")
	var none_filled := true
	for id in empty.card_stars:
		if empty.card_stars[id].filled != 0:
			none_filled = false
	check(none_filled, "journal: no card has a star yet")
	empty.queue_free()
	await process_frame

	store.complete_activity("wash_hands", 2)
	store.complete_activity("sort_waste", 1)
	var some: Node = scene.instantiate()
	root.add_child(some)
	await process_frame
	await process_frame
	check(some.card_stars["wash_hands"].filled == 2 and some.card_stars["sort_waste"].filled == 1 and some.card_stars["clean_room"].filled == 0, "journal: each card shows its own stars")
	check(some.stage_bar.total == 3 and some.stage_bar.current_stage() == 0 and is_equal_approx(some.stage_bar.fraction(), 0.2) and some._message_id == "journal_some", "journal: the stage path and Yukti's message follow progress")
	some.queue_free()
	await process_frame

	for id in ["wash_hands", "brush_teeth", "eat_vegetables", "sort_waste", "clean_room"]:
		store.complete_activity(id, 3)
	var all_done: Node = scene.instantiate()
	root.add_child(all_done)
	await process_frame
	await process_frame
	check(all_done.stage_bar.is_complete() and all_done.stage_bar.current_stage() == 3 and all_done._message_id == "journal_all", "journal: with every star won the path is complete and Yukti celebrates")
	var bar := StageBar.new()
	bar.set_progress(5, 15)
	var at_five := bar.current_stage()
	bar.set_progress(9, 15)
	var at_nine := bar.current_stage()
	bar.set_progress(10, 15)
	check(at_five == 1 and at_nine == 1 and bar.current_stage() == 2 and bar.threshold(3) == 15, "journal: stages open at 0, 5, 10 and 15 stars")
	bar.free()
	all_done.queue_free()
	await process_frame

	DirAccess.remove_absolute("user://test_journal_progress.json")
	DirAccess.remove_absolute("user://test_journal_progress.json.tmp")
	store.save_path = old_path
	store.load_progress()


func _has_class(node: Node, name: String) -> bool:
	if node.get_script() != null and (node.get_script() as Script).get_global_name() == name:
		return true
	for child in node.get_children():
		if _has_class(child, name):
			return true
	return false


func _test_gentle_transitions() -> void:
	var c := YuktiCharacter.new()
	root.add_child(c)
	c.pose_speed = 3.0  # the calm speed the Title screen uses
	c.show_mood("greeting")
	for i in 60:
		c._process(1.0 / 30.0)
	check(c._wave_amp > 0.99, "transition: the wave builds up to full over about a second")
	var waving_hand: Vector2 = c._cur["lh"]

	c.show_mood("namaste")
	c._process(0.1)
	check(c._wave_amp > 0.0 and c._wave_amp < 1.0, "transition: the wave eases out instead of stopping at once")
	var gap_early := ((c._cur["rh"] as Vector2) - (c._cur["lh"] as Vector2)).length()
	check(gap_early > 100.0, "transition: 0.1 s after changing pose her hands are still far apart (%d)" % int(gap_early))
	check((c._cur["lh"] as Vector2).distance_to(c._goal["lh"]) > 50.0, "transition: she is not yet in the Namaste pose after 0.1 s")
	for i in 90:
		c._process(1.0 / 30.0)
	var gap_late := ((c._cur["rh"] as Vector2) - (c._cur["lh"] as Vector2)).length()
	check(gap_late < 34.0, "transition: after about three seconds her hands have met (%d)" % int(gap_late))
	check(c._wave_amp == 0.0, "transition: the wave has fully faded")
	check(waving_hand.x < -60.0, "transition: the waving hand really was out to the side")

	# At the default (snappy) speed the same change completes quickly.
	var quick := YuktiCharacter.new()
	root.add_child(quick)
	quick.show_mood("greeting")
	for i in 30:
		quick._process(1.0 / 30.0)
	quick.show_mood("namaste")
	for i in 12:
		quick._process(1.0 / 30.0)
	check(((quick._cur["rh"] as Vector2) - (quick._cur["lh"] as Vector2)).length() < 34.0, "transition: other screens keep the quick default (hands meet within 0.4 s)")
	c.free()
	quick.free()


func _test_title_greeting() -> void:
	var store := root.get_node("SaveStore")
	var scene: PackedScene = load("res://scenes/title.tscn")

	var title: Control = scene.instantiate()
	root.add_child(title)
	await process_frame
	var slot: CharacterSlot = title._slot
	check(slot.character.get_pose() == "namaste", "title: Yukti starts with folded hands (Namaste)")
	check(not title._greet_timer.is_stopped(), "title: the greeting loop is running")
	title._next_greeting()
	check(slot.character.get_pose() == "wave", "title: then she waves")
	check(slot.character.get_expression() == "proud", "title: her face does not change the instant her arms do")
	title._apply_face()
	check(slot.character.get_expression() == "happy", "title: her face catches up a moment later")
	title._next_greeting()
	check(slot.character.get_pose() == "namaste", "title: then back to Namaste (a continuous loop)")
	slot.react()
	title._next_greeting()
	check(slot.character.get_pose() == "namaste" and slot.is_reacting(), "title: the loop waits while she giggles after a tap")
	title.queue_free()
	await process_frame

	store.reduced_motion = true
	var calm: Control = scene.instantiate()
	root.add_child(calm)
	await process_frame
	check(calm._greet_timer.is_stopped() and calm._slot.character.get_pose() == "namaste", "title: with Reduce motion on she stays in Namaste and does not loop")
	calm.queue_free()
	store.reduced_motion = false
	await process_frame


func _test_screens() -> void:
	var nav := root.get_node("SceneNav")
	for name in nav.SCREENS:
		var scene: PackedScene = load(nav.SCREENS[name])
		check(scene != null, "screen '%s' loads" % name)
		if scene == null:
			continue
		nav.params = {"activity_id": "wash_hands"}
		var instance: Node = scene.instantiate()
		root.add_child(instance)
		await process_frame
		check(instance.get_child_count() > 0, "screen '%s' builds its UI" % name)
		instance.queue_free()
		await process_frame

	# Activity screen must survive a missing / unknown activity id.
	nav.params = {"activity_id": "does_not_exist"}
	var bad: Node = (load(nav.SCREENS["activity"]) as PackedScene).instantiate()
	root.add_child(bad)
	await process_frame
	check(bad.get_child_count() > 0, "activity screen survives unknown activity id")
	bad.queue_free()
	await process_frame
