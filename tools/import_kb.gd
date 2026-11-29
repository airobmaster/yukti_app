extends SceneTree
## Converts the knowledge-base markdown draft into the game's content JSON.
##
##   godot --headless --path . -s tools/import_kb.gd                 # import + write
##   godot --headless --path . -s tools/import_kb.gd -- --dry        # parse only, write nothing
##   godot --headless --path . -s tools/import_kb.gd -- path/to/other.md
##
## Writes data/content/questions.json and data/content/sources.json.
## Everything imported starts as "draft". Re-running is safe: a question whose
## reviewed wording is unchanged keeps its review record; if the wording changed,
## the old records move to review.history and the item goes back to draft.
##
## This script mechanically restructures text; it does not write or change
## health advice. See docs/content/KNOWLEDGE_BASE.md for the field rules.

const DEFAULT_SOURCE := "res://docs/planning/Yukti_UK_Health_Knowledge_Base_v1.0_DRAFT.md"
const QUESTIONS_OUT := "res://data/content/questions.json"
const SOURCES_OUT := "res://data/content/sources.json"
const AGE_BAND := "4-6"

## kb_ref letter -> [id prefix, category id]
const CATEGORIES := {
	"H": ["HYGIENE", "personal_hygiene"],
	"F": ["FOOD", "food_nutrition"],
	"T": ["TEETH", "oral_health"],
	"S": ["SLEEP", "sleep_activity"],
	"G": ["GERMS", "germs_illness"],
}

const TOPICS := {
	"H1": "handwashing", "H2": "handwashing", "H3": "handwashing",
	"H4": "washing_body_hair", "H5": "washing_body_hair",
	"F1": "balanced_diet", "F4": "balanced_diet",
	"F2": "fruit_vegetables", "F5": "fruit_vegetables",
	"F3": "hydration",
	"T1": "teeth", "T2": "teeth", "T3": "teeth",
	"S1": "sleep", "S2": "sleep", "S3": "sleep",
	"S4": "physical_activity",
	"G1": "germs", "G2": "germs", "G3": "vaccines",
}

## Navigation only (which questions to suggest next); not health content.
const RELATED := {
	"H1": ["H2", "H3", "G1"], "H2": ["H1", "H3", "G2"], "H3": ["H1", "H2"],
	"H4": ["H5", "H1"], "H5": ["H4"],
	"F1": ["F2", "F4"], "F2": ["F1", "F5"], "F3": ["F1"], "F4": ["F1"], "F5": ["F2"],
	"T1": ["T2", "T3"], "T2": ["T1", "T3"], "T3": ["T1"],
	"S1": ["S2", "S3"], "S2": ["S1", "T1"], "S3": ["S1"], "S4": ["S1"],
	"G1": ["H1", "G2"], "G2": ["G1", "H2"], "G3": ["G1"],
}

## Specialist roles from the draft's review checklist.
const BASE_ROLES := ["paediatric_public_health", "jurisdiction_check"]
const CATEGORY_ROLES := {"F": "dietitian", "T": "dental", "S": "sleep"}
const INFECTION_REFS := ["H1", "H2", "H3", "G1", "G2"]
## Physical activity sits in the sleep section but the checklist has no sleep review for it.
const NO_CATEGORY_ROLE_REFS := ["S4"]

var errors: Array = []


