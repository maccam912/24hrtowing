extends CanvasLayer

const Addresses := preload("res://scripts/fire_numbers.gd")
const Glossary := preload("res://scripts/glossary_page.gd")
const StoryDebug := preload("res://scripts/story_debug.gd")

signal action(id: String)
signal cab_input
const CAB_CONTACTS := ["look","stick","steer_l","steer_r","gas","coast","reverse","brake","horn","work","camera","spot","interact","talk_in"]

const Surface = preload("res://scripts/desk_surface.gd")

var state: Dictionary = {}
var road_note: Dictionary = {}
var term_notes := preload("res://scripts/term_notes.gd").new()
var page := "title"
var surface: Control
var started := false
var glance := false
var slip_index := -1
var fax_index := -1
var fax_sheet := -1
var fire_leaf := -1
var fire_parcel := ""
var atlas_notes := false
var town_sheet := false
var east_sheet := false
var pencil_open := false
var pencil_tool := "return"
var pencil_point := Vector2.ZERO
var parts_page := 0
var notes_page := 0
var sighting_page := -1
var transmission_page := 0
var guidance_page := 0
var scanner_open := false
var fps := 30
var _touch_mode := false
var _touches: Dictionary = {}
var _held_cab_keys := {}
var _look := Vector2.ZERO
var stick := Vector2.ZERO
var _return_page := ""
var glossary_leaf := 0
var glossary_term := ""
var glossary_ranges := false
var _glossary_return := ""
var _glossary_return_glance := false
var _glossary_return_focus := ""
var _glossary_from_index := false
var rehearsal_enabled := false
var _debug_taps := 0
var _debug_first_tap := 0

func _ready() -> void:
	layer = 10
	_touch_mode = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	surface = Surface.new()
	surface.desk = self
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(dt: float) -> void:
	if term_notes.on_screen and visible and get_window().has_focus() and not is_down("term_lookup"):
		term_notes.advance(dt)
		if not term_notes.on_screen:
			surface.queue_redraw()

func update_view(next_state: Dictionary) -> void:
	if state.get("in_cab",true) != next_state.get("in_cab",true):
		_clear_controls()
	state = next_state
	if glance and state.get("truck_stopped", true):
		glance = false
		_clear_controls()
	if surface:
		surface.queue_redraw()

func is_blocking() -> bool:
	return not page.is_empty() and not glance

func is_title() -> bool:
	return not started

func is_touch_mode() -> bool:
	return _touch_mode

func start_play() -> void:
	started = true
	_change_page("")

func show_document(id: String, next_state: Dictionary) -> void:
	state = next_state
	if id == "glossary":
		open_glossary()
		return
	if id == "guide":
		id = "help"
	if page == id and id not in ["title", "pause"]:
		dismiss()
		return
	if id in ["options", "help", "guidance", "yard_recovery"]:
		_return_page = "pause" if started else "title"
	_change_page(id)
	if id == "slip" and state.get("job",{}).is_empty() and not state.get("pending_slips",[]).is_empty():
		slip_index = state.get("slips",[]).size() + state.pending_slips.size() - 1
	if id in ["map", "slip"] and state.get("in_cab", true) and not state.get("truck_stopped", true):
		glance = true

func dismiss() -> void:
	if page == "glossary":
		page = _glossary_return
		glance = _glossary_return_glance and not state.get("truck_stopped",true)
		_refresh_glossary_controls(_glossary_return_focus)
	elif page in ["options", "help", "guidance", "yard_recovery"]:
		_change_page(_return_page)
	elif page == "visit_call":
		_change_page("radio")
	elif started:
		_change_page("")
	else:
		_change_page("title")

func toggle_pause() -> void:
	if page.is_empty():
		_change_page("pause" if started else "title")
	elif page == "glossary" and _glossary_from_index and not glossary_term.is_empty():
		_activate("glossary_index")
	elif page == "glossary" and glossary_ranges:
		_activate("glossary_index")
	elif page == "radio" and (sighting_page >= 0 or scanner_open):
		_change_page("radio")
	else:
		dismiss()

# Keep the exact slip, radio transmission or shop leaf beneath the booklet.
func open_glossary(term_id := "") -> void:
	if page != "glossary":
		_glossary_return = page
		_glossary_return_glance = glance
		_glossary_return_focus = surface.hover
		glossary_leaf = 0
		page = "glossary"
		glance = false
	_glossary_from_index = false
	glossary_ranges = false
	_select_glossary_term(term_id)

