extends SceneTree

const Game := preload("res://scripts/game.gd")
const CAB_CONTROLS := ["steer_l", "steer_r", "gas", "horn", "brake", "interact", "radio", "talk_in", "map", "slip", "camera", "pause"]
const PAPER_TABS := ["radio", "slip", "map", "fax", "parts", "custody", "field"]
const PAPER_STATE := {
	"in_cab": true, "field_available": true, "custody_text": "Evidence hold",
	"slips": [{}], "faxes": ["First fax", "Second fax"], "can_fax": true,
	"can_order": true, "paid": 1000, "wear": 0.5,
	"fuel": 0.5, "can_refuel": true, "fuel_quote": {"cost":24.0,"fuel_after":1.0},
}

var screen := SubViewport.new()
var game := Game.new()
var desk
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("Touch controls at ", screen.size, " on '", desk.page, "': ", message)

func check_layout(required: Array) -> Dictionary:
	var centers := {}
	var bounds := Rect2(Vector2.ZERO, screen.size)
	# Express physical target sizes at a reference landscape height of 360 dp.
	var minimum := screen.size.y * ((52.0 if desk.page.is_empty() else 48.0) / 360.0)
	var previous: Array[Rect2] = []
	for entry in desk.surface.hit_boxes:
		var box: Rect2 = entry.rect
		var target := Rect2(box.position * desk.surface.unit, box.size * desk.surface.unit)
		check(bounds.encloses(target), entry.id + " extends off-screen")
		check(target.size.x + 0.01 >= minimum and target.size.y + 0.01 >= minimum, entry.id + " is too small")
		if entry.id in ["steer_l", "steer_r"]:
			check(box.size.x > 116 and box.size.y > 145, "The steering area should be larger in both directions")
		for other in previous:
			check(not target.intersects(other), entry.id + " overlaps another target")
		previous.append(target)
		centers[entry.id] = target.get_center()
	for id in required:
		check(centers.has(id), "Missing " + id)
	return centers