func _init() -> void:
	var dry := false
	var path := DEFAULT_SOURCE
	for arg in OS.get_cmdline_user_args():
		if arg == "--dry":
			dry = true
		else:
			path = arg
	var abs_path := ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	if not FileAccess.file_exists(abs_path):
		printerr("Cannot find ", abs_path)
		quit(1)
		return
	var text := FileAccess.get_file_as_string(abs_path)

	var parsed := _parse(text)
	var sources := _build_sources(parsed.register, parsed.check_date)
	var questions := _build_questions(parsed.items, sources, parsed.check_date)
	var existing := _read_existing(QUESTIONS_OUT, "questions")
	questions = _merge_reviews(questions, existing)
	questions.append_array(_hand_written(questions, existing))

	print("Parsed %d questions and %d sources from %s" % [questions.size(), sources.size(), path.get_file()])
	var per_category := {}
	for q in questions:
		per_category[q.category] = per_category.get(q.category, 0) + 1
	print("By category: ", per_category)
	for message in errors:
		printerr("PROBLEM: ", message)
	if not errors.is_empty():
		quit(1)
		return
	if dry:
		print("Dry run: nothing written.")
		quit(0)
		return
	# Sources added by hand (for example for a new game) must survive a re-import.
	var all_sources := sources.duplicate()
	var known_urls := {}
	var known_ids := {}
	for source in sources:
		known_urls[str(source.url).to_lower().rstrip("/")] = true
		known_ids[source.id] = true
	var kept_by_hand := 0
	var previous := _read_existing(SOURCES_OUT, "sources")
	var previous_ids := previous.keys()
	previous_ids.sort()
	for id in previous_ids:
		var record: Dictionary = previous[id]
		if known_urls.has(str(record.get("url", "")).to_lower().rstrip("/")):
			continue
		if known_ids.has(id):
			errors.append("A source added by hand uses id %s, which the markdown register now uses. Renumber it." % id)
			continue
		all_sources.append(record)
		kept_by_hand += 1
	if not errors.is_empty():
		for message in errors:
			printerr("PROBLEM: ", message)
		quit(1)
		return
	_write(SOURCES_OUT, {"schema_version": 1, "sources": all_sources})
	if kept_by_hand > 0:
		print("Kept %d source(s) added by hand." % kept_by_hand)
	_write(QUESTIONS_OUT, {"schema_version": 2, "questions": questions})
	print("Wrote ", SOURCES_OUT, " and ", QUESTIONS_OUT)
	quit(0)


# ------------------------------------------------------------------- parsing

func _parse(text: String) -> Dictionary:
	var items: Array = []
	var register_lines: Array = []
	var check_date := ""
	var in_register := false
	var current: Dictionary = {}
	var field := ""
	var gap_before := false
	var label_re := RegEx.create_from_string("^\\*\\*([^*]+?):\\*\\*\\s*(.*)$")
	var item_re := RegEx.create_from_string("^## ([A-Z]\\d+)\\. (.+)$")
	var date_re := RegEx.create_from_string("Research check date:\\*\\*\\s*(\\d+)\\s+(\\w+)\\s+(\\d{4})")

	for raw in text.split("\n"):
		var line := String(raw).rstrip(" \t\r")
		if line.ends_with("\\"):
			line = line.trim_suffix("\\").rstrip(" ")
		var m_date := date_re.search(line)
		if m_date != null:
			check_date = _iso_date(m_date.get_string(1), m_date.get_string(2), m_date.get_string(3))
		if line.begins_with("# Source register"):
			_finish(current, items)
			current = {}
			in_register = true
			continue
		if line.begins_with("# Specialist review checklist"):
			break
		if in_register:
			register_lines.append(String(raw).rstrip("\r"))
			continue
		if line.begins_with("# ") and not line.begins_with("## "):
			_finish(current, items)
			current = {}
			continue
		if line.begins_with("## "):
			_finish(current, items)
			current = {}
			field = ""
			var m_item := item_re.search(line)
			if m_item != null:
				current = {"ref": m_item.get_string(1), "question": _clean(m_item.get_string(2))}
			continue
		if current.is_empty():
			continue
		if line.begins_with("-----"):
			_finish(current, items)
			current = {}
			continue
		var m := label_re.search(line)
		if m != null:
			field = m.get_string(1).to_lower().strip_edges()
			current[field] = m.get_string(2).strip_edges()
			gap_before = false
		elif line.strip_edges() == "":
			gap_before = true
		elif field != "":
			current[field] = String(current[field]) + ("\n" if gap_before else " ") + line.strip_edges()
			gap_before = false
	_finish(current, items)
	return {"items": items, "register": register_lines, "check_date": check_date}


func _finish(current: Dictionary, items: Array) -> void:
	if not current.is_empty() and current.has("ref"):
		items.append(current.duplicate())


func _clean(text: String) -> String:
	var out := text.replace(" --- ", " — ").replace("--", "–")
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