func _select_glossary_term(id: String) -> void:
	glossary_term = id if Glossary.Terms.ENTRIES.has(id) else ""
	if not glossary_term.is_empty():
		glossary_leaf = floori(float(Glossary.Terms.ENTRIES.keys().find(id)) / Glossary.PER_LEAF)
		term_notes.mark_seen(id)
	_refresh_glossary_controls()

func _refresh_glossary_controls(focus := "") -> void:
	term_notes.reset_display()
	_clear_controls()
	surface.hit_boxes.clear()
	surface.hover = focus
	surface.queue_redraw()

func _change_page(id: String) -> void:
	term_notes.reset_display()
	page = id
	pencil_open = false
	fire_leaf = -1
	fire_parcel = ""
	parts_page = 0
	glance = false
	slip_index = -1
	fax_index = -1
	fax_sheet = -1
	sighting_page = -1
	transmission_page = 0
	guidance_page = 0
	scanner_open = false
	_clear_controls()
	if surface:
		surface.hit_boxes.clear()
		surface.hover = ""
		surface.queue_redraw()

func open_fire_index(id: String) -> void:
	town_sheet = false
	east_sheet = false
	pencil_open = false
	fire_parcel = id
	fire_leaf = floori(float(maxi(Addresses.PARCELS.keys().find(id),0))/Addresses.PER_LEAF)
	surface.hover = ""
	surface.hit_boxes.clear()
	surface.queue_redraw()

func pencil_bounds() -> Rect2:
	if town_sheet: return Rect2(Surface.Documents.Pencil.Town.NW,Surface.Documents.Pencil.Town.SE-Surface.Documents.Pencil.Town.NW)
	if east_sheet: return Rect2(Surface.Documents.Pencil.EAST_NW,Surface.Documents.Pencil.EAST_SE-Surface.Documents.Pencil.EAST_NW)
	return Rect2(Surface.Documents.ATLAS_A,Surface.Documents.ATLAS_B-Surface.Documents.ATLAS_A)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		# Android can switch apps before sending the final touch release.
		_clear_controls()

func _clear_controls() -> void:
	term_notes.on_screen = false
	_touches.clear()
	_held_cab_keys.clear()
	stick = Vector2.ZERO
	_look = Vector2.ZERO

func get_move() -> Vector2:
	var direction := stick
	if is_down("steer_l"):
		direction.x -= 1
	if is_down("steer_r"):
		direction.x += 1
	if is_down("reverse"):
		direction.y += 1
	elif is_down("gas"):
		direction.y -= 1
	return direction.limit_length(1.0) if not bool(state.get("in_cab", true)) else direction.clamp(Vector2(-1,-1), Vector2.ONE)

func take_look() -> Vector2:
	var motion := _look
	_look = Vector2.ZERO
	return motion

func parts_labels() -> Array:
	var tabs := ["Fuel & parts","Cab & rig","Yard fittings"]
	if state.get("reserve_offered",false): tabs.append("Diesel reserve")
	if state.get("fleet_offered",false): tabs.append("Fleet keys")
	return tabs

func nozzle_held() -> bool:
	return page in ["bulk_pump","reserve_transfer"] and (is_down("nozzle") or Input.is_physical_key_pressed(KEY_SPACE))

func work_held() -> bool:
	return is_down("work")

func brake_held() -> bool:
	return is_down("brake")

func is_down(id: String) -> bool:
	for contact in _touches.values():
		if contact.id == id:
			return true
	return false

func cab_input_held() -> bool:
	if not _held_cab_keys.is_empty(): return true
	for contact: Dictionary in _touches.values():
		if contact.id in CAB_CONTACTS: return true
	return false

