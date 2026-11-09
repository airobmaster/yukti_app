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
	await _test_sequence_game()
	_test_gentle_transitions()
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
	check(real_q.errors.is_empty() and real_q.items.size() == 20, "real data: 20 knowledge-base questions load cleanly")
	var real_s := ContentLoader.load_items("res://data/content/sources.json", "sources", ["id", "organisation", "title", "url"])
	check(real_s.errors.is_empty() and real_s.items.size() == 17, "real data: 17 sources load cleanly")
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
	check(store.questions.size() == 20, "store: 20 questions are served for GB")
	check(store.questions_for_activity("wash_hands").size() == 5, "store: Wash Your Hands has 5 linked questions")
	check(store.questions_for_activity("brush_teeth").size() == 3, "store: Brush Your Teeth has 3 linked questions")
	check(store.questions_for_activity("eat_vegetables").size() == 3, "store: Eat Your Vegetables has 3 linked questions")
	check(store.questions_for_activity("clean_room").is_empty(), "store: Clean Your Room has no questions yet (known gap)")
	var first: Dictionary = store.get_question("Q-HYGIENE-001")
	check(store.answer_for(first).get("short_answer", "") != "", "store: answer_for returns the 4-6 answer")
	check(store.answer_for({"answers": [{"age_band": "7-8", "short_answer": "x"}]}).is_empty(), "store: no answer for a band that has none")
	check(store.sources_for(first).size() == 2, "store: question cites its 2 registered sources")
	store.set_region("IN")
	check(store.questions.is_empty(), "store: nothing is served for IN until India content exists")
	check(store.get_activity("brush_teeth").is_empty() == false, "store: activities without a region tag still load for IN")
	check(store.get_activity("wash_hands").is_empty(), "store: Wash Your Hands is UK-only until it has India sources")
	store.set_region("GB")
	check(store.questions.size() == 20, "store: switching back to GB restores the questions")
	var lines := ContentLoader.load_items("res://data/content/dialogue.json", "lines", ["id", "text"])
	check(lines.errors.is_empty() and lines.items.size() == 6, "real data: dialogue loads cleanly")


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
	check(game._why != null, "game: the 'Ask Yukti Why?' panel appears at the end")
	var questions: Array = content.questions_for_activity("wash_hands")
	game._on_question(questions[0])
	check(store.stars_for("wash_hands") == 2, "game: asking a Why question earns the second star")
	game._on_try_it()
	check(store.stars_for("wash_hands") == 3, "game: taking the real-life challenge earns the third star")
	game._on_question(questions[1])
	check(store.stars_for("wash_hands") == 3, "game: stars never go down")

	# Play again: the button asks for a restart; a fresh game starts from step one and keeps the best stars.
	check(game._why.replay_button != null and game._why.replay_button.visible, "replay: the end panel has a Play again button")
	var replay_asked := [false]
	game.replay_requested.connect(func() -> void: replay_asked[0] = true)
	game._why.replay_button.pressed.emit()
	check(replay_asked[0], "replay: pressing it asks the activity screen to restart")
	var fresh: Control = script.new(activity, sources)
	fresh.size = Vector2(1180, 560)
	root.add_child(fresh)
	await process_frame
	await process_frame
	check(fresh.progress_dots.filled == 0 and fresh._cards.get_child_count() == 3, "replay: a fresh game starts again from the first question")
	check(store.stars_for("wash_hands") == 3, "replay: stars already earned are kept")
	fresh.queue_free()

	# A very long explanation must not push the bottom of the page off the screen.
	var long_text := "Soap and water wash away germs and dirt from our hands. ".repeat(14)
	game._on_question({"id": "long", "question": "Why is this explanation so very long?", "answers": [{"age_band": "4-6", "short_answer": long_text, "real_life": long_text}]})
	await process_frame
	await process_frame
	var bounds: Rect2 = game.get_global_rect()
	var why_rect: Rect2 = game._why.get_global_rect()
	check(why_rect.end.y <= bounds.end.y + 2.0 and why_rect.position.y >= bounds.position.y, "layout: with a very long explanation the Ask Yukti Why row still fits on screen")
	check(game._answer_scroll.visible and game._answer_scroll.get_global_rect().end.y <= why_rect.position.y + 2.0, "layout: the long explanation scrolls inside its card instead of growing it")
	game.queue_free()
	await process_frame

	store.save_path = old_path
	DirAccess.remove_absolute("user://test_game_progress.json")
	DirAccess.remove_absolute("user://test_game_progress.json.tmp")
	store.load_progress()  # back to the real progress; the test never touched it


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
