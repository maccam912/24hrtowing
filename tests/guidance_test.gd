extends SceneTree

const Game := preload("res://scripts/game.gd")

# Record the actual text submitted by the HUD and menus, including fitted labels.
class Transcript extends "res://scripts/desk_surface.gd":
	var words := PackedStringArray()

	func text(_at: Vector2, value: String, _font: Font, _px: int, _colour: Color, _width := -1.0, _align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		words.append(value)

	func multiline(_at: Vector2, value: String, _font: Font, _px: int, _colour: Color, _width: float, _lines := -1, _align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		words.append(value)

var game := Game.new()
var surface := Transcript.new()
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("Guidance on '", game.desk.page, "': ", message)

func check_text(words: String, visible: bool) -> void:
	check(not words.is_empty() and ("\n".join(surface.words).contains(words) == visible),
		("Missing text: " if visible else "Unexpected text: ") + words)

func check_driving_directions(words: String) -> void:
	check(not words.is_empty(), "Dispatch should give a driving direction")
	for detail: String in [game.job.plate,game.job.vehicle]:
		check(words.findn(detail) < 0,"Driving directions repeated the ticket detail “" + detail + "”: " + words)

func redraw() -> void:
	surface.words.clear()
	surface.queue_redraw()
	await process_frame
	await process_frame

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	for pressed in [true, false]:
		event.pressed = pressed
		root.push_input(event, true)

func tap(id: String) -> void:
	for box in surface.hit_boxes:
		if box.id == id:
			var event := InputEventScreenTouch.new()
			event.position = box.rect.get_center() * surface.unit
			for pressed in [true, false]:
				event.pressed = pressed
				root.push_input(event, true)
			await redraw()
			return
	check(false, "Missing touch control " + id)

func run() -> void:
	root.add_child(game)
	game.set_physics_process(false)
	game.desk.surface.free()
	game.desk.surface = surface
	surface.desk = game.desk
	game.desk.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await redraw()
	key(KEY_ENTER)
	await redraw()
	var first_step: String = game.state.hint_action
	check_text(first_step, false)
	check_text(game.subtitle, true)
	key(KEY_ESCAPE)
	await redraw()
	check_text("STORY IN PROGRESS", true)
	check_text("File 5 more regular job slips at the yard fax for the next lead.", true)
	for i in surface.key_choices().size():
		key(KEY_TAB)
		if surface.hover == "guidance":
			break
	key(KEY_ENTER)
	await redraw()
	check(game.desk.page == "guidance", "The pause menu should open job guidance by keyboard")
	check_text(first_step, true)
	var before: float = game.shift_seconds
	game._physics_process(1.0)
	check(game.shift_seconds == before, "The shift clock should stop while reading")
	key(KEY_ESCAPE)
	check(game.desk.page == "pause", "Back should return to the pause menu")
	key(KEY_ESCAPE)

	key(KEY_R)
	await redraw()
	check(game.desk.page == "radio" and game.job.is_empty(), "R opens the transceiver without taking a contract")
	check_text("Report a sighting", true)
	check_text("STORY IN PROGRESS", true)
	# Select the ordinary call to check its quieter HUD.
	for i in surface.key_choices().size():
		key(KEY_TAB)
		if surface.hover == "respond":
			break
	key(KEY_ENTER)
	await redraw()
	check(game.rig.beacon_target.is_equal_approx(game.rig.job_site), "Accepting an ordinary job selects its pickup for proximity guidance")
	var route := str(game._road_note().get("instruction", ""))
	var procedure := str(game.state.progress)
	check_driving_directions(route)
	check_text(route, false)
	check_text(procedure, false)
	# First contact enables the touch HUD on a desktop or headless runner.
	var contact := InputEventScreenTouch.new()
	contact.position = root.get_visible_rect().get_center()
	for pressed in [true, false]:
		contact.pressed = pressed
		root.push_input(contact, true)
	await redraw()
	await tap("pause")
	check_text("STORY IN PROGRESS", true)
	await tap("guidance")
	check_text(route, true)
	check_text(procedure, true)
	await tap("close")
	await tap("close")
	check_text(route, false)

	game.rig.in_cab = false
	game.rig.foot = game.FAX + Vector3.BACK
	game.rig.update_eyes()
	game.rig.show_note("Cable slipped", 2.0)
	game._refresh()
	await redraw()
	var nearby := str(game.state.prompt)
	check_text(nearby, false)
	check_text(game.rig.info, true)
	await tap("pause")
	await tap("guidance")
	check_text(nearby, true)
	check_text(route, false)
	check_text(game.job.plate, true)
	await tap("close")
	await tap("close")

	game.rig.in_cab = true
	game.rig.set_spawn(game.rig.job_site + Vector3.BACK * 12.0)
	check(game.rig.beacons_active(), "Approaching the pickup should flash the wrecker's amber beacons")
	game.rig.driving_view = "cab"
	game._refresh()
	await redraw()
	check_text("BEACONS", true)
	game.rig.set_spawn(game.rig.job_site + Vector3.BACK * 100.0)
	game._refresh()
	await redraw()
	check_text("BEACONS", false)
	game.rig.set_spawn(game.rig.job_site + Vector3.BACK * 12.0)
	key(KEY_T)
	check_driving_directions(game.subtitle)
	await check_pending_fax()
	var field: Dictionary = game.Dispatch.impossible(3,"level_field_car",Vector3(367,0,180),"farm","Kolpack Rd","west hay strip","Follow Kolpack south.")
	game.accept(field)
	game.rig.set_spawn(Vector3(-100,0,0),-PI/2)
	game._refresh()
	await redraw()
	await tap("talk_in")
	var from_highway := game.subtitle
	check(game.desk.page.is_empty() and "Highway 64" in from_highway and "Kolpack" in from_highway and "right" in from_highway,
		"One tap from the driving HUD should give the turn off 64 and the side of the pickup")
	check_driving_directions(from_highway)
	var highway_cue := str(game.state.get("route_cue",""))
	check(not highway_cue.is_empty(),"The directions shortcut starts the live cab cue")
	game.rig.set_spawn(Vector3(400,0,80),PI)
	game.sub_time = 0.0
	game.rig.info_timer = 0.0
	game._survey()
	game._refresh()
	var on_kolpack := str(game.state.get("route_cue",""))
	check(not on_kolpack.is_empty() and on_kolpack != highway_cue and "Highway 64" not in on_kolpack,
		"The cab cue updates after turning onto Kolpack without asking dispatch again")
	await redraw()
	check_text(on_kolpack,true)
	key(KEY_T)
	check("Highway 64" not in game.subtitle and "right" in game.subtitle,
		"Requesting directions on the final road should give the side ahead")
	game.rig.set_spawn(Vector3(400,0,140),PI)
	game.sub_time = 0.0
	game._survey()
	check(is_instance_valid(game.pickup_triangle) and is_equal_approx(game.pickup_triangle.position.x,394.8),"field pickup has a visible triangle at the road edge on the car's side")
	check("west shoulder" in game.subtitle and "90 feet" in game.subtitle,"dispatch calls the true shoulder and distance beyond it")
	key(KEY_R)
	await redraw()
	key(KEY_T)
	check_driving_directions(game.subtitle)
	check(game.desk.page.is_empty() and "right" in game.subtitle and "triangle" in game.subtitle,
		"The radio shortcut returns to the cab with the triangle on the southbound truck's right")
	game.rig.phase = "flared"
	game._refresh()
	check(not game.pickup_triangle.visible,"the roadside triangle clears after the operator marks the scene")
	game.sightings._record("shoulder_car",Vector3(585,0,6),0.,game.completed,0.,"Highway 64")
	game.accept(game.sightings.recovery_offer(5,game.county))
	key(KEY_T)
	check_driving_directions(game.subtitle)
	check("Highway 64" in game.subtitle and game.subtitle.findn("sedan") < 0,
		"The aftermath ticket's vehicle description should not become a spoken landmark")
	game.accept(game.campaign.ticket(1002,"mail"))
	key(KEY_T)
	check_driving_directions(game.subtitle)
	game.rig.phase = "loaded"
	game.mode = "haul"
	key(KEY_T)
	check(game.rig.dropoff.sign in game.subtitle and game.job.plate not in game.subtitle,
		"A loaded truck should get delivery directions")
	game.free()
	await process_frame
	if not failed:
		print("CHECKS PASSED — keyboard and touch pause guidance, route, recovery steps and nearby actions")
	quit(int(failed))

func check_pending_fax() -> void:
	game._recovered("ditch")
	game.rig.in_cab = false
	game.rig.foot = game.rig.get_truck_position()
	game._refresh()
	await tap("pause")
	await tap("guidance")
	check_text("green desk inside OFFICE / FAX",true)
	check_text("another call on the cab radio",true)
	await tap("close")
	await tap("close")
	key(KEY_J)
	await redraw()
	await tap("fax")
	check_text("OUTBOX   /   1 slip to file",true)
	check_text("OFFICE / FAX",true)
	check_text("TOW BAN",true)
	check_text("Fax slip",false)
	await tap("close")

	game.rig.foot = game.County.Sites.OFFICE_DOOR + Vector3.FORWARD
	game._refresh()
	check("OFFICE / FAX door" in game.state.hint_action,"A returning operator can identify the correct yard doorway")
	game.rig.foot = game.County.Sites.OFFICE_DOOR + Vector3.BACK
	game._refresh()
	check("face the fax machine" in game.state.hint_action,"Inside the office the hint identifies the desk")
	game.rig.foot = game.FAX + Vector3.FORWARD
	game.rig.update_eyes()
	game._refresh()
	check("Tap USE" in game.state.hint_action,"The last step names the physical fax control")
	key(KEY_J)
	await redraw()
	await tap("fax")
	check_text("OUTBOX   /   1 slip ready to send",true)
	await tap("send_fax")
	check_text("OUTBOX",false)
	check_text("Slip 1001 filed",true)
	check(game.pending_slips.is_empty(),"Sending from the outbox clears it")
	await tap("close")
	game.rig.in_cab = true
	game._refresh()
