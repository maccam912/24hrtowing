extends SceneTree

const Desk := preload("res://scripts/desk.gd")
const Glossary := preload("res://scripts/glossary_page.gd")
var screen := SubViewport.new()
var desk := Desk.new()
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("Glossary at ", screen.size, ": ", message)

func frames() -> void:
	await process_frame
	await process_frame

func tap(id: String) -> void:
	for entry in desk.surface.hit_boxes:
		if entry.id == id:
			var event := InputEventScreenTouch.new()
			event.position = entry.rect.get_center()*desk.surface.unit
			for pressed in [true,false]:
				event.pressed = pressed
				screen.push_input(event,true)
			await frames()
			return
	check(false,"Missing touch control "+id)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	screen.push_input(event,true)

func check_glossary_targets() -> void:
	var targets: Array[Rect2] = []
	for entry in desk.surface.hit_boxes:
		var r: Rect2 = entry.rect
		check(Rect2(Vector2.ZERO,desk.surface.dim).encloses(r),entry.id+" is outside the page")
		check(r.size.x >= 80 and r.size.y >= 80,entry.id+" is too small for touch")
		for other in targets:
			check(not r.intersects(other),entry.id+" overlaps another target")
		targets.append(r)

func run() -> void:
	root.add_child(screen)
	screen.size = Vector2i(800,600)
	screen.add_child(desk)
	desk.start_play()
	desk.update_view({"in_cab":false,"truck_stopped":true})
	key(KEY_F1)
	await frames()
	check(desk.page=="glossary" and desk.is_blocking(),"F1 pauses roadside work to look up a term")
	key(KEY_F1)
	check(desk.page.is_empty(),"F1 returns to the roadside")
	for resolution in [Vector2i(800,600),Vector2i(2400,1080)]:
		screen.size = resolution
		desk._touch_mode = true
		desk.show_document("parts",desk.state)
		desk._activate("parts_leaf")
		await frames()
		check(desk.parts_page==1,"Shop equipment page is open before reading")
		await tap("term_lookup")
		if not desk.glossary_term.is_empty():
			await tap("glossary_index")
		await tap("glossary_ranges")
		check_glossary_targets()
		var groups: Array = desk.surface.key_choices().filter(func(id: String): return id.begins_with("glossary_jump:"))
		check(groups.size()==mini(Glossary.leaf_count(),Glossary.PER_LEAF),"All alphabetical ranges fit on a single index")
		if groups.is_empty(): break
		await tap(groups.back())
		check(desk.glossary_leaf==groups.back().get_slice(":",1).to_int(),"Final alphabetical range can be reached directly")
		check_glossary_targets()
		await tap("glossary_ranges")
		await tap(groups.front())
		var found := []
		for leaf in Glossary.leaf_count():
			check_glossary_targets()
			for id: String in desk.surface.key_choices():
				if id.begins_with("term:"): found.append(id.trim_prefix("term:"))
			if leaf+1 < Glossary.leaf_count(): await tap("glossary_next")
		check(found==Glossary.Terms.ENTRIES.keys(),"Every term is reachable from the alphabetical pages")
		await tap("term:"+str(found.back()))
		check(desk.glossary_term==found.back(),"Touch opens the indicated definition")
		check_glossary_targets()
		desk.toggle_pause()
		await frames()
		check(desk.page=="glossary" and desk.glossary_term.is_empty(),"Back from an indexed term returns to the same index leaf")
		await tap("close")
		check(desk.page=="parts" and desk.parts_page==1,"Closing restores the exact shop leaf")
		desk.open_glossary("ground_block")
		await frames()
		check(desk.glossary_term=="ground_block","Context lookup opens the requested term directly")
		desk.toggle_pause()
		check(desk.page=="parts" and desk.parts_page==1,"Back from a contextual definition returns directly to its origin")
		desk.dismiss()
		desk.term_notes.restore([])
		desk.show_document("map",{"in_cab":true,"truck_stopped":true})
		await frames()
		await tap("term_lookup")
		check(desk.glossary_term=="fire_plate","The plat's shortcut defines fire numbers")
		await tap("close")
		check(not desk.term_notes.current_id.is_empty(),"The plat has another unread definition")
		desk.toggle_pause()
		await frames()
		check(desk.page.is_empty() and desk.term_notes.current_id.is_empty(),"Putting down the plat leaves its notes on the page")
		desk.show_document("radio",{"mode":"available","in_cab":true,"truck_stopped":true})
		await frames()
		check(desk.term_notes.current_id=="rotation","The offered contract explains the rotation")
		await tap("respond")
		check(desk.page.is_empty() and desk.term_notes.current_id.is_empty(),"Taking a contract clears the radio's definition")
		desk.update_view({"in_cab":false,"truck_stopped":true,"prompt":"Raise the axle, then go to the fax"})
		await frames()
		check(desk.term_notes.current_id.is_empty(),"Everyday words leave the roadside HUD clear")
		for id in ["axle","fax"]:
			check(not Glossary.Terms.ENTRIES.has(id),"The glossary skips " + id)
		desk.update_view({"in_cab":false,"truck_stopped":true,"feedback":"Take the snatch block and set the wheel chocks"})
		await frames()
		check(desk.term_notes.current_id=="snatch_block" and desk.term_notes.on_screen,"A new term in directions still gets a card")
		check(desk.term_notes.seen.has("snatch_block"),"Showing the card retires the term for future encounters")
		desk.term_notes.advance(60.0)
		await frames()
		check(desk.term_notes.current_id.is_empty(),"The same direction does not cycle through definitions")
		desk.term_notes.restore(desk.term_notes.seen.keys())
		desk.update_view({"in_cab":false,"truck_stopped":true,"prompt":"Pin the snatch block in place"})
		await frames()
		check(desk.term_notes.current_id.is_empty(),"An already shown term stays quiet in later directions after restoring")
		desk.update_view({"in_cab":false,"truck_stopped":true,"prompt":"Hook cable to tow eye"})
		await frames()
		check(desk.term_notes.current_id=="tow_eye","The roadside prompt can still introduce its own term")
		var first: String = desk.term_notes.description(true)
		check("facing your truck" in first and "plow" not in first and "tanker" not in first,
			"The sedan note names only this car’s fitting")
		key(KEY_F1)
		await frames()
		check(desk.glossary_term=="tow_eye","The roadside shortcut opens the matching diagram")
		desk.dismiss()
		var plow := {"in_cab":false,"truck_stopped":true,"job":{"id":"stuck_plow"},"prompt":"Use rear eye"}
		desk.update_view(plow)
		await frames()
		check(desk.term_notes.on_screen and "buried blade" in desk.term_notes.description(true),
			"The first plow has its own rear-eye instruction after a sedan")
		var milk := plow.merged({"job":{"id":"milk_tanker"},"prompt":"Hook front eye"},true)
		desk.update_view(milk)
		await frames()
		check(desk.term_notes.on_screen and "milk truck" in desk.term_notes.description(true),
			"The tanker has its own short instruction")
		desk.term_notes.restore(desk.term_notes.seen.keys())
		desk.update_view(plow)
		await frames()
		check(desk.term_notes.current_id.is_empty(),"An already learned plow note stays quiet across Continue")
		desk.update_view({"in_cab":false,"truck_stopped":true,"work_available":true,"working":true,"prompt":"Hold WINCH"})
		await frames()
		check("term_lookup" in desk.surface.key_choices() and not desk.term_notes.on_screen and not desk.term_notes.seen.has("winch"),
			"A running drum folds the definition into a shortcut, without counting it as read")
		desk.term_notes.advance(30.)
		await tap("term_lookup")
		check(desk.glossary_term=="winch","The folded shortcut opens the full winch entry")
		desk.dismiss()
	if not failed:
		print("CHECKS PASSED — touch and keyboard glossary, alphabetical range jumps and return to the current catalog leaf")
	quit(1 if failed else 0)