func _input(event: InputEvent) -> void:
	if not surface:
		return
	# Catch taps between physics ticks as well as keys or fingers held at rest.
	# Document and pause controls suspend the scene through the usual page handling.
	if event is InputEventKey:
		if not event.pressed:
			_held_cab_keys.erase(event.physical_keycode)
		elif not is_blocking() and not event.echo and event.keycode not in [KEY_ESCAPE,KEY_R,KEY_M,KEY_J,KEY_TAB,KEY_V,KEY_H,KEY_F1,KEY_F10]:
			_held_cab_keys[event.physical_keycode] = true
			cab_input.emit()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.pressed and not is_blocking():
			if event.button_index < MOUSE_BUTTON_WHEEL_UP:
				_held_cab_keys[-int(event.button_index)] = true
			cab_input.emit()
		else:
			_held_cab_keys.erase(-int(event.button_index))
	if StoryDebug.allowed() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10 and event.ctrl_pressed and event.shift_pressed:
		action.emit("debug:open")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_F1 and event.pressed and not event.echo:
		if page == "glossary":
			dismiss()
		else:
			open_glossary(term_notes.current_id)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		_touch_mode = true
		var point: Vector2 = surface.to_page(event.position)
		if event.pressed and not event.canceled:
			_press(event.index, point)
		else:
			_release(event.index, point, event.canceled)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if _touches.has(event.index):
			_drag(event.index, surface.to_page(event.position), event.relative)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and is_blocking():
		var target: String = surface.hit_at(surface.to_page(event.position))
		if surface.hover != target:
			surface.hover = target
			surface.queue_redraw()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		if is_blocking() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			var point: Vector2 = surface.to_page(event.position)
			if event.pressed:
				_press(-1, point)
			else:
				_release(-1, point)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and is_blocking():
		if pencil_open and page == "map" and surface.hover == "pencil_sheet":
			var direction := Vector2.ZERO
			match event.keycode:
				KEY_LEFT: direction = Vector2.LEFT
				KEY_RIGHT: direction = Vector2.RIGHT
				KEY_UP: direction = Vector2.UP
				KEY_DOWN: direction = Vector2.DOWN
			if direction != Vector2.ZERO:
				var step := (20 if event.shift_pressed else 4) if town_sheet else (100 if event.shift_pressed else 22)
				pencil_point = (pencil_point+direction*step).clamp(pencil_bounds().position,pencil_bounds().end)
				surface.queue_redraw()
				get_viewport().set_input_as_handled()
				return
		var choices: Array = surface.key_choices()
		if event.physical_keycode == KEY_T and page == "radio" and "directions" in choices:
			_activate("directions")
			get_viewport().set_input_as_handled()
			return
		if choices.is_empty():
			return
		var focus := choices.find(surface.hover)
		match event.keycode:
			KEY_DOWN, KEY_RIGHT, KEY_TAB:
				var step := -1 if event.shift_pressed and event.keycode == KEY_TAB else 1
				focus = posmod(focus + step, choices.size()) if focus >= 0 else (0 if step > 0 else choices.size()-1)
			KEY_UP, KEY_LEFT:
				focus = posmod(focus - 1, choices.size()) if focus >= 0 else choices.size()-1
			KEY_ENTER, KEY_KP_ENTER:
				if focus >= 0 or page != "parts":
					_activate(str(choices[maxi(focus,0)]))
					get_viewport().set_input_as_handled()
					return
				# A newly opened catalog or a just-filled order needs a visible selection.
				focus = 0
			_:
				return
		surface.hover = str(choices[focus])
		surface.queue_redraw()
		get_viewport().set_input_as_handled()

func _press(index: int, point: Vector2) -> void:
	if page == "title" and StoryDebug.allowed() and surface.debug_unlock_area.has_point(point):
		_touches[index] = {"id":"debug_knock","origin":point}
		return
	_debug_taps = 0
	var id: String = surface.hit_at(point)
	if id == "brake":
		# Only a fresh press at rest can select reverse.
		if brake_held() or is_down("reverse"):
			return
		if state.get("truck_stopped", true):
			id = "reverse"
	elif id == "interact" and state.get("in_cab", true) and not state.get("truck_stopped", true):
		return
	elif id.is_empty():
		if is_blocking():
			return
		id = "look"
	if not is_blocking() and id in CAB_CONTACTS: cab_input.emit()
	if id == "horn": action.emit("horn")
	_touches[index] = {"id": id, "origin": point}
	if id == "stick":
		stick = surface.stick_input(point)
	surface.queue_redraw()

