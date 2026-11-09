extends SceneTree
## Review status of all content, and consistency checks between the files.
##
##   godot --headless --path . -s tools/review_report.gd
##   godot --headless --path . -s tools/review_report.gd -- --stamp Q-HYGIENE-001
##
## Exit code 1 if anything is broken: an approved item with an incomplete or
## outdated review record, a reference to something that does not exist, a
## file that fails to load, or review dates that have passed.
##
## --stamp <id> records "this is the wording the reviewers approved" (the
## reviewed_hash). Run it only after every required reviewer has signed off in
## the item's review.records; any later edit to the wording voids the approval.

const QUESTIONS := "res://data/content/questions.json"
const FILES := [
	["res://data/content/activities.json", "activities", ["id", "title", "mechanic"]],
	[QUESTIONS, "questions", ["id", "question", "answers"]],
	["res://data/content/dialogue.json", "lines", ["id", "text"]],
]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "--stamp":
		quit(_stamp(args[1]))
		return

	var today := Time.get_date_string_from_system()
	var counts := {}
	var waiting := []
	var broken := []
	var overdue := []
	var role_pending := {}
	var load_errors := []
	var by_file := {}
	for spec in FILES:
		var loaded := ContentLoader.load_items(spec[0], spec[1], spec[2])
		load_errors.append_array(loaded.errors)
		by_file[spec[1]] = loaded.items
		for item in loaded.items:
			var status := ContentLoader.status_of(item)
			counts[status] = counts.get(status, 0) + 1
			var problems := ContentLoader.review_problems(item)
			if not problems.is_empty():
				broken.append("%s (%s): %s" % [item.id, spec[1], ", ".join(problems)])
			overdue.append_array(ContentLoader.due_problems(item, today).map(func(p: String) -> String: return "%s: %s" % [item.id, p]))
			if status != "approved" and status != "retired":
				waiting.append("[%s] %s: %s  (%s)" % [status, spec[1], item.id, item.get("sensitivity", "general")])
			var review: Variant = item.get("review")
			if typeof(review) == TYPE_DICTIONARY:
				for role in review.get("required_roles", []):
					if not ContentLoader.has_approval(review.get("records"), str(role)):
						if not role_pending.has(role):
							role_pending[role] = []
						role_pending[role].append(item.id)

	var sources := ContentLoader.load_items("res://data/content/sources.json", "sources", ["id", "organisation", "title", "url"])
	load_errors.append_array(sources.errors)
	var regions := ContentLoader.load_items("res://data/content/regions.json", "regions", ["id", "name"])
	load_errors.append_array(regions.errors)
	var cross := ContentLoader.cross_problems(by_file.get("questions", []), sources.items, by_file.get("activities", []))
	var region_ids := []
	for r in regions.items:
		region_ids.append(r.id)
	for q in by_file.get("questions", []):
		for region in q.get("applies_to", []):
			if not region_ids.has(region):
				cross.append("%s applies to unknown region '%s'" % [q.id, region])

	print("== Review report (%s) ==" % today)
	for status in ContentLoader.STATUSES:
		print("%-14s %d" % [status, counts.get(status, 0)])
	print("sources        %d    regions %s" % [sources.items.size(), region_ids])

	print("\n-- Reviews still needed, by role --")
	var roles := role_pending.keys()
	roles.sort()
	for role in roles:
		print("%-26s %d item(s)" % [role, role_pending[role].size()])
	if roles.is_empty():
		print("(none)")

	print("\n-- Waiting for review / changes --")
	for line in waiting:
		print(line)
	_print_section("Review record problems", broken)
	_print_section("Reviews overdue", overdue)
	_print_section("Broken references", cross)
	_print_section("Load errors", load_errors)
	var failed := not broken.is_empty() or not overdue.is_empty() or not cross.is_empty() or not load_errors.is_empty()
	quit(1 if failed else 0)


func _print_section(title: String, lines: Array) -> void:
	if lines.is_empty():
		return
	print("\n-- %s --" % title)
	for line in lines:
		print(line)


## Rewrites questions.json with the item's current wording fingerprint.
func _stamp(question_id: String) -> int:
	var path := ProjectSettings.globalize_path(QUESTIONS)
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		printerr("Cannot read ", path)
		return 1
	var data: Dictionary = json.data
	for item in data.get("questions", []):
		if item.get("id") == question_id:
			var review: Dictionary = item["review"]
			var roles: Array = review.get("required_roles", [])
			for role in roles:
				if not ContentLoader.has_approval(review.get("records"), str(role)):
					printerr("Not stamped: no complete approval from '%s' in %s's review.records" % [role, question_id])
					return 1
			review["reviewed_hash"] = ContentLoader.content_hash(item)
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string(JSON.stringify(data, "\t", false) + "\n")
			file.close()
			print("Stamped ", question_id, " (", str(review["reviewed_hash"]).substr(0, 12), "...). Set review.status to \"approved\" when ready.")
			return 0
	printerr("No such question: ", question_id)
	return 1
