extends RefCounted
## Tracks only definitions the operator has had time to read, or opened by hand.
const Terms := preload("res://scripts/towing_terms.gd")

var seen := {}
var current_id := ""
var on_screen := false
var _remaining := 0.0
var _page := ""
var _source := ""
var _priority := ""
var _matches: Array[String] = []
var _priority_matches: Array[String] = []

func restore(saved: Variant) -> void:
	seen.clear()
	if saved is Array:
		for id in saved:
			if id is String and Terms.ENTRIES.has(id):
				seen[id] = true
	reset_display()

func reset_display() -> void:
	current_id = ""
	on_screen = false

func mark_read(id: String) -> void:
	if Terms.ENTRIES.has(id):
		seen[id] = true
	if current_id == id:
		reset_display()

func advance(seconds: float) -> void:
	if on_screen:
		_remaining -= seconds
		if _remaining <= 0.0:
			mark_read(current_id)

func select(page: String, source: String, priority: String = "") -> void:
	# If the operator stows a cramped sheet, its unread note can unfold in the
	# world view. A new nearby action still takes priority.
	if page != _page and not page.is_empty():
		reset_display()
	_page = page
	on_screen = false
	if priority != _priority:
		_priority = priority
		_priority_matches = Terms.matching_ids(priority)
	if source != _source:
		_source = source
		_matches = Terms.matching_ids(source)
	var next := _first_unread(_priority_matches)
	if next.is_empty():
		next = _first_unread(_matches)
	# On foot a turn of the head can hide the prompt before its note can be read.
	if next.is_empty() and page.is_empty():
		return
	if next != current_id:
		current_id = next
		if not next.is_empty():
			var words := str(Terms.ENTRIES[next].description).get_slice_count(" ")
			_remaining = 2.0 + words / 3.0

func _first_unread(ids: Array[String]) -> String:
	if current_id in ids:
		return current_id
	for id in ids:
		if not seen.has(id):
			return id
	return ""