func _drag(index: int, point: Vector2, relative: Vector2) -> void:
	var contact: Dictionary = _touches[index]
	if contact.id == "look":
		_look += relative
	elif contact.id in ["steer_l","steer_r"]:
		var side: String = surface.hit_at(point)
		if side in ["steer_l","steer_r"] and side != contact.id:
			contact.id = side
			surface.queue_redraw()
	elif contact.id in ["gas","coast","brake","reverse"]:
		# A pedal contact stays a pedal contact across the gap. A slide
		# onto BRAKE always brakes, even if the truck coasted to a stop.
		var pedal: String = surface.hit_at(point)
		if pedal.is_empty() and contact.id != "coast":
			# Absorb small slips at a pedal edge. Leave the middle of the
			# gap neutral and always give the other pedal immediate priority.
			var held: String = "brake" if contact.id=="reverse" else contact.id
			for target in surface.hit_boxes:
				if target.id == held and target.rect.grow(surface.THUMB_GAP/3.).has_point(point):
					return
		if pedal == "brake" and contact.id == "reverse": return
		if pedal not in ["gas","brake"]: pedal = "coast"
		if pedal != contact.id:
			contact.id = pedal
			surface.queue_redraw()
	elif contact.id == "nozzle" and surface.hit_at(point) != "nozzle":
		_touches.erase(index)
	elif contact.id == "stick":
		stick = surface.stick_input(point)
		surface.queue_redraw()

func _release(index: int, point: Vector2, canceled := false) -> void:
	if not _touches.has(index):
		return
	var id: String = _touches[index].id
	_touches.erase(index)
	if id == "debug_knock":
		if not canceled and page == "title" and surface.debug_unlock_area.has_point(point):
			var now := Time.get_ticks_msec()
			if _debug_taps == 0 or now - _debug_first_tap > 5000:
				_debug_first_tap = now
				_debug_taps = 0
			_debug_taps += 1
			if _debug_taps == 7:
				_debug_taps = 0
				action.emit("debug:open")
		else:
			_debug_taps = 0
		return
	if id == "stick":
		stick = Vector2.ZERO
	elif not canceled and id == surface.hit_at(point) and id not in ["steer_l", "steer_r", "gas", "reverse", "brake", "horn", "work", "look"]:
		if id == "pencil_sheet":
			pencil_point = surface.docs.pencil_projection.affine_inverse() * point
			surface.hover = id
		_activate(id)
	surface.queue_redraw()