func _iso_date(day: String, month_name: String, year: String) -> String:
	var months := ["january", "february", "march", "april", "may", "june", "july",
			"august", "september", "october", "november", "december"]
	var index := months.find(month_name.to_lower())
	if index < 0:
		errors.append("Unrecognised month '%s' in the research check date" % month_name)
		return ""
	return "%s-%02d-%02d" % [year, index + 1, int(day)]


# ------------------------------------------------------------------- sources

## The register is a fixed-width text table; rows are separated by blank lines
## and cells wrap onto following lines, so read it by column position.
func _build_sources(register_lines: Array, check_date: String) -> Array:
	var header := ""
	for line in register_lines:
		if String(line).strip_edges().begins_with("Organisation"):
			header = line
			break
	if header == "":
		errors.append("Could not find the source register table header")
		return []
	var c_org := header.find("Organisation")
	var c_title := header.find("Source")
	var c_url := header.find("URL")
	var c_use := header.find("Main use")

	var blocks: Array = []
	var block: Array = []
	var seen_header := false
	for line in register_lines:
		var stripped := String(line).strip_edges()
		if not seen_header:
			seen_header = stripped.begins_with("Organisation")  # skip the intro text above the table
			continue
		if stripped == "" or stripped.begins_with("---"):
			if not block.is_empty():
				blocks.append(block)
				block = []
			continue
		block.append(line)
	if not block.is_empty():
		blocks.append(block)

	var sources: Array = []
	for rows in blocks:
		var org := ""
		var title := ""
		var url := ""
		var use := ""
		for row in rows:
			var s := String(row)
			org += " " + s.substr(c_org, c_title - c_org).strip_edges()
			title += " " + s.substr(c_title, c_url - c_title).strip_edges()
			url += s.substr(c_url, c_use - c_url).strip_edges()
			use += " " + s.substr(c_use).strip_edges()
		sources.append({
			"id": "SRC-%03d" % (sources.size() + 1),
			"organisation": _clean(org),
			"title": _clean(title),
			"url": url.strip_edges(),
			"main_use": _clean(use),
			"regions": ["GB"],
			"checked_on": check_date,
			"status": "unverified",
			"licence_note": "",
		})
	for source in sources:
		if not String(source.url).begins_with("http"):
			errors.append("Source %s has no readable URL (%s)" % [source.id, source.title])
	return sources


func _source_ids_for(urls: Array, sources: Array, ref: String) -> Array:
	var ids: Array = []
	for url in urls:
		var best := ""
		var best_len := 0
		for source in sources:
			var base := String(source.url).to_lower().rstrip("/")
			if String(url).to_lower().begins_with(base) and base.length() > best_len:
				best = source.id
				best_len = base.length()
		if best == "":
			errors.append("%s: URL not in the source register: %s" % [ref, url])
		elif not ids.has(best):
			ids.append(best)
	return ids


# ----------------------------------------------------------------- questions

