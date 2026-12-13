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

func shot_frames(point: Vector3) -> bool:
	var camera: Camera3D = game.world_view.get_camera_3d()
	return not driving_camera() and camera.is_position_in_frustum(point)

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

func entered_film(step := STEP_30, clearance: Array = []) -> bool:
	var previous_tag := ""
	for frame in ceili(65. / step):
		game._physics_process(step)
		var tag: String = game.current_speech_tag
		if tag != previous_tag and tag.begins_with("standstill_clear_"):
			clearance.append([game.speaker, game.subtitle])
		previous_tag = tag
		if game.finale.active:
			return true
	return false

func check_parked_inputs() -> void:
	var hold = game.sightings.standstill
	for key: Key in [KEY_A, KEY_B, KEY_C]:
		step_frames(45)
		var at: float = hold.quiet_time
		key_press(key)
		step_frames(1)
		check(hold.phase == "final_quiet" and hold.quiet_time > at and hold.recheck_time < 0.,
			"a parked %s keypress leaves the sweep running" % OS.get_keycode_string(key))
	key_press(KEY_C) # Restore the original driving preference.
	step_frames(45)
	var before_touch: float = hold.quiet_time
	var touch := InputEventScreenTouch.new()
	touch.position = root.get_visible_rect().get_center()
	touch.pressed = true
	root.push_input(touch, true)
	step_frames(45)
	check(hold.phase == "final_quiet" and hold.quiet_time > before_touch+1.4 and hold.recheck_time < 0.,
		"holding a finger on the view leaves a parked truck eligible")
	touch.pressed = false
	root.push_input(touch, true)
	game.mouse_motion = Vector2(16,-10)
	step_frames(1)
	check(hold.quiet_time > before_touch+1.5 and driving_camera(), "the player can look from the cab without restarting the sweep")

