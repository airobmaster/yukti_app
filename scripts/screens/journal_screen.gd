extends ScreenBase


func _build() -> void:
	add_header("My Journal")
	var column := add_scroll_column()
	var found := 0
	for activity in ContentStore.activities:
		if SaveStore.is_completed(activity.id):
			found += 1
			var label := Label.new()
			label.text = "%s  (stars: %d)" % [activity.title, SaveStore.stars_for(activity.id)]
			column.add_child(label)
	if found == 0:
		var empty := Label.new()
		empty.text = "Nothing here yet. Go and explore with Yukti!"
		column.add_child(empty)
