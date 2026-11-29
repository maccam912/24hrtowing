extends RefCounted
## Retire a definition as soon as its note is shown or it is opened by hand.
const Terms := preload("res://scripts/towing_terms.gd")

signal learned

var seen := {}
var current_id := ""
var on_screen := false
var _remaining := 0.0
var _source := ""
var _priority := ""
var _matches: Array[String] = []
var _priority_matches: Array[String] = []
var _selected := false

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
	_selected = false

func mark_seen(id: String) -> void:
	if not seen.has(id) and Terms.ENTRIES.has(id):
		seen[id] = true
		learned.emit()

func advance(seconds: float) -> void:
	if on_screen:
		_remaining -= seconds
		if _remaining <= 0.0:
			current_id = ""
			on_screen = false

func select(page: String, source: String, priority: String = "") -> void:
	var context_changed := not _selected
	if priority != _priority:
		_priority = priority
		var matches := Terms.matching_ids(priority)
		context_changed = context_changed or matches != _priority_matches
		_priority_matches = matches
	if source != _source:
		_source = source
		var matches := Terms.matching_ids(source)
		context_changed = context_changed or matches != _matches
		_matches = matches
	# Stay with one note for these directions, even after its card times out.
	if not context_changed or current_id in _priority_matches:
		return
	_selected = true
	var next := _first_unseen(_priority_matches)
	if next.is_empty():
		if current_id in _matches:
			return
		next = _first_unseen(_matches)
	# Finish showing a roadside note if the driver glances away from its prompt.
	if next.is_empty() and page.is_empty() and seen.has(current_id):
		return
	if next != current_id:
		current_id = next
		if not next.is_empty():
			var words := str(Terms.ENTRIES[next].description).get_slice_count(" ")
			_remaining = 2.0 + words / 3.0

func _first_unseen(ids: Array[String]) -> String:
	for id in ids:
		if not seen.has(id):
			return id
	return ""