func touch(finger: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = point
	event.pressed = pressed
	screen.push_input(event, true)

func drag(finger: int, from: Vector2, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = to
	event.relative = to - from
	screen.push_input(event, true)

func ticks(count: int) -> void:
	for i in count:
		game._physics_process(1.0 / 60.0)

func press_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	screen.push_input(event,true)

func check_shop() -> void:
	var actions := ["buy_fuel","buy_chains","service_winch","buy_snatch_block"]
	check_layout(actions)
	var orders := []
	var record := func(id: String): orders.append(id)
	desk.action.connect(record)
	press_key(KEY_TAB)
	check(desk.surface.hover == "buy_fuel","Tab selects the first available order")
	press_key(KEY_RIGHT)
	check(desk.surface.hover == "buy_chains","Arrow selects the next order")
	press_key(KEY_ENTER)
	check(orders == ["buy_chains"],"Enter submits the displayed equipment order")
	# The real truck is still in the cab, so the refreshed catalog is read-only.
	await process_frame
	press_key(KEY_ENTER)
	check(orders == ["buy_chains"] and desk.page == "parts","A vanished order cannot redirect Enter into a second action")
	desk.action.disconnect(record)
	for id in actions:
		check(id not in desk.surface.key_choices(),"Field copy accepts order "+id)
	desk.update_view(PAPER_STATE)
	await process_frame

func tap_key(id: String) -> void:
	var centers := check_layout([id])
	if not centers.has(id):
		return
	touch(0,centers[id],true)
	touch(0,centers[id],false)
	await process_frame

func check_guidance_pages() -> void:
	var route := "Go west to get back to the road at Alder Cut Rd. Head south on Alder Cut Rd. Take the first right onto Swamp Rd and head west. "
	route += "Take the first left onto County K and head south. Take the first left onto Highway 64 at the co-op and head east. "
	route += "Take the first right onto Kolpack Rd and head south. Take the second left onto Hendricks Rd and head east. Take the first right onto County FF and head south. Look on the left shoulder."
	var procedure := "Pull up with the passenger door clear. Step out and offer the driver a ride."
	desk.road_note = {"title":"Route slip","instruction":route,"maneuver":"ahead"}
	desk.show_document("guidance",PAPER_STATE.merged({"hint_title":"Passenger","hint_action":procedure,"prompt":"Step out of cab."}))
	await process_frame
	check_layout(["close","next_guidance"])
	check(route in desk.surface.paper_copy,"The full route is printed together on the first sheet")
	await tap_key("next_guidance")
	check("Step out of cab." in desk.surface.paper_copy,"The remaining instructions can be read on the next sheet")
	await tap_key("next_guidance")
	check(route in desk.surface.paper_copy,"The final page returns to the route")
	await tap_key("close")
	desk.dismiss()
	await process_frame

func check_sighting_pages() -> void:
	await tap_key("report_sighting")
	for id: String in desk.surface.key_choices():
		check(not id.begins_with("sighting:") and id != "next_sightings","An empty list should reveal no sightings")
	await tap_key("back_to_radio")
	var reports := []
	for i in 4:
		reports.append({"key":str(i),"label":"Observed vehicle %d" % i})
	desk.update_view(PAPER_STATE.merged({"sighting_reports":reports}))
	await process_frame
	await tap_key("report_sighting")
	check_layout(["sighting:0","sighting:1","sighting:2"])
	await tap_key("next_sightings")
	check_layout(["sighting:3","prev_sightings"])
	check("sighting:0" not in desk.surface.key_choices(),"The previous page's targets should be gone")
	await tap_key("prev_sightings")
	check_layout(["sighting:0","sighting:1","sighting:2"])
	await tap_key("back_to_radio")
	check_layout(["report_sighting"])
	desk.update_view(PAPER_STATE)
	await process_frame

func check_radio_transmissions() -> void:
	var dispatch := "Tan four-door sedan on County K by the ginseng frames, west shoulder. Checked and taped. Bring it to storage. Owner left the keys with the deputy. Duda’s drying shed is at N5463."
	desk.update_view(PAPER_STATE.merged({"mode":"available","offer":{"dispatch":dispatch,"number":1002}}))
	await process_frame
	var displayed := PackedStringArray()
	for row in desk.surface.docs.radio_rows:
		displayed.append(row.text)
	check(" ".join(displayed) == dispatch,"The complete offer includes the fire number after the second line")
	check("next_transmission" not in desk.surface.key_choices(),"A short radio exchange fits on one page")

	var calls := [dispatch, {"text":dispatch+" "+dispatch}]
	desk.update_view(PAPER_STATE.merged({"mode":"fieldwork","calls":calls,"case_lead":"Arlene has a new stop.","can_track_lead":true}))
	await process_frame
	check_layout(["directions","toggle_lead","next_transmission"])
	await tap_key("next_transmission")
	check(desk.transmission_page == 1 and desk.page == "radio","A touch opens the rest of a long transmission")
	for i in 5:
		if desk.transmission_page == 0: break
		await tap_key("next_transmission")
	check(desk.transmission_page == 0,"The last radio page returns to the first")
	var extra := {"choice_label":"Take reported tow","dispatch":"Blue sedan on the co-op roof."}
	var crowded := {"mode":"available","offer":{"dispatch":dispatch},"side_offer":extra,"tutorial_available":true,
		"visit_offer":{"id":"parish"},"tracked_lead":"unit","case_lead":"Visit the turnout.",
		"can_track_lead":true,"radio_contact":{"id":"report_unit","label":"Report Unit 38 and rod case"}}
	desk.update_view(PAPER_STATE.merged(crowded))
	await process_frame
	check_layout(["tutorial_tow","respond","take_side","visit_call","directions","report_unit","toggle_lead","next_transmission"])
	displayed.clear()
	for row in desk.surface.docs.radio_rows:
		displayed.append(row.text)
	check(extra.dispatch in " ".join(displayed),"The optional recovery has its own dispatch on a busy radio")
	desk.update_view(PAPER_STATE.merged({"mode":"available","offer":{"dispatch":dispatch},"side_offer":extra,"standstill_offer":true}))
	await process_frame
	check_layout(["standstill_accept","standstill_defer","take_side"])
	desk.update_view(PAPER_STATE)
	await process_frame

func check_turn_caption() -> void:
	var turn := "Take the first right onto Highway 64 at the co-op and head east."
	var caption := "For the landing, go by the two white posts and keep the truck on the bank. Leave the shoulder clear."
	var driving := {"in_cab":true,"truck_stopped":false,"route_cue":turn,"route_maneuver":"right",
		"subtitle":caption,"speaker":"DISPATCH  ·  CONTRACT 1002 ACCEPTED","feedback":"Stay on the highway."}
	desk.update_view(driving)
	await process_frame
	var strips: Array = desk.surface.hud_panels.filter(func(box): return box.size.x > 250.)
	check(strips.size() == 2,"The turn and caption remain visible together with a prompt")
	if strips.size() == 2:
		check(not strips[0].intersects(strips[1]),"The next turn sits clear of the caption")
		for box in strips:
			for key in desk.surface.hit_boxes:
				check(not box.intersects(key.rect),"The turn and caption leave the "+key.id+" control visible")
	game._refresh()
	await process_frame

func check_signed_receipt() -> void:
	var card := {"collected_at":"03:12","owner":"M. Schmidt","from_stall":"FRONT  04","stall":"COLLECTED  03:12"}
	desk.show_document("register_card",{"storage_tag":card})
	await process_frame
	check("Owner release" in desk.surface.paper_copy and "Signed  ·  M. Schmidt    /    FRONT  04" in desk.surface.paper_copy,
		"Owner receipts show the signed release and original stall")
	check_layout(["impound_index","close"])
	desk.dismiss()

func check_ridge_view() -> void:
	desk.term_notes.restore([])
	desk.update_view({"in_cab":false,"job":{"id":"ridge","field_berm":{}},"feedback":"Rear tires are clear. Support them with cribbing or pull back on the grounded pair."})
	await process_frame
	check_layout(["term_lookup","stick","interact"])
	var dim: Vector2 = desk.surface.dim
	var wheels := Rect2(dim*.40,dim*.21)
	for panel in desk.surface.hud_panels:
		check(not panel.intersects(wheels),"Cribbing text leaves the wheel gap and blocks visible")

func check_driving(centers: Dictionary) -> void:
	for interruption in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED]:
		touch(0, centers.steer_l, true)
		touch(1, centers.gas, true)
		desk.notification(interruption)
		check(desk.get_move() == Vector2.ZERO, "Returning to the truck releases both pedals and steering")
	var horn: AudioStreamPlayer3D = game.audio.recovery.driving.horn
	touch(3,centers.horn,true)
	ticks(35)
	check(game.rig.horn_held and horn.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and horn.volume_db>-20.,"The cord holds both roof bells on")
	check(desk.get_move()==Vector2.ZERO,"Pulling the horn leaves the wheel and pedals alone")
	touch(3,centers.horn,false)
	ticks(25)
	check(not game.rig.horn_held and horn.volume_db < -65.,"The horn valve closes after letting go")
	touch(3,centers.horn,true)
	touch(3,centers.horn,false)
	ticks(5)
	check(game.rig.horn_tap>0. and horn.volume_db>-35.,"A quick tap still produces a short blast")
	ticks(18)
	check(not centers.has("reverse"), "The shared pedal should be the only reverse control")
	touch(0, centers.steer_l, true)
	touch(1, centers.gas, true)
	check(desk.get_move() == Vector2(-1, -1), "Steering and gas should work together")
	var actions := []
	var record := func(id: String): actions.append(id)
	desk.action.connect(record)
	touch(2, centers.talk_in, true)
	touch(2, centers.talk_in, false)
	desk.action.disconnect(record)
	check(actions == ["talk_in"] and desk.page.is_empty(), "The directions key asks dispatch directly from the cab")
	check(desk.get_move() == Vector2(-1, -1), "Asking for directions keeps both steering and gas held")
	drag(0, centers.steer_l, centers.steer_r)
	check(desk.get_move() == Vector2(1, -1), "Sliding across the wheel should steer right while holding gas")
	# Start rolling between pressing and releasing the exit latch, before the next HUD redraw.
	touch(2, centers.interact, true)
	ticks(1)
	check(game.rig.speed > 0 and game.rig.speed < 0.2, "The truck should just be creeping forward")
	touch(2, centers.interact, false)
	check(game.rig.in_cab, "Releasing Exit after the wheels start moving should keep the driver in the cab")
	touch(1, centers.gas, false)
	touch(1, centers.brake, true)
	check(desk.brake_held() and desk.get_move() == Vector2.RIGHT, "A press while creeping should brake and preserve steering")
	await process_frame
	check(not check_layout([]).has("interact"), "Exit should be hidden even below one displayed MPH")
	touch(1, centers.brake, false)
	touch(1, centers.gas, true)
	ticks(60)
	var gap: Vector2 = centers.brake.lerp(centers.gas,.5)
	var drift: Vector2 = centers.gas-Vector2(desk.surface.THUMB_WIDTH*.5+2,0)
	drag(1,centers.gas,drift)
	check(desk.get_move()==Vector2(1,-1),"small thumb drift past the edge keeps the accelerator down")
	drag(1,drift,gap)
	check(desk.get_move() == Vector2.RIGHT and not desk.brake_held(),"Sliding off gas coasts without losing steering")
	var rolling: float = game.rig.speed
	drag(1,gap,centers.brake)
	ticks(1)
	check(desk.brake_held() and game.rig.speed < rolling,"Sliding onto the other pedal applies the brake")
	ticks(90)
	drag(1,centers.brake,gap)
	drag(1,gap,centers.brake)
	ticks(15)
	check(game.rig.speed == 0 and desk.brake_held() and desk.get_move() == Vector2.RIGHT,"A slide at rest never selects reverse")
	drag(1,centers.brake,centers.gas)
	ticks(60)
	check(game.rig.speed > 0 and not desk.brake_held(),"Sliding back onto gas accelerates again")
	touch(1, centers.gas, false)
	var forward_speed: float = game.rig.speed
	touch(1, centers.brake, true)
	ticks(1)
	check(game.rig.speed > 0 and game.rig.speed < forward_speed, "The brake should slow a moving truck progressively")
	ticks(90)
	check(game.rig.speed == 0 and desk.brake_held(), "Holding the original brake press should keep the truck parked")
	touch(2, centers.brake, true)
	check(desk.brake_held() and desk.get_move() == Vector2.RIGHT, "Another finger should not re-arm a pedal that is still held")
	touch(2, centers.brake, false)
	touch(1, centers.brake, false)
	touch(1, centers.brake, true)
	touch(2, centers.gas, true)
	check(not desk.brake_held() and desk.get_move() == Vector2.ONE, "Pressing the same pedal again at rest should reverse while steering")
	touch(2, centers.gas, false)
	ticks(45)
	check(game.rig.speed < -0.5, "Holding the new press should continue backing up")
	await process_frame
	check(not check_layout([]).has("interact"), "Exit should be hidden while backing up")
	touch(1, centers.brake, false)
	touch(0, centers.steer_r, false)
	check(desk.get_move() == Vector2.ZERO and not desk.brake_held(), "A pedal or arrow stayed pressed")
	touch(0, centers.map, true)
	touch(0, centers.map, false)
	check(desk.glance, "The plat should stay in lap view while the truck rolls")
	await process_frame
	touch(1, centers.brake, true)
	check(desk.brake_held(), "A fresh press while already backing up should brake")
	ticks(90)
	check(game.rig.speed == 0 and not desk.glance, "Braking in lap view should fully stop the truck before opening the full plat")
	touch(1, centers.brake, false)
	desk.dismiss()
	await process_frame
	var parked := check_layout(["interact"])
	if parked.has("interact"):
		touch(0, parked.interact, true)
		touch(0, parked.interact, false)
		check(not game.rig.in_cab, "Tapping Exit when parked should leave the cab")
		game._action("interact")

func run() -> void:
	root.add_child(screen)
	screen.size = Vector2i(800, 600)
	screen.add_child(game)
	game.set_physics_process(false)
	game._action("play")
	desk = game.desk
	for resolution in [Vector2i(800, 600), Vector2i(2400, 1080)]:
		screen.size = resolution
		game.rig.set_spawn(Vector3(0, 0, 265), PI)
		game._refresh()
		# A screen contact activates the touch interface on headless and desktop builds.
		touch(0, Vector2(screen.size) / 2, true)
		touch(0, Vector2(screen.size) / 2, false)
		await process_frame
		await process_frame
		var centers := check_layout(CAB_CONTROLS)
		if failed:
			break
		await check_driving(centers)
		if failed:
			break
		await check_turn_caption()
		await check_signed_receipt()
		await check_ridge_view()
		await check_guidance_pages()
		desk.update_view(PAPER_STATE)
		for tab in PAPER_TABS:
			touch(0, centers[tab], true)
			touch(0, centers[tab], false)
			await process_frame
			check(desk.page == tab, "Tap did not open " + tab)
			var tabs := PAPER_TABS.duplicate()
			if tab == "map":
				# On the open plat, its tab turns the facing survey sheet.
				tabs[tabs.find("map")] = "turn_plat"
				await tap_key("turn_plat")
				check(desk.east_sheet, "The east sheet can be turned by touch")
				await tap_key("turn_plat")
				check(not desk.east_sheet, "The operator can turn back to Esker")
			centers = check_layout(tabs + ["close"])
			if tab == "radio":
				await check_radio_transmissions()
				await check_sighting_pages()
			elif tab == "parts":
				await check_shop()
			if failed:
				break
		desk.dismiss()
		var foot_state := PAPER_STATE.merged({"in_cab": false, "work_available": true}, true)
		desk.update_view(foot_state)
		await process_frame
		centers = check_layout(["stick", "interact", "work", "pause"])
		check(not centers.has("camera") and not centers.has("horn") and not centers.has("talk_in"), "Cab controls stay in the truck when Brandt steps out")
		if failed:
			break
		touch(0, centers.work, true)
		check(desk.work_held(), "Winch should run while held")
		touch(0, centers.work, false)
		check(not desk.work_held(), "Releasing winch should stop it")
	if not failed:
		print("CHECKS PASSED — landscape touch targets, brake and reverse, stopped-only exit, multitouch steering, winch and paperwork tabs")
	quit(1 if failed else 0)