func _build_questions(items: Array, sources: Array, check_date: String) -> Array:
	var url_re := RegEx.create_from_string("https?://[^\\s]+")
	var digit_re := RegEx.create_from_string("\\d")
	var out: Array = []
	for item in items:
		var ref: String = item.ref
		var letter := ref.substr(0, 1)
		if not CATEGORIES.has(letter):
			errors.append("%s: unknown category letter" % ref)
			continue
		for needed in ["age 4", "age 5", "age 6", "practical example", "jurisdiction", "safety note"]:
			if not item.has(needed) or String(item[needed]).strip_edges() == "":
				errors.append("%s: missing '%s'" % [ref, needed])
		var urls: Array = []
		var url_text := String(item.get("urls", item.get("url", "")))
		for m in url_re.search_all(url_text):
			urls.append(m.get_string())
		if urls.is_empty():
			errors.append("%s: no URLs found" % ref)

		# One child-facing answer for ages 4-6: the age-5 wording, unless it
		# contains numerals (figures belong in the grown-ups note), then age 4.
		var age4 := _clean(String(item.get("age 4", "")))
		var age5 := _clean(String(item.get("age 5", "")))
		var age6 := _clean(String(item.get("age 6", "")))
		var basis := "age5"
		var child_text := age5
		if digit_re.search(age5) != null:
			child_text = age4
			basis = "age4_because_age5_has_numerals"

		var number := int(ref.substr(1))
		var category: Array = CATEGORIES[letter]
		var roles: Array = BASE_ROLES.duplicate()
		if CATEGORY_ROLES.has(letter) and not NO_CATEGORY_ROLE_REFS.has(ref):
			roles.append(CATEGORY_ROLES[letter])
		if INFECTION_REFS.has(ref):
			roles.append("infection_prevention")
		if ref == "G3":
			roles.append("immunisation")

		var question_text := String(item.question)
		var kind := question_text.get_slice(" ", 0).to_lower()
		if not ["why", "how", "when", "what"].has(kind):
			kind = "other"

		var related_ids: Array = []
		for related_ref in RELATED.get(ref, []):
			related_ids.append("Q-%s-%03d" % [CATEGORIES[String(related_ref).substr(0, 1)][0], int(String(related_ref).substr(1))])

		out.append({
			"id": "Q-%s-%03d" % [category[0], number],
			"kb_ref": ref,
			"category": category[1],
			"topic": TOPICS.get(ref, "other"),
			"question_kind": kind,
			"question": question_text,
			"alt_phrasings": [],
			"applies_to": ["GB"],
			"sensitivity": "health",
			"answers": [{
				"age_band": AGE_BAND,
				"short_answer": child_text,
				"real_life": _clean(String(item.get("practical example", ""))),
				"child_text_basis": basis,
			}],
			"age_variants_draft": {"4": age4, "5": age5, "6": age6},
			"grown_ups_note": {
				"safety": _clean(String(item.get("safety note", ""))),
				"jurisdiction": _clean(String(item.get("jurisdiction", ""))),
				"source_dates": _clean(String(item.get("source-date note", ""))),
			},
			"related": related_ids,
			"review": {
				"status": "draft",
				"version": 1,
				"sources": _source_ids_for(urls, sources, ref),
				"required_roles": roles,
				"records": [],
				"reviewed_hash": "",
				"next_review_date": "",
				"notes": "Imported from the Yukti UK Health Knowledge Base v1.0 DRAFT (research check %s). Specialist review pending." % check_date,
			},
		})
	return out


# ------------------------------------------------------------- review merging

func _read_existing(path: String, key: String) -> Dictionary:
	var found := {}
	if not FileAccess.file_exists(path):
		return found
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return found
	for item in json.data.get(key, []):
		if typeof(item) == TYPE_DICTIONARY and item.has("id"):
			found[item.id] = item
	return found


## Questions written by hand (origin "hand_written", for example for a new game)
## are not in the knowledge base, so a re-import must not lose them.
func _hand_written(fresh: Array, existing: Dictionary) -> Array:
	var ids := {}
	for item in fresh:
		ids[item.id] = true
	var kept: Array = []
	for id in existing:
		if not ids.has(id) and str(existing[id].get("origin", "")) == "hand_written":
			kept.append(existing[id])
	return kept


## Keep review work already done; never let an edit slip through as approved.
func _merge_reviews(fresh: Array, existing: Dictionary) -> Array:
	var merged: Array = []
	for item in fresh:
		var old: Variant = existing.get(item.id)
		if old != null:
			var old_review: Dictionary = old.get("review", {})
			var worked_on := str(old_review.get("status", "draft")) != "draft" \
					or not (old_review.get("records", []) as Array).is_empty()
			if worked_on:
				if ContentLoader.content_hash(item) == ContentLoader.content_hash(old):
					item["review"] = old_review  # unchanged wording: keep the review record
				else:
					var history: Array = old_review.get("history", [])
					history.append({"records": old_review.get("records", []), "status": old_review.get("status", ""), "version": old_review.get("version", 1)})
					var review: Dictionary = item["review"]
					review["history"] = history
					review["version"] = int(old_review.get("version", 1)) + 1
					review["notes"] = str(review["notes"]) + " Wording changed on re-import; earlier approvals no longer apply."
					print("NOTE: ", item.id, " changed since review; reset to draft (v", review["version"], ").")
		merged.append(item)
	return merged


func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	if file == null:
		errors.append("Cannot write %s" % path)
		return
	file.store_string(JSON.stringify(data, "\t", false) + "\n")
	file.close()