func check_inspection() -> void:
	var hold = game.sightings.standstill
	var last_exposure := 0.
	for index in 5:
		if index == 3:
			var before_resume: float = hold.quiet_time
			var seen_at: Vector3 = hold.lights.focus_point()
			start_shift(snapshot())
			hold = game.sightings.standstill
			step_frames(1)
			check(absf(hold.quiet_time - before_resume) <= .05 and hold.lights.focus_point().distance_to(seen_at) < .3,
				"Continue resumes the same sweep halfway through the inspection")
		var at_seconds := 12. + index * 10.
		step_frames(roundi((at_seconds - hold.quiet_time) / STEP_30))
		var vehicles: Array = [hold.car_1, hold.car_2, hold.squad_car, hold.plow_truck, game.rig.truck]
		var subject: Node3D = vehicles[index]
		var light: Vector3 = hold.lights.focus_point()
		check(light.distance_to(subject.global_position) < 7. and shot_frames(light),
			"the camera sees the searching light inspect %s" % subject.name)
		check(hold.lights.orbs[0].is_visible_in_tree() and hold.lights.orbs[1].is_visible_in_tree()
			and light.distance_to(hold.lights.orbs[1].global_position) > 1. and hold.lights.rays[0].is_visible_in_tree(),
			"separate airborne lights illuminate %s on the inspection pass" % subject.name)
		var exposure: float = hold.lights.thaw_material.get_shader_parameter("exposure")
		check(hold.lights.thaw_ground.is_visible_in_tree() and exposure > last_exposure,
			"more of the snow has melted by the inspection of %s" % subject.name)
		last_exposure = exposure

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
	game._action("settings_tow_guidance")
	game._action("standstill_accept")
	check(game.subtitle == game.sightings.standstill.BRIEF_1, "without a matching report Duane provides the original account")
	check(game.sightings.standstill.phase == "en_route" and is_instance_valid(game.sightings.standstill.car_1), "accepting stages the two parked cars at Esker Fuel & Food")
	check(game.state.story_status == "County standstill" and driving_camera(), "status reflects the active county standstill")

	var guide = game.drive_marks
	check(guide.visible and guide.mesh.get_surface_count() == 1, "accepting the standstill paints the drive to Fuel & Food")
	if guide.parking.is_empty():
		game.free()
		quit(1)
		return
	var marked_park: Dictionary = guide.parking.duplicate()
	game.rig.in_cab = false
	game._refresh()
	check(game.work_mark.visible and game.work_mark.target_for(game).is_equal_approx(game.rig.cab_door_point()),
		"the standstill directs a walking operator back into the cab")
	game.rig.in_cab = true

	# Out-of-sight parking gives repositioning guidance without arming the hold.
	game.rig.set_spawn(Vector3(-48.0, 0.0, 17.8), -PI * 0.5)
	game.rig.stop_motion()
	drain_speech(STEP_30, 1200)
	step_frames(15, STEP_30)
	check(game.sightings.standstill.phase == "en_route" and "faces the two parked cars" in game.sightings.standstill.hint_instruction(game), "parking facing away guides repositioning instead of starting the hold")
	game.rig.set_spawn(Vector3(-67.5, 0., 19.8), -PI*.5)
	step_frames(10)
	check(game.sightings.standstill.phase == "en_route", "the hold waits when the wrecker's nose is in the empty car's path")

	# Park properly facing the cars, assemble, and wait for Arlene's instruction.
	game.rig.set_spawn(marked_park.point,atan2(-marked_park.forward.x,-marked_park.forward.z))
	game.rig.stop_motion()
	game._refresh()
	check(game.sightings.standstill.in_staging_area(game) and game.sightings.standstill.facing_cars(game),
		"the guide parks clear of the stalls with the cab facing both cars")
	check(not str(game.state.feedback).contains("step out"), "the finale asks the driver to stay in the cab")
	step_frames(10, STEP_30)
	check(not guide.visible, "the guide clears once the parked truck starts the standstill")
	check(game.sightings.standstill.phase == "assemble", "parking facing the cars arms county assembly")
	for i in 900:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "hold_1":
			break
	check(game.sightings.standstill.phase == "hold_1" and game.sightings.standstill.quiet_time < 0.2, "hold timer begins only after Arlene's hold instruction clears")

	# Reach first nudge at ~5s (verified at 60 fps as well).
	for i in 600:
		game._physics_process(STEP_60)
		if game.sightings.standstill.phase == "nudge_1":
			break
	check(game.sightings.standstill.phase == "nudge_1", "first nudge starts around 5 seconds in at 60 fps")
	# Save mid-nudge and verify Continue completes just that nudge from its pose.
	step_frames(20, STEP_60)
	check(shot_frames(game.sightings.standstill.car_1.global_position + Vector3.UP * .65),
		"the first exterior shot shows the driverless car as its wheels start moving")
	var rolling_at: Vector3 = game.sightings.standstill.car_1.global_position
	var mid_nudge := snapshot()
	start_shift(mid_nudge)
	check(game.sightings.standstill.phase == "nudge_1" and rolling_at.distance_to(game.sightings.standstill.CAR1_BASE) > .05
		and game.sightings.standstill.car_1.global_position.distance_to(rolling_at) < .01, "Continue resumes mid-nudge at its saved pose")
	for i in 120:
		game._physics_process(STEP_60)
		if game.sightings.standstill.nudge_1_done:
			break
	check(game.sightings.standstill.nudge_1_done and game.sightings.standstill.phase == "hold_2", "first car finishes rolling across the stripe")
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
	step_frames(12)
	check(shot_frames(game.sightings.standstill.car_2.global_position + Vector3.UP * .65),
		"the neighboring car is in shot as it starts to move")
	for i in 120:
		game._physics_process(STEP_30)
		if game.sightings.standstill.nudge_2_done:
			break
	check(game.sightings.standstill.nudge_2_done and game.sightings.standstill.phase == "final_quiet"
		and game.sightings.standstill.car_2.position.distance_to(game.sightings.standstill.CAR2_BASE) > 1.,
		"the second car moves before the inspection begins")

	# Opening a blocking page pauses the final quiet stretch cleanly.
	step_frames(90, STEP_30)
	var before_pause: float = game.sightings.standstill.quiet_time
	var paused_light: Vector3 = game.sightings.standstill.lights.focus_point()
	key_press(KEY_R)
	step_frames(90, STEP_30)
	check(game.desk.page == "radio" and is_equal_approx(game.sightings.standstill.quiet_time, before_pause)
		and game.sightings.standstill.lights.focus_point().is_equal_approx(paused_light), "the radio pauses both the inspection and the parked interval")
	game.desk.dismiss()
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	step_frames(60, 1.)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(is_equal_approx(game.sightings.standstill.quiet_time, before_pause)
		and game.sightings.standstill.lights.focus_point().is_equal_approx(paused_light),
		"a minute with the app suspended does not advance the hold or the lights")

	# Leaving the lot releases the county attempt and returns the offer with nudges preserved.
	var before_leave := snapshot()
	game.rig.set_spawn(Vector3(0.0, 0.0, -50.0), 0.0)
	step_frames(5, STEP_30)
	check(driving_camera() and not game.sightings.standstill.is_active() and game.sightings.standstill.nudge_1_done and game.sightings.standstill.nudge_2_done, "leaving Esker lot releases the county and returns the driving camera while preserving spent nudges")
	check(game.sightings.standstill.can_offer(game), "the standstill offer returns after releasing an attempt")

	var legacy_hold := before_leave.duplicate(true)
	legacy_hold.sightings.standstill.erase("inspection_time")
	start_shift(legacy_hold)
	check(game.sightings.standstill.phase == "final_quiet" and is_equal_approx(game.sightings.standstill.quiet_time, before_pause),
		"a signed-up shift from before the extended scene continues its current interval")
	check_parked_inputs()
	start_shift(before_leave)
	check_inspection()
	step_frames(roundi((65.8 - game.sightings.standstill.quiet_time) / STEP_30))
	check(game.sightings.standstill.phase == "final_quiet" and not game.sightings.is_departed(),
		"after 65 seconds of stillness the lights are still over the forecourt")
	var before_launch := snapshot()
	var wet_spot: Vector2 = game.sightings.standstill.lights.pool_centers[4]
	game.rig.set_spawn(game.rig.truck.position + Vector3.RIGHT*3.,game.rig.heading)
	step_frames(2)
	start_shift(snapshot())
	check(game.sightings.standstill.lights.pool_centers[4].is_equal_approx(wet_spot),
		"the melt under the wrecker stays on the original piece of asphalt after moving and reloading")
	start_shift(before_launch)
	var melted_before_break: float = game.sightings.standstill.lights.thaw_material.get_shader_parameter("exposure")
	key_press(KEY_B)
	step_frames(15)
	check(game.sightings.standstill.phase == "departing", "a horn tap just before departure does not delay the lights")
	start_shift(before_launch)
	var check_start: float = game.sightings.standstill.quiet_time
	game.rig.set_spawn(game.rig.truck.position + Vector3.RIGHT*.5,game.rig.heading)
	step_frames(90)
	var closer: Vector3 = game.sightings.standstill.lights.focus_point()
	check(absf(game.sightings.standstill.recheck_time-3.) < .05 and shot_frames(closer)
		and closer.distance_to(game.rig.truck.global_position) < 5.,
		"actual vehicle motion draws one visible light back to the cab")
	check(is_equal_approx(game.sightings.standstill.quiet_time,check_start),
		"the completed inspection is preserved while the light checks the cab")
	start_shift(snapshot())
	check(game.sightings.standstill.lights.focus_point().distance_to(closer)<.1,
		"Continue resumes the short pass without changing the light's position")
	check(float(game.sightings.standstill.lights.thaw_material.get_shader_parameter("exposure")) >= melted_before_break - .05,
		"the already melted forecourt stays bare when Brandt interrupts the inspection")
	var last_search_point: Vector3 = game.sightings.standstill.lights.focus_point()
	for i in 110:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "departing": break
		last_search_point = game.sightings.standstill.lights.focus_point()
	check(game.sightings.standstill.phase == "departing" and game.sightings.standstill.lights.focus_point().distance_to(last_search_point) < 1.,
		"the extra pass only adds six seconds and the lights launch without jumping")
	step_frames(30)
	check(shot_frames(game.sightings.standstill.lights.focus_point()), "the flight from the extra inspection stays on camera")
	start_shift(before_launch)
	for i in 30:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "departing":
			break
	check(game.sightings.standstill.phase == "departing" and not game.sightings.is_departed(), "completing the steady final quiet hold starts departure")
	var launch: Vector3 = game.sightings.standstill.lights.focus_point()
	step_frames(30)
	var flying: Vector3 = game.sightings.standstill.lights.focus_point()
	check(shot_frames(flying) and flying.distance_to(launch) > 10., "the flight shot sees the lights accelerate away from the lot")
	step_frames(45)
	var far_light: Vector3 = game.sightings.standstill.lights.focus_point()
	check(far_light.distance_to(launch) > 100., "the lights travel out past the county vehicles before vanishing")
	start_shift(snapshot())
	check(game.sightings.standstill.phase == "departing" and game.sightings.standstill.lights.focus_point().distance_to(far_light) < .1,
		"Continue during the flight restores the lights in the distance")
	for i in 300:
		game._physics_process(STEP_30)
		if game.sightings.standstill.phase == "clearing":
			break
	check(game.sightings.is_departed() and game.sightings.standstill.phase == "clearing", "departure commits before Arlene clears the county")
	check(game.sightings.standstill.lights.thaw_ground.is_visible_in_tree()
		and not game.sightings.standstill.lights.orbs.any(func(orb): return orb.is_visible_in_tree()),
		"the bare forecourt remains after the lights are gone")

	# Test save between departure and all-clear: Continue delivers clearance once, then quiet credits.
	var between_clear := snapshot()
	start_shift(between_clear)
	check(game.sightings.is_departed() and game.sightings.standstill.phase == "clearing", "Continue between departure and clearance stays in clearing")
	check(game.sightings.standstill.lights.thaw_ground.is_visible_in_tree() and driving_camera(),
		"Continue during clearance restores the bare lot and Brandt's camera")
	check(entered_film(STEP_30), "restored clearing finishes clearance radio and enters credits")
	check(game.finale.radio.text.is_empty(), "restored clearing plays quiet credits")

	# Now run the normal uninterrupted path into credits from the clearing checkpoint.
	start_shift(before_launch)
	var clearance := []
	check(entered_film(STEP_30, clearance), "steady hold proceeds through departure and clearance into credits")
	var hold = game.sightings.standstill
	check(clearance == [["DISPATCH",hold.CLEAR_1],["COUNTY PLOW",hold.CLEAR_2],["DISPATCH",hold.CLEAR_3]]
		and "ditch" in hold.CLEAR_3,
		"Arlene checks on Duane, he answers, and she offers Brandt another ditch tow after the lights leave")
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
	key_press(KEY_R)
	check(game.desk.page == "radio" and game.mode == "available" and game.job.is_empty(),
		"Brandt can sit after the all-clear and choose whether to answer dispatch")
	game.desk._activate("respond")
	check(game.mode == "fieldwork" and not game.job.is_empty(), "answering on the radio accepts the next tow after credits")
	finish()

func finish() -> void:
	game.free()
	if failures == 0:
		print("CHECKS PASSED — Esker standstill hold, nudges, interruptions, departure, credits, skips, resume and post-departure dispatch")
	quit(int(failures > 0))
