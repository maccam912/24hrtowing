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
var _vehicle := ""

func restore(saved: Variant) -> void:
	seen.clear()
	if saved is Array:
		for id in saved:
			if id is String and (Terms.ENTRIES.has(id) or (id.begins_with("tow_eye/") and Terms.TOW_EYES.has(id.trim_prefix("tow_eye/")))):
				seen[id] = true
	reset_display()

func reset_display() -> void:
	current_id = ""
	on_screen = false
	_selected = false

func _key(id: String) -> String:
	return "tow_eye/" + _vehicle if id == "tow_eye" and Terms.TOW_EYES.has(_vehicle) else id

func mark_seen(id: String) -> void:
	var key := _key(id)
	if not seen.has(key) and Terms.ENTRIES.has(id):
		seen[key] = true
		learned.emit()

func advance(seconds: float) -> void:
	if on_screen:
		_remaining -= seconds
		if _remaining <= 0.0:
			current_id = ""
			on_screen = false

func select(page: String, source: String, priority: String = "", vehicle := "") -> void:
	if _vehicle != vehicle:
		_vehicle = vehicle
		reset_display()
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
	if next.is_empty() and page.is_empty() and seen.has(_key(current_id)):
		return
	if next != current_id:
		current_id = next
		if not next.is_empty():
			var words := description(page.is_empty()).get_slice_count(" ")
			_remaining = 2.0 + words / 3.0

func description(on_hud: bool) -> String:
	return Terms.field_note(current_id,_vehicle) if on_hud else str(Terms.ENTRIES[current_id].description)

func _first_unseen(ids: Array[String]) -> String:
	for id in ids:
		if not seen.has(_key(id)):
			return id
	return ""