func _activate(id: String) -> void:
	if id.begins_with("debug:"):
		action.emit(id)
		return
	if id.begins_with("term:") and page == "glossary":
		_glossary_from_index = true
		_select_glossary_term(id.trim_prefix("term:"))
		return
	if id.begins_with("glossary_jump:") and page == "glossary":
		glossary_leaf = clampi(id.get_slice(":",1).to_int(),0,Glossary.leaf_count()-1)
		glossary_ranges = false
		_refresh_glossary_controls()
		return
	match id:
		"glossary":
			open_glossary()
		"term_lookup":
			open_glossary(term_notes.current_id)
		"glossary_index":
			var focus := "glossary_ranges" if glossary_ranges else "term:" + glossary_term
			glossary_term = ""
			glossary_ranges = false
			_refresh_glossary_controls(focus)
		"glossary_ranges":
			glossary_ranges = true
			_refresh_glossary_controls()
		"glossary_prev", "glossary_next":
			glossary_leaf = clampi(glossary_leaf + (-1 if id == "glossary_prev" else 1),0,Glossary.leaf_count()-1)
			_refresh_glossary_controls(id)
		"play":
			start_play()
			action.emit("play")
		"privacy":
			OS.shell_open("https://raw.githubusercontent.com/maccam912/24hrtowing/main/PRIVACY.md")
		"close":
			dismiss()
		"pause":
			toggle_pause()
		"guidance":
			action.emit("guidance")
		"next_guidance":
			guidance_page += 1
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"yard_recovery":
			if page == "pause" and state.get("can_recover_to_yard",false):
				show_document(id,state)
		"return_deputy_call","told_open","told_closed","cab_heat","blower_off","blower_low","blower_high","window_latch","confirm_yard_recovery","settings_anchors","settings_prompts","settings_tow_guidance":
			action.emit(id)
		"title":
			started = false
			_change_page("title")
			action.emit("title")
		"options", "help", "map", "slip", "radio", "fax", "custody", "field", "parts":
			show_document(id, state)
		"toggle_lead":
			_change_page("")
			action.emit(id)
		"respond", "directions", "send_fax":
			_change_page("")
			action.emit({"respond":"rotation", "directions":"talk_in", "send_fax":"fax"}[id])
		"tutorial_tow", "report_unit", "take_case", "ask_farm", "report_farm", "take_detail", "report_detail", "report_notes", "talk_tou", "tou_0", "tou_1", "tou_2", "tou_3", "tou_4", "tou_5", "tou_6", "tou_7", "mail_reply_menu", "mail_reply_road", "mail_reply_twice", "mail_reply_mail", "standstill_accept", "standstill_defer", "roadside_fuel":
			_change_page("")
			action.emit(id)
		"open_scanner","close_scanner":
			scanner_open = id == "open_scanner"
			surface.hover = ""
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"scanner_highway","scanner_sheriff","scanner_garage","scanner_off","buy_scanner":
			action.emit(id)
		"report_sighting", "back_to_radio", "prev_sightings", "next_sightings":
			match id:
				"report_sighting": sighting_page = 0
				"back_to_radio": sighting_page = -1
				"prev_sightings": sighting_page -= 1
				"next_sightings": sighting_page += 1
			surface.hover = ""
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"next_transmission":
			transmission_page += 1
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"mark_sketch":
			atlas_notes = true
			notes_page = 0
			action.emit(id)
		"parts_leaf", "parts_prev":
			parts_page = posmod(parts_page + (1 if id == "parts_leaf" else -1),parts_labels().size())
			surface.hover = ""
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"west_accept","west_sign_pickup","west_sign_release","west_archive","west_archive_prev","west_archive_next","west_current","impound_prev", "impound_next", "impound_index", "impound_0", "impound_1", "impound_2":
			action.emit(id)
		"turn_town":
			town_sheet = not town_sheet
			surface.hover = ""
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"turn_plat":
			town_sheet = false
			east_sheet = not east_sheet
			pencil_open = false
			fire_leaf = -1
			surface.hover = ""
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"fire_index":
			if fire_leaf < 0:
				open_fire_index("")
			else:
				fire_leaf = -1
				surface.queue_redraw()
		"fire_next":
			fire_leaf = (fire_leaf+1)%ceili(float(Addresses.PARCELS.size()) / Addresses.PER_LEAF)
			surface.queue_redraw()
		"visit_call":
			if not (state.get("visit_offer",{}) as Dictionary).is_empty():
				show_document("visit_call",state)
		"take_visit","pass_visit","report_visit","guided_rotation","take_side":
			_change_page("")
			action.emit(id)
		"read_fire_plate", "talk_in":
			action.emit(id)
		"plat_pencil":
			fire_leaf = -1
			pencil_open = not pencil_open
			pencil_point = pencil_point.clamp(pencil_bounds().position,pencil_bounds().end)
			surface.hover = "pencil_sheet" if pencil_open else ""
			surface.hit_boxes.clear()
			surface.queue_redraw()
		"pencil_vehicle", "pencil_lights", "pencil_return", "pencil_erase":
			pencil_tool = id.trim_prefix("pencil_")
			surface.hover = "pencil_sheet"
			surface.queue_redraw()
		"pencil_sheet":
			if pencil_open and page == "map" and not glance:
				action.emit("pencil_mark")
		"atlas_notes":
			if not atlas_notes:
				notes_page = 0
				atlas_notes = true
			elif (notes_page+1)*Surface.Documents.NOTES_PER_PAGE < state.get("pencil_notes",[]).size():
				notes_page += 1
			else:
				atlas_notes = false
			surface.queue_redraw()
		"prev_slip", "next_slip":
			var count: int = state.get("slips", []).size() + state.get("pending_slips", []).size()
			var order := -1 if id == "prev_slip" else 1
			slip_index = posmod(slip_index + 1 + order, count + 1) - 1
			surface.queue_redraw()
		"fax_sheet":
			fax_sheet += 1
			surface.queue_redraw()
		"prev_fax", "next_fax":
			var archive: Array = state.get("faxes", [])
			if not archive.is_empty():
				var current := archive.size()-1 if fax_index < 0 else fax_index
				fax_index = posmod(current + (-1 if id == "prev_fax" else 1), archive.size())
				fax_sheet = -1
				surface.queue_redraw()
		"settings_30", "settings_60":
			fps = 30 if id == "settings_30" else 60
			action.emit(id)
			surface.queue_redraw()
		"tank_main", "tank_reserve", "buy_rollback", "buy_aux_tank", "buy_reserve_fuel", "buy_second_winch", "buy_west_hold", "buy_west_lot", "buy_yard_pump", "spot", "buy_mirrors", "buy_lamps", "interact", "camera", "quit", "buy_fuel", "buy_chains", "buy_snatch_block", "service_winch":
			action.emit(id)
		_:
			if page == "radio" and sighting_page >= 0 and id.begins_with("sighting:"):
				_change_page("")
				action.emit(id)
