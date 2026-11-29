extends SceneTree

const STEP_30 := 1.0 / 30.0
const STEP_60 := 1.0 / 60.0
const GameScene := preload("res://game.tscn")

var game
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("Finale credits: ", message)

func start_shift(snapshot := {}) -> void:
	if game:
		game.free()
	game = GameScene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.saved_data = snapshot.duplicate(true)
	game.dispatch_seed = 22
	game.desk._activate("play")

func snapshot() -> Dictionary:
	game.save()
	return JSON.parse_string(JSON.stringify(game.saved_data))

func key_press(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func tap(button: Button) -> void:
	var event := InputEventScreenTouch.new()
	event.position = button.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func driving_camera() -> bool:
	return game.world_view.get_camera_3d() == game.rig.get_camera()

func step_frames(count: int, step := STEP_30) -> void:
	for i in count:
		game._physics_process(step)

func drain_speech(step := STEP_30, limit := 600) -> void:
	for i in limit:
		if not game.speech_busy():
			return
		game._physics_process(step)

func park_at_esker() -> void:
	# Level forecourt spot facing the two staged cars across the stripe.
	game.rig.in_cab = true
	game.rig.set_spawn(Vector3(-48.0, 0.0, 17.8), PI * 0.5)
	game.rig.stop_motion()

func entered_film(step := STEP_30) -> bool:
	for frame in 1200:
		game._physics_process(step)
		if game.finale.active:
			return true
	return false

func run() -> void:
	start_shift()
	game.completed = 56
	game.campaign.stage = game.Campaign.ORDER.size() - 1
	game._refresh()
	check(not game.state.standstill_offer and driving_camera(), "before filing Angie there is no standstill offer")

	game.campaign.stage = game.Campaign.ORDER.size()
	game._refresh()
	check(game.state.standstill_offer and game.state.story_status == "Story in progress", "after eight filings Arlene offers the Esker Fuel & Food standstill")

	# Deferring takes ordinary rotation while holding the standstill request for later.
	game._action("standstill_defer")
	check(game.mode == "fieldwork" and not game.job.is_empty() and not game.sightings.standstill.is_active(), "Keep me on rotation takes normal work and shelves the standstill")
	game._recovered(game.job.kind)
	if game.mode == "haul":
		game._dropped()
	game.job = {}
	game.mode = "available"
	game._refresh()
	check(game.state.standstill_offer, "standstill offer returns when the truck is free again")

	# Choose cab view before accepting so credits restore the exact chosen view.
	game._action("camera")
	var view: String = game.rig.driving_view
	game._action("standstill_accept")
	check(game.sightings.standstill.phase == "en_route" and is_instance_valid(game.sightings.standstill.car_1), "accepting stages the two parked cars at Esker Fuel & Food")
	check(game.state.story_status == "County standstill" and driving_camera(), "status reflects the active county standstill")

	# Out-of-sight parking gives repositioning guidance without arming the hold.
	game.rig.set_spawn(Vector3(-48.0, 0.0, 17.8), -PI * 0.5)
	game.rig.stop_motion()
	drain_speech(STEP_30, 1200)
	step_frames(15, STEP_30)
	check(game.sightings.standstill.phase == "en_route" and "faces the two parked cars" in game.sightings.standstill.hint_instruction(game), "parking facing away guides repositioning instead of starting the hold")

	# Park properly facing the cars, assemble, and wait for Arlene's instruction.
	park_at_esker()
	step_frames(10, STEP_30)
	check(game.sightings.standstill.phase == "assemble", "parking facing the cars arms county assembly")
	for i in 900:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "hold_1":
			break
	check(game.sightings.standstill.phase == "hold_1" and is_zero_approx(game.sightings.standstill.quiet_time) or game.sightings.standstill.quiet_time < 0.2, "hold timer begins only after Arlene's hold instruction clears")

	# Looking around, steering at rest, and horn do NOT interrupt quiet time.
	game.mouse_motion = Vector2(180.0, -40.0)
	game.rig.horn_tap = 0.15
	for i in 60:
		game._physics_process(STEP_30)
	check(game.sightings.standstill.quiet_time > 1.5, "looking around and sounding horn preserve quiet hold time")

	# Reach first nudge at ~5s (verified at 60 fps as well).
	for i in 600:
		game._physics_process(STEP_60)
		if game.sightings.standstill.phase == "nudge_1":
			break
	check(game.sightings.standstill.phase == "nudge_1", "first nudge starts around 5 seconds in at 60 fps")
	# Save mid-nudge and verify Continue completes just that nudge from its pose.
	step_frames(20, STEP_60)
	var mid_nudge := snapshot()
	start_shift(mid_nudge)
	check(game.sightings.standstill.phase == "nudge_1" and game.sightings.standstill.nudge_1_t > 0.2, "Continue resumes mid-nudge at its saved pose")
	for i in 120:
		game._physics_process(STEP_60)
		if game.sightings.standstill.nudge_1_done:
			break
	check(game.sightings.standstill.nudge_1_done and game.sightings.standstill.phase == "hold_2", "first car finishes rolling half a tire turn across the stripe")
	check(game.sightings.standstill.car_1.position.x < game.sightings.standstill.CAR1_BASE.x - 0.8, "front car visibly crossed the painted white stripe")

	# Stepping out of the cab interrupts only the current interval while keeping nudge 1 spent.
	step_frames(20, STEP_30)
	game.rig.in_cab = false
	step_frames(5, STEP_30)
	var has_correction: bool = "Park it again" in game.subtitle or game.speech_queue.any(func(item): return "Park it again" in str(item.get("words", "")))
	check(game.sightings.standstill.nudge_1_done and game.sightings.standstill.quiet_time == 0.0 and has_correction, "exiting cab resets only the current quiet interval and calls the correction")
	game.rig.in_cab = true
	game.rig.stop_motion()

	# Reach second nudge (~6s quiet after nudge 1).
	for i in 300:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "nudge_2":
			break
	check(game.sightings.standstill.phase == "nudge_2", "second nudge begins after the next quiet stretch")
	for i in 120:
		game._physics_process(STEP_30)
		if game.sightings.standstill.nudge_2_done:
			break
	check(game.sightings.standstill.nudge_2_done and game.sightings.standstill.phase == "final_quiet", "second car shifts sideways and enters the final 8-second quiet stretch")

	# Opening a blocking page pauses the final quiet stretch cleanly.
	step_frames(90, STEP_30)
	var before_pause: float = game.sightings.standstill.quiet_time
	game._action("radio")
	step_frames(90, STEP_30)
	check(is_equal_approx(game.sightings.standstill.quiet_time, before_pause), "opening the radio pauses the hold timer")
	game.desk.dismiss()

	# Leaving the lot releases the county attempt and returns the offer with nudges preserved.
	var before_leave := snapshot()
	game.rig.set_spawn(Vector3(0.0, 0.0, -50.0), 0.0)
	step_frames(5, STEP_30)
	check(not game.sightings.standstill.is_active() and game.sightings.standstill.nudge_1_done and game.sightings.standstill.nudge_2_done, "leaving Esker lot releases the county while preserving spent nudges")
	check(game.sightings.standstill.can_offer(game), "the standstill offer returns after releasing an attempt")

	# Restore right before final hold completion and finish cleanly to departure -> clearing -> credits.
	start_shift(before_leave)
	for i in 600:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "departing":
			break
	check(game.sightings.standstill.phase == "departing" and not game.sightings.is_departed(), "completing the steady final quiet hold starts departure")
	for i in 300:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "clearing":
			break
	check(game.sightings.is_departed() and game.sightings.standstill.phase == "clearing", "departure commits before Arlene clears the county")

	# Test save between departure and all-clear: Continue delivers clearance once, then quiet credits.
	var between_clear := snapshot()
	start_shift(between_clear)
	check(game.sightings.is_departed() and game.sightings.standstill.phase == "clearing", "Continue between departure and clearance stays in clearing")
	check(entered_film(STEP_30), "restored clearing finishes clearance radio and enters credits")
	check(game.finale.radio.text.is_empty(), "restored clearing plays quiet credits")

	# Now run the normal uninterrupted path into credits from the clearing checkpoint.
	start_shift(before_leave)
	check(entered_film(STEP_30), "steady hold proceeds through departure and clearance into credits")
	check(game.finale.active and not driving_camera(), "the finale takes the camera after Arlene clears the road")
	if not game.finale.active:
		finish()
		return
	game._refresh()
	check(game.state.story_status == "Story in progress", "the story stays open while credits are playing")
	var position: Vector3 = game.rig.truck.position
	key_press(KEY_C)
	key_press(KEY_M)
	step_frames(200, STEP_30)
	var credits: Array[String] = []
	for label: Label in game.finale.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.modulate.a > .9:
			credits.append(label.text)
	check("A game by maccam912" in credits and "With help from Astra 6.2" in credits, "both creator credits appear in the shot")
	var camera: Camera3D = game.world_view.get_camera_3d()
	check(camera.is_position_in_frustum(game.sightings.standstill.car_1.global_position + Vector3.UP * 0.5), "credits camera frames the closer car across the stripe")
	check(camera.is_position_in_frustum(game.sightings.standstill.car_2.global_position + Vector3.UP * 0.5), "credits camera frames both staged cars")
	check(game.rig.truck.position.is_equal_approx(position) and game.rig.driving_view == view and game.desk.page.is_empty(), "truck and chosen view stay locked during credits")

	var in_film := snapshot()
	key_press(KEY_ESCAPE)
	check(not game.finale.active and driving_camera() and game.desk.page.is_empty(), "Escape skips directly back to the cab")
	check(game.rig.driving_view == view and game.rig.is_stopped(), "skipping restores the selected driving view safely at rest")
	check(game.state.story_status == "Story complete" and game.sightings.finale_finished(), "skipping credits completes the story indicator")
	var after_skip: Dictionary = game.saved_data.duplicate(true)

	start_shift(in_film)
	check(entered_film(STEP_30), "Continue during the film presents the credits again")
	await process_frame
	if game.finale.active:
		check(game.finale.skip_button.is_visible_in_tree(), "the film offers a touch skip")
		tap(game.finale.skip_button)
		check(not game.finale.active and driving_camera() and not game.desk.is_blocking(), "tapping Skip returns to driving")

	start_shift(in_film)
	check(entered_film(STEP_30), "the saved film can finish unattended")
	step_frames(480, STEP_30)
	check(not game.finale.active and driving_camera() and game.rig.driving_view == view, "the film returns to the chosen view automatically")
	check(game.state.story_status == "Story complete" and game.sightings.finale_finished(), "letting credits finish completes the story indicator")

	check(not bool(game.saved_data.sightings.get("credits_due", true)), "automatic completion saves the finished credits")
	check(not bool(after_skip.sightings.get("credits_due", true)), "skipping writes a completed credits checkpoint")
	start_shift(after_skip)
	step_frames(10, STEP_30)
	check(not game.finale.active and driving_camera() and game.state.story_status == "Story complete", "completed credits stay closed across Continue")
	key_press(KEY_C)
	check(game.rig.driving_view != view, "camera switch works again after credits")
	game._take_rotation()
	check(game.mode == "fieldwork" and not game.job.is_empty(), "ordinary dispatch resumes after credits")
	finish()

func finish() -> void:
	game.free()
	if failures == 0:
		print("CHECKS PASSED — Esker standstill hold, nudges, interruptions, departure, credits, skips, resume and post-departure dispatch")
	quit(int(failures > 0))
