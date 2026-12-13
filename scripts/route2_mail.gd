extends RefCounted
## Route 2 relief carrier's wagon (RUH 220):
## 1) First winch take-up snaps a rusty tow eye into the hook; wagon rolls back ~1 car length.
## 2) Reconnect to the sound tow point beside the broken eye and haul.
## 3) On a clear straight on Kolpack Rd, wind drops, cold light settles, wagon detaches moving
##    off the wheel-lift with straps intact and rolls into soft snow.
## 4) On Brandt's on-foot approach (~1 car length), four tire prints stay as wagon lifts level away.
## 5) Arrival at STORAGE commits before Kowalski's incoming call (audible on foot), followed in-cab
##    by Arlene's question + 3 optional replies or 12s silence expiry.
## 6) Drive home empty, check RUH 220 into storage between the amber posts, file slip.

const Scene := preload("res://scripts/rig_scene.gd")
const Kit := preload("res://scripts/rig_mesh.gd")
const YardDrop := preload("res://scripts/yard_drop.gd")

const DISPATCH_ACCEPT := "The carrier’s coming back with Marathon County. She’d like her wagon and what’s on the seat. Bring it to storage."
const DISPATCH_HAUL := "Ease her up on the straight before you bring her in. Jess’ll meet the carrier at your yard."
const DISPATCH_STRAIGHT := "I still need that hookup checked on the road. There’s a straight stretch on Kolpack by the mailboxes."
const BRANDT_BROKEN := "Whole eye came out. Look at the rust inside it."
const GUIDE_RECONNECT := "Take the line to the sound point beside the broken eye."
const CAPTION_CLEAR := "Wagon clear of the lift"
const LOG_WALK_BACK := "Walk back to the wagon with the line"
const KOWALSKI_STORAGE := "Brandt, I’m at your storage posts with the mail lady. Her wagon’s already here. RUH two-twenty."
const ARLENE_QUESTION := "Brandt, did you bring that one in?"
const REPLY_ROAD_LABEL := "I’m still on the road."
const REPLY_ROAD_LINE := "Copy. I’ll leave the delivery time blank."
const REPLY_TWICE_LABEL := "It rolled twice."
const REPLY_TWICE_LINE := "Twice. All right. Show me the fitting when you get here."
const REPLY_MAIL_LABEL := "Is the mail there?"
const REPLY_MAIL_LINE := "Stack of letters on the seat. She says that’s how she left them."
const ARLENE_SILENT := "I’ll leave your slip open, Brandt."
const BRANDT_INTAKE := "RUH two-twenty. That’s the one I hooked at the boxes."
const ARLENE_AFTER_FILE := "I told Ron the calls from the houses let up when you went out. Never wrote down whether you were hauling anything."
const WRECKER_ONLY_LINE := "Take the wrecker for the carrier’s wagon, Brandt. I can hold the call while you get the keys."
const CASE_RECEIPT := "ROUTE 2 / Owner identified wagon at Brandt storage. Mail returned to carrier. Vehicle held for collection."

const KOLPACK_CHECK_POINT := Vector2(400.0, 235.0)
const BOXES_LIGHTS := Vector3(478.0, 12.5, 304.0)

var intake_wagon: Node3D
var broken_eye_prop: Node3D
var tire_prints: Node3D
var _calm := 0.0

static func active(job: Dictionary) -> bool:
	return job.get("case_id") == "mail" and not job.get("legacy_mail", false)

static func state(job: Dictionary) -> Dictionary:
	if not active(job):
		return {}
	if not job.has("route2") or not (job.route2 is Dictionary):
		job.route2 = {
			"stage": "initial",
			"broken_end": 0,
			"eye_broken": false,
			"pull_moved": 0.0,
			"roll_dir": [0.0, 0.0, 1.0],
			"roll_left": 0.0,
			"roll_speed": 0.0,
			"haul_distance": 0.0,
			"missed_straight": false,
			"missed_straight_called": false,
			"detach_t": 0.0,
			"detach_speed": 0.0,
			"detach_dir": [0.0, 0.0, -1.0],
			"detach_side": 1.0,
			"detach_start": [0.0, 0.0, 0.0],
			"detach_yaw": 0.0,
			"loose_pos": [0.0, 0.0, 0.0],
			"loose_yaw": 0.0,
			"approach_walked": 0.0,
			"last_foot": [0.0, 0.0, 0.0],
			"lift_origin": [0.0, 0.0, 0.0],
			"lift_yaw": 0.0,
			"lift_t": 0.0,
			"kowalski_call_started": false,
			"kowalski_call_done": false,
			"arlene_question_done": false,
			"arlene_question_cleared": false,
			"reply_choice": "",
			"reply_window": 12.0,
			"witness_words": "",
		}
	return job.route2

static func stage_of(job: Dictionary) -> String:
	if not active(job):
		return ""
	return str(state(job).get("stage", "initial"))

static func sound_eye_offset(end: int) -> Vector3:
	return Vector3(0.42 * float(end), 0.0, 0.0)

static func can_reply(job: Dictionary) -> bool:
	if not active(job):
		return false
	var st := state(job)
	return str(st.get("stage", "")) == "intake_waiting" and bool(st.get("arlene_question_done", false)) and str(st.get("reply_choice", "")).is_empty()

static func _pack(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

static func _unpack(a, fallback := Vector3.ZERO) -> Vector3:
	if a is Array and a.size() == 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback

func clear_visuals() -> void:
	if is_instance_valid(intake_wagon):
		intake_wagon.hide()
		intake_wagon.queue_free()
	intake_wagon = null
	if is_instance_valid(broken_eye_prop):
		broken_eye_prop.hide()
		broken_eye_prop.queue_free()
	broken_eye_prop = null
	if is_instance_valid(tire_prints):
		tire_prints.hide()
		tire_prints.queue_free()
	tire_prints = null
	_calm = 0.0

func _ensure_broken_eye_prop(game) -> void:
	if is_instance_valid(broken_eye_prop):
		return
	var node := Node3D.new()
	node.name = "BrokenTowEye"
	game.world.add_child(node)
	var g := Kit.new(node)
	g.ring(Vector3.ZERO, .048, .072, Color("#7d4732"), Vector3(PI * 0.5, 0.0, 0.0))
	g.box(Vector3(0, 0, -.068), Vector3(.052, .036, .045), Color("#633524"))
	g.finish()
	broken_eye_prop = node

func _sync_broken_eye(game, st: Dictionary) -> void:
	var show_eye: bool = bool(st.get("eye_broken", false)) and str(st.get("stage", "")) != "intake_done"
	if not show_eye:
		if is_instance_valid(broken_eye_prop):
			broken_eye_prop.hide()
		return
	_ensure_broken_eye_prop(game)
	broken_eye_prop.show()
	var rig = game.rig
	if rig.phase == "cable" and not rig.in_cab and str(st.get("stage", "")) in ["broken_roll", "reconnect"]:
		broken_eye_prop.global_position = rig.eyes.global_transform * Vector3(.25, -.34, -.49)
		broken_eye_prop.global_rotation = rig.eyes.global_rotation
	else:
		# Keep the snapped rusty fitting sitting visibly on the wrecker's left rear tray through intake.
		broken_eye_prop.global_position = rig.body.to_global(Vector3(-1.31, 1.33, 2.52))
		broken_eye_prop.global_rotation = rig.body.global_rotation

func _sync_car_eyes(rig, st: Dictionary) -> void:
	if not is_instance_valid(rig.car):
		return
	var broken_end := int(st.get("broken_end", 0))
	var front: Node3D = rig.car.get_node_or_null("TowEyeFront")
	var rear: Node3D = rig.car.get_node_or_null("TowEyeRear")
	if front:
		front.visible = not (bool(st.get("eye_broken", false)) and broken_end < 0)
	if rear:
		rear.visible = not (bool(st.get("eye_broken", false)) and broken_end > 0)

func _ensure_intake_wagon(game) -> void:
	if is_instance_valid(intake_wagon):
		return
	var job: Dictionary = game.job
	var identity := {
		"plate": job.get("plate", "RUH 220"),
		"vin": job.get("vin", "1G1BL83P4TR203096"),
		"mail": true,
		"variant": int(job.get("variant", 2)),
		"untaped": true,
	}
	var at: Vector3 = YardDrop.STORAGE.center
	intake_wagon = Scene.car(game.world, "unattended", int(identity.variant), identity)
	intake_wagon.name = "Route2IntakeWagon"
	intake_wagon.position = Vector3(at.x, game.rig.ground_height(at), at.z)
	intake_wagon.rotation.y = PI * 0.5
	Scene.car_lamps(intake_wagon, "running", -1)
	var st := state(job)
	var broken_end := int(st.get("broken_end", 0))
	if broken_end != 0:
		var eye: Node3D = intake_wagon.get_node_or_null("TowEyeRear" if broken_end > 0 else "TowEyeFront")
		if eye:
			eye.hide()

func _leave_four_prints(game, at: Vector3, yaw: float) -> void:
	if is_instance_valid(tire_prints):
		tire_prints.queue_free()
	tire_prints = Node3D.new()
	tire_prints.name = "Route2FourPrints"
	game.world.add_child(tire_prints)
	var g := Kit.new(tire_prints)
	var basis := Basis(Vector3.UP, yaw)
	for sx: float in [-.84, .84]:
		for sz: float in [-1.34, 1.34]:
			var wheel := at + basis * Vector3(sx, 0.0, sz)
			wheel.y = game.county.surface_point(wheel).y + 0.045
			g.box(wheel, Vector3(.27, .022, .68), Color("#465058"), Vector3(0.0, yaw, 0.0))
	g.finish()

func sync_visuals(game) -> void:
	if not active(game.job):
		if is_instance_valid(intake_wagon):
			intake_wagon.hide()
			intake_wagon.queue_free()
			intake_wagon = null
		if is_instance_valid(broken_eye_prop):
			broken_eye_prop.hide()
		return
	var st := state(game.job)
	var stage := str(st.get("stage", "initial"))
	_sync_car_eyes(game.rig, st)
	_sync_broken_eye(game, st)
	if stage == "intake_waiting":
		_ensure_intake_wagon(game)
		game.rig.body.crossbar.keep_straps_empty()
	else:
		if is_instance_valid(intake_wagon):
			intake_wagon.hide()
			intake_wagon.queue_free()
			intake_wagon = null
		if stage in ["detaching_roll", "waiting_approach", "lifting"]:
			game.rig.body.crossbar.keep_straps_empty()

## Called from rig._winch while winching RUH 220. Returns true if the rusty eye just broke.
func check_first_pull_break(game, gap: float, moved_dist: float) -> bool:
	if not active(game.job):
		return false
	var st := state(game.job)
	if str(st.get("stage", "")) != "initial" or bool(st.get("eye_broken", false)):
		return false
	st.pull_moved = float(st.get("pull_moved", 0.0)) + maxf(0.0, moved_dist)
	if float(st.pull_moved) < 0.45 and gap > 1.65:
		return false
	var rig = game.rig
	var broken_end: int = rig.line_end
	st.broken_end = broken_end
	st.eye_broken = true
	st.stage = "broken_roll"
	# Roll back ~1 car length away from the wrecker along the wagon's own wheel axis.
	var away := Vector3(rig.car.position.x - rig.truck.position.x, 0.0, rig.car.position.z - rig.truck.position.z)
	if away.length_squared() < 0.01:
		away = Vector3.BACK.rotated(Vector3.UP, rig.heading)
	else:
		away = away.normalized()
	var axis := Vector3(rig.car.global_basis.z.x, 0.0, rig.car.global_basis.z.z).normalized()
	var roll_dir := axis if axis.dot(away) >= 0.0 else -axis
	# Bound the roll against obstacles so it settles cleanly in shallow snow.
	var max_roll := 4.6
	var hit: Dictionary = rig.cast_ray(rig.car.position + Vector3.UP * 0.7, rig.car.position + roll_dir * (max_roll + 2.4) + Vector3.UP * 0.7)
	if not hit.is_empty():
		var dist: float = rig.flat_distance(rig.car.position, hit.position) - 2.6
		max_roll = clampf(dist, 1.8, max_roll)
	st.roll_dir = _pack(roll_dir)
	st.roll_left = max_roll
	st.roll_speed = 3.2
	rig.working = false
	rig.tension = 0.0
	rig.phase = "cable"
	rig.sound_event.emit("cable_slip")
	_sync_car_eyes(rig, st)
	_sync_broken_eye(game, st)
	game.show_message("BRANDT", BRANDT_BROKEN)
	rig.show_note(GUIDE_RECONNECT, 6.0)
	game.drive_marks.invalidate_pickup()
	game.save()
	return true

func on_reconnected(game) -> void:
	if not active(game.job):
		return
	var st := state(game.job)
	if str(st.get("stage", "")) in ["broken_roll", "reconnect"]:
		st.stage = "reconnected"
		game.save()

func on_loaded(game) -> void:
	if not active(game.job):
		return
	var st := state(game.job)
	st.stage = "haul_attached"
	st.haul_distance = 0.0
	st.missed_straight = false
	st.missed_straight_called = false
	game.save()

func _shoulder_clear(game, start: Vector3, fwd: Vector3, side_vec: Vector3, side_sign: float) -> bool:
	var rig = game.rig
	var target := start + fwd * 12.0 + side_vec * (5.6 * side_sign)
	for frac: float in [0.35, 0.7, 1.0]:
		var probe := start.lerp(target, frac)
		var ground_p: Vector3 = game.county.surface_point(probe)
		if not rig.cast_ray(ground_p + Vector3.UP * 0.9, ground_p + Vector3.UP * 0.9 + fwd * 3.0).is_empty():
			return false
	return true

func _start_moving_separation(game, st: Dictionary, truck_fwd: Vector3, side_sign: float) -> void:
	var rig = game.rig
	game.job.attached_miles = snappedf(maxf(0.0, rig.odo - game.pickup_odo), 0.1)
	game.drop_odo = rig.odo
	st.stage = "detaching_roll"
	st.detach_t = 0.0
	st.detach_speed = clampf(rig.speed * 0.76, 3.0, 7.2)
	st.detach_dir = _pack(truck_fwd)
	st.detach_side = side_sign
	st.detach_start = _pack(rig.car.position)
	st.detach_yaw = rig.car.rotation.y
	rig.loaded = false
	rig.phase = "route2_loose"
	rig.body.crossbar.keep_straps_empty()
	rig.set_car_lamps("running")
	rig.show_note(CAPTION_CLEAR, 4.5)
	game.drive_marks.invalidate_pickup()
	game.save()

func _commit_arrival(game, st: Dictionary, play_call := true) -> void:
	var rig = game.rig
	if is_instance_valid(rig.car):
		rig.car.hide()
		rig.car.queue_free()
		rig.car = null
	if is_instance_valid(rig.car_lamps):
		rig.car_lamps.hide()
		rig.car_lamps.queue_free()
		rig.car_lamps = null
	rig.road_wheels = null
	rig.winched_load = null
	rig.loaded = false
	rig.phase = "idle"
	if rig.chocks:
		rig.chocks.queue_free()
		rig.chocks = null
	st.stage = "intake_waiting"
	st.witness_words = KOWALSKI_STORAGE
	_calm = 0.0
	game.audio.set_sighting(0.0, 0.0)
	game.county.set_sighting_weather("", 0.0, 0.0)
	game.sightings.scene.set_story_lights(false)
	sync_visuals(game)
	game.drive_marks.invalidate_pickup()
	if play_call and not bool(st.get("kowalski_call_done", false)):
		st.kowalski_call_started = true
		game.queue_speech("KOWALSKI", KOWALSKI_STORAGE, true, true, 0.35, "route2_kowalski")
	game.save()

func advance(dt: float, game, playing: bool) -> void:
	# One-time post-filing Arlene quiet line on next clear cab reception.
	if playing and game.rig.in_cab and not game.speech_busy() and not game.sightings.standstill_active():
		if game.sightings.once.get("mail_after_pending", false) and not game.sightings.once.has("mail_after_heard"):
			game.sightings.once["mail_after_heard"] = true
			game.sightings.once.erase("mail_after_pending")
			game.queue_speech("DISPATCH", ARLENE_AFTER_FILE, true, true, 0.35, "mail_after")
			game.save()
	if not active(game.job):
		return
	var st := state(game.job)
	var stage := str(st.get("stage", "initial"))
	var rig = game.rig
	var viewer: Vector3 = rig.get_player_position()
	_sync_broken_eye(game, st)

	# Upgraded-save Kowalski recollection at mail pickup (only if bridge was never witnessed in v7).
	if playing and stage == "initial" and rig.near_casualty(48.0):
		if not game.sightings.once.has("bridge_witness") and not game.sightings.once.has("bridge_recollection") and not game.speech_busy():
			game.sightings.once["bridge_recollection"] = true
			game.queue_speech("KOWALSKI", game.sightings.BRIDGE_RECOLLECTION_LINE, true, true, 0.35, "bridge_recollection")
			game.save()

	# Two quiet lights sit across the field from the boxes through Steps 1 & 2.
	if stage in ["initial", "broken_roll", "reconnect", "reconnected"]:
		var box_dist := viewer.distance_to(Vector3(432.0, 0.0, 332.0))
		if box_dist < 180.0:
			var fade := clampf(1.0 - smoothstep(130.0, 180.0, box_dist), 0.0, 1.0)
			game.sightings.scene.set_story_lights(true, BOXES_LIGHTS, viewer, fade * 0.88, 0.96, 0.0)
		else:
			game.sightings.scene.set_story_lights(false)

	if not playing:
		return

	match stage:
		"broken_roll":
			if is_instance_valid(rig.car):
				var left := float(st.get("roll_left", 0.0))
				var roll_dir := _unpack(st.get("roll_dir"), Vector3.BACK)
				if left > 0.02:
					var spd := maxf(0.65, minf(float(st.get("roll_speed", 2.8)), left * 1.15))
					var step := minf(left, spd * dt)
					rig.car.position += roll_dir * step
					rig.car.position.y = rig.ground_height(rig.car.position)
					if rig.road_wheels:
						var wheel_dir := -1.0 if roll_dir.dot(-rig.car.global_basis.z) < 0.0 else 1.0
						for hub: Node3D in rig.road_wheels.hubs:
							hub.rotation.x -= wheel_dir * step / maxf(0.2, rig.road_wheels.radius)
					st.roll_left = left - step
					st.roll_speed = spd
				else:
					st.stage = "reconnect"
					st.roll_left = 0.0
					game.drive_marks.invalidate_pickup()
					game.save()
		"haul_attached":
			game.sightings.scene.set_story_lights(false)
			if rig.in_cab and rig.loaded and rig.speed > 0.5:
				st.haul_distance = float(st.get("haul_distance", 0.0)) + rig.speed * dt
			var truck_pos: Vector3 = rig.get_truck_position()
			var storage_pos: Vector3 = YardDrop.STORAGE.center
			if truck_pos.x < 315.0 or truck_pos.distance_to(storage_pos) < 110.0:
				st.missed_straight = true
				if not bool(st.get("missed_straight_called", false)) and not game.speech_busy():
					st.missed_straight_called = true
					game.queue_speech("DISPATCH", DISPATCH_STRAIGHT, true, true, 0.35, "route2_straight")
					game.save()
			var on_kolpack := absf(truck_pos.x - 400.0) < 5.5 and ((truck_pos.z >= 65.0 and truck_pos.z <= 308.0) or (truck_pos.z >= 418.0 and truck_pos.z <= 580.0))
			var truck_fwd := Vector3.FORWARD.rotated(Vector3.UP, rig.heading)
			var aligned := absf(truck_fwd.z) > 0.92
			var moving_fwd: bool = rig.in_cab and rig.loaded and rig.speed >= 2.0 and absf(rig.steering) < 0.16 and rig.acceleration > -3.0
			var far_from_yard := truck_pos.distance_to(storage_pos) > 250.0
			if on_kolpack and aligned and moving_fwd and far_from_yard and (float(st.get("haul_distance", 0.0)) >= 42.0 or bool(st.get("missed_straight", false))):
				var side_vec := truck_fwd.cross(Vector3.UP)
				var chosen_side := 0.0
				for candidate: float in [1.0, -1.0]:
					if _shoulder_clear(game, rig.car.position, truck_fwd, side_vec, candidate):
						chosen_side = candidate
						break
				if chosen_side != 0.0:
					_start_moving_separation(game, st, truck_fwd, chosen_side)
		"detaching_roll":
			if not is_instance_valid(rig.car):
				st.stage = "intake_waiting"
				return
			var t := float(st.get("detach_t", 0.0)) + dt
			st.detach_t = t
			_calm = move_toward(_calm, 1.0, dt * 2.2)
			game.audio.set_sighting(_calm, _calm * 0.35)
			game.county.set_sighting_weather("the_calm", _calm, clampf(t / 2.8, 0.0, 1.0))
			var fwd := _unpack(st.get("detach_dir"), Vector3.FORWARD)
			var side_vec := fwd.cross(Vector3.UP) * float(st.get("detach_side", 1.0))
			var roll_total := 2.8
			var frac := clampf(t / roll_total, 0.0, 1.0)
			var speed_now := float(st.get("detach_speed", 4.5)) * maxf(0.0, 1.0 - smoothstep(0.18, 1.0, frac))
			var lateral_rate := (5.8 / (roll_total - 0.5)) * smoothstep(0.18, 0.45, frac) * (1.0 - smoothstep(0.75, 1.0, frac))
			var move_step := (fwd * speed_now + side_vec * lateral_rate) * dt
			var next_pos: Vector3 = rig.car.position + move_step
			# Keep clear of the moving wrecker rear bumper during separation.
			if rig.in_wrecker(next_pos):
				next_pos = rig.car.position + side_vec * lateral_rate * dt
			var blocked: bool = not rig.cast_ray(rig.car.position + Vector3.UP * 0.7, next_pos + fwd * 2.1 + Vector3.UP * 0.7).is_empty()
			if not blocked:
				rig.car.position.x = next_pos.x
				rig.car.position.z = next_pos.z
			var base_y: float = rig.ground_height(rig.car.position)
			# First 0.55s: lifted wheels rise briefly clear of cradles, then settle smoothly to the road.
			var rise := 0.34 * sin(PI * clampf(t / 0.55, 0.0, 1.0)) if t < 0.55 else 0.0
			rig.car.position.y = base_y + rise
			rig.car.rotation.x = move_toward(rig.car.rotation.x, 0.0, dt * 1.6)
			rig.car.rotation.z = move_toward(rig.car.rotation.z, 0.0, dt * 1.6)
			if t >= 0.55 and not blocked:
				var target_yaw := float(st.get("detach_yaw", rig.car.rotation.y)) - float(st.get("detach_side", 1.0)) * 0.18
				rig.car.rotation.y = lerp_angle(rig.car.rotation.y, target_yaw, dt * 1.1)
			if rig.road_wheels and not blocked:
				for hub: Node3D in rig.road_wheels.hubs:
					hub.rotation.x -= speed_now * dt / maxf(0.2, rig.road_wheels.radius)
			var roof_light: Vector3 = rig.car.position + Vector3.UP * 8.5
			game.sightings.scene.set_story_lights(true, roof_light, viewer, clampf(t * 2.4, 0.0, 1.0), 0.72, 2.8 * _calm)
			if t >= roll_total or (t > 0.75 and blocked):
				rig.car.position.y = rig.ground_height(rig.car.position)
				rig.car.rotation.x = 0.0
				rig.car.rotation.z = 0.0
				st.stage = "waiting_approach"
				st.loose_pos = _pack(rig.car.position)
				st.loose_yaw = rig.car.rotation.y
				st.approach_walked = 0.0
				st.last_foot = _pack(rig.foot)
				rig.phase = "flared"
				game.drive_marks.invalidate_pickup()
				game.save()
		"waiting_approach":
			if not is_instance_valid(rig.car):
				return
			var dist_to_wagon := viewer.distance_to(rig.car.position)
			var local_calm := clampf(1.0 - smoothstep(28.0, 85.0, dist_to_wagon), 0.0, 1.0) * 0.78
			_calm = move_toward(_calm, local_calm, dt * 1.4)
			game.audio.set_sighting(_calm, _calm * 0.25)
			game.county.set_sighting_weather("the_calm" if _calm > 0.05 else "", _calm, 0.5)
			var roof_light: Vector3 = rig.car.position + Vector3.UP * 8.8
			game.sightings.scene.set_story_lights(dist_to_wagon < 190.0, roof_light, viewer, 0.9, 0.74, 2.4 * _calm)
			if rig.in_cab:
				st.approach_walked = 0.0
				st.last_foot = _pack(rig.foot)
				return
			var foot: Vector3 = rig.foot
			var prev := _unpack(st.get("last_foot"), foot)
			var step_len := Vector2(foot.x - prev.x, foot.z - prev.z).length()
			var dist_now: float = rig.flat_distance(foot, rig.car.position)
			var dist_prev: float = rig.flat_distance(prev, rig.car.position)
			if step_len > 0.005 and step_len < 3.0 and dist_now < dist_prev:
				st.approach_walked = float(st.get("approach_walked", 0.0)) + (dist_prev - dist_now)
			st.last_foot = _pack(foot)
			# Trigger ONLY on Brandt's on-foot approach toward the wagon (~1 car length out, before hookup).
			var trigger_radius := 6.6 if rig.phase == "cable" else 4.9
			if float(st.get("approach_walked", 0.0)) >= 0.55 and dist_now <= trigger_radius and dist_now < dist_prev:
				st.stage = "lifting"
				st.lift_t = 0.0
				st.lift_origin = _pack(rig.car.position)
				st.lift_yaw = rig.car.rotation.y
				_leave_four_prints(game, rig.car.position, rig.car.rotation.y)
				if rig.chocks:
					rig.chocks.queue_free()
					rig.chocks = null
				rig.phase = "idle"
				rig.working = false
				rig.tension = 0.0
				game.save()
		"lifting":
			if not is_instance_valid(rig.car):
				_commit_arrival(game, st, true)
				return
			var t := clampf(float(st.get("lift_t", 0.0)) + dt / 3.6, 0.0, 1.0)
			st.lift_t = t
			var base := _unpack(st.get("lift_origin"), rig.car.position)
			var rise := smoothstep(0.0, 0.48, t) * 16.5
			var glide := smoothstep(0.42, 1.0, t) * 95.0
			var away_dir := Vector3(-0.84, 0.0, -0.54).normalized()
			rig.car.position = base + Vector3.UP * rise + away_dir * glide
			rig.car.rotation = Vector3(0.0, float(st.get("lift_yaw", rig.car.rotation.y)), 0.0)
			var fade := 1.0 - smoothstep(0.78, 1.0, t)
			_calm = fade
			game.audio.set_sighting(_calm, _calm * 0.4)
			game.county.set_sighting_weather("the_calm" if _calm > 0.02 else "", _calm, t)
			game.sightings.scene.set_story_lights(fade > 0.02, rig.car.position + Vector3.UP * 7.2, viewer, fade, 0.78, 3.2 * fade)
			if t >= 1.0:
				_commit_arrival(game, st, true)
		"intake_waiting":
			sync_visuals(game)
			if not bool(st.get("kowalski_call_done", false)):
				if not bool(st.get("kowalski_call_started", false)):
					st.kowalski_call_started = true
					game.queue_speech("KOWALSKI", KOWALSKI_STORAGE, true, true, 0.35, "route2_kowalski")
					game.save()
				elif game.current_speech_tag != "route2_kowalski" and not _queued_tag(game, "route2_kowalski"):
					st.kowalski_call_done = true
					game.save()
				return
			if rig.in_cab and not bool(st.get("arlene_question_done", false)) and not game.speech_busy():
				st.arlene_question_done = true
				st.arlene_question_cleared = false
				game.queue_speech("DISPATCH", ARLENE_QUESTION, true, true, 0.35, "route2_arlene_q")
				game.save()
				return
			if bool(st.get("arlene_question_done", false)) and not bool(st.get("arlene_question_cleared", false)):
				if game.current_speech_tag != "route2_arlene_q" and game.sub_time <= 0.0 and not _queued_tag(game, "route2_arlene_q"):
					st.arlene_question_cleared = true
					game.save()
				return
			if bool(st.get("arlene_question_cleared", false)) and str(st.get("reply_choice", "")).is_empty():
				var truck_pos: Vector3 = rig.get_truck_position()
				var early_yard: bool = game.county.inside_yard_gate(Vector2(truck_pos.x, truck_pos.z)) or truck_pos.distance_to(YardDrop.STORAGE.center) < 26.0
				if early_yard:
					st.reply_choice = "silent"
					game.queue_speech("DISPATCH", ARLENE_SILENT, true, true, 0.35, "route2_silent")
					game.save()
				elif rig.in_cab and not game.fuel_can.en_route() and rig.fuel > 0.0:
					st.reply_window = maxf(0.0, float(st.get("reply_window", 12.0)) - dt)
					if float(st.reply_window) <= 0.0:
						st.reply_choice = "silent"
						game.queue_speech("DISPATCH", ARLENE_SILENT, true, true, 0.35, "route2_silent")
						game.save()

static func _queued_tag(game, tag: String) -> bool:
	for item: Dictionary in game.speech_queue:
		if item.get("tag", "") == tag:
			return true
	return false

func handle_reply(game, id: String) -> bool:
	if not can_reply(game.job):
		return false
	var st := state(game.job)
	st.reply_choice = id
	st.arlene_question_cleared = true
	game.clear_speech_queue()
	match id:
		"mail_reply_road":
			game.speak("DISPATCH", REPLY_ROAD_LINE, true)
		"mail_reply_twice":
			game.speak("KOWALSKI", REPLY_TWICE_LINE, true)
		"mail_reply_mail":
			game.speak("KOWALSKI", REPLY_MAIL_LINE, true)
		_:
			return false
	game.save()
	return true

func at_intake(game) -> bool:
	if not active(game.job) or stage_of(game.job) != "intake_waiting":
		return false
	if game.rig.in_cab or not is_instance_valid(intake_wagon):
		return false
	return game.is_facing(intake_wagon.global_position, 4.0)

func complete_intake(game) -> void:
	if not active(game.job) or stage_of(game.job) != "intake_waiting":
		return
	var st := state(game.job)
	if str(st.get("reply_choice", "")).is_empty():
		st.reply_choice = "silent"
	st.stage = "intake_done"
	if is_instance_valid(intake_wagon):
		intake_wagon.hide()
		intake_wagon.queue_free()
		intake_wagon = null
	if is_instance_valid(broken_eye_prop):
		broken_eye_prop.hide()
		broken_eye_prop.queue_free()
		broken_eye_prop = null
	game.rig.body.crossbar.release()
	game.drop_odo = game.rig.get_status().odo
	game.drop_time = game.clock()
	game.mode = "invoice"
	var job: Dictionary = game.job
	job.county_overflow = game.stored.size() >= game._yard_capacity()
	game.stored.append({
		"number": job.number,
		"route": job.route,
		"variant": job.get("variant", 2),
		"plate": job.plate,
		"vin": job.vin,
		"mail": true,
		"heavy_recovery": false,
		"vehicle": job.get("vehicle", ""),
		"location": job.get("location", ""),
		"time": game.drop_time,
		"checked_tape": game.Rig.Scene.Tape.imprint(job),
		"untaped": job.get("untaped", false),
	})
	game.owners.admit(game.stored, job)
	var record: Dictionary = game._storage_tag(game.stored.size() - 1)
	game.rig.end_job()
	game._display_storage()
	game.show_message("BRANDT", BRANDT_INTAKE)
	if job.county_overflow:
		game.rig.show_note("Yard full. County overflow takes this car and its $12 storage fee.", 7.0)
	else:
		game.rig.show_note("%s · %d of %d stalls occupied. File the slip at the office fax." % [record.stall, game.stored.size(), game._yard_capacity()], 6.0)
	game.save()

func restore(game) -> void:
	clear_visuals()
	if not active(game.job):
		return
	var st := state(game.job)
	var stage := str(st.get("stage", "initial"))
	var rig = game.rig
	match stage:
		"broken_roll":
			# Settle any mid-break roll cleanly at its reachable resting pose.
			if is_instance_valid(rig.car):
				var left := float(st.get("roll_left", 0.0))
				var roll_dir := _unpack(st.get("roll_dir"), Vector3.BACK)
				rig.car.position += roll_dir * left
				rig.car.position.y = rig.ground_height(rig.car.position)
				st.roll_left = 0.0
			st.stage = "reconnect"
			sync_visuals(game)
		"reconnect", "reconnected", "haul_attached":
			sync_visuals(game)
		"detaching_roll":
			# Restore safely at its reachable shoulder resting pose.
			if is_instance_valid(rig.car):
				var fwd := _unpack(st.get("detach_dir"), Vector3.FORWARD)
				var side_vec := fwd.cross(Vector3.UP) * float(st.get("detach_side", 1.0))
				var settle: Vector3 = rig.car.position + fwd * 4.0 + side_vec * 3.0
				settle.y = rig.ground_height(settle)
				rig.car.position = settle
				rig.car.rotation = Vector3(0.0, float(st.get("detach_yaw", rig.car.rotation.y)), 0.0)
				st.loose_pos = _pack(rig.car.position)
				st.loose_yaw = rig.car.rotation.y
			rig.loaded = false
			rig.phase = "flared"
			st.stage = "waiting_approach"
			st.approach_walked = 0.0
			st.last_foot = _pack(rig.foot)
			sync_visuals(game)
		"waiting_approach":
			if is_instance_valid(rig.car):
				var lp := _unpack(st.get("loose_pos"), rig.car.position)
				lp.y = rig.ground_height(lp)
				rig.car.position = lp
				rig.car.rotation = Vector3(0.0, float(st.get("loose_yaw", rig.car.rotation.y)), 0.0)
			rig.loaded = false
			if rig.phase not in ["flared", "cable"]:
				rig.phase = "flared"
			st.approach_walked = 0.0
			st.last_foot = _pack(rig.foot)
			sync_visuals(game)
		"lifting":
			# Finish mid-lift restore and leave Kowalski's incoming radio pending.
			var origin_pos := _unpack(st.get("lift_origin"), Vector3(400.0, 0.0, 220.0))
			_leave_four_prints(game, origin_pos, float(st.get("lift_yaw", 0.0)))
			st.kowalski_call_started = false
			st.kowalski_call_done = false
			_commit_arrival(game, st, true)
		"intake_waiting":
			if is_instance_valid(rig.car):
				rig.car.hide()
				rig.car.queue_free()
				rig.car = null
			if is_instance_valid(rig.car_lamps):
				rig.car_lamps.hide()
				rig.car_lamps.queue_free()
				rig.car_lamps = null
			rig.road_wheels = null
			rig.winched_load = null
			rig.loaded = false
			rig.phase = "idle"
			var origin_pos := _unpack(st.get("lift_origin"), Vector3.ZERO)
			if origin_pos != Vector3.ZERO:
				_leave_four_prints(game, origin_pos, float(st.get("lift_yaw", 0.0)))
			sync_visuals(game)
			if not bool(st.get("kowalski_call_done", false)):
				st.kowalski_call_started = true
				game.queue_speech("KOWALSKI", KOWALSKI_STORAGE, true, true, 0.35, "route2_kowalski")
		"intake_done":
			sync_visuals(game)

## Handles paid yard rescue cleanly without restarting spent beats or duplicating RUH 220.
## Returns true when Route2Mail handled the recovery state (caller must NOT call _start_fieldwork).
func on_yard_recovery(game) -> bool:
	if not active(game.job):
		return false
	var st := state(game.job)
	var stage := str(st.get("stage", "initial"))
	var rig = game.rig
	if stage == "initial":
		return false # Standard restart at N5104 boxes.
	if stage in ["broken_roll", "reconnect", "reconnected", "haul_attached"]:
		# Leave one recoverable wagon at its last safe field checkpoint with broken eye spent.
		var safe_pos: Vector3 = game.county.resolve_point(game.job.point)
		var safe_yaw: float = float(game.job.get("angle", 0.38))
		if stage in ["broken_roll", "reconnect", "reconnected"] and is_instance_valid(rig.car):
			safe_pos = rig.car.position
			safe_yaw = rig.car.rotation.y
			if stage == "broken_roll":
				safe_pos += _unpack(st.get("roll_dir"), Vector3.BACK) * float(st.get("roll_left", 0.0))
				st.roll_left = 0.0
		rig.recover_to_yard(game.SPAWN, -PI / 2)
		rig.start_job(game.job.kind, safe_pos, safe_yaw, game.job, "flared")
		rig.loaded = false
		game.mode = "fieldwork"
		st.stage = "reconnect"
		sync_visuals(game)
		game.drive_marks.invalidate_pickup()
		return true
	if stage in ["detaching_roll", "waiting_approach"]:
		var loose := _unpack(st.get("loose_pos"), rig.car.position if is_instance_valid(rig.car) else Vector3(406.0, 0.0, 235.0))
		var lyaw := float(st.get("loose_yaw", rig.car.rotation.y if is_instance_valid(rig.car) else 0.0))
		if stage == "detaching_roll" and is_instance_valid(rig.car):
			var fwd := _unpack(st.get("detach_dir"), Vector3.FORWARD)
			var side_vec := fwd.cross(Vector3.UP) * float(st.get("detach_side", 1.0))
			loose = rig.car.position + fwd * 4.0 + side_vec * 3.0
			lyaw = float(st.get("detach_yaw", rig.car.rotation.y))
		rig.recover_to_yard(game.SPAWN, -PI / 2)
		rig.start_job(game.job.kind, loose, lyaw, game.job, "flared")
		rig.loaded = false
		game.mode = "haul"
		st.stage = "waiting_approach"
		st.loose_pos = _pack(loose)
		st.loose_yaw = lyaw
		st.approach_walked = 0.0
		sync_visuals(game)
		game.drive_marks.invalidate_pickup()
		return true
	# Lifting, intake_waiting, or intake_done: settle intake state and play pending Kowalski call in the field.
	if stage == "lifting":
		var origin_pos := _unpack(st.get("lift_origin"), Vector3(400.0, 0.0, 220.0))
		_leave_four_prints(game, origin_pos, float(st.get("lift_yaw", 0.0)))
		_commit_arrival(game, st, true)
	elif stage == "intake_waiting" and not bool(st.get("kowalski_call_done", false)) and not bool(st.get("kowalski_call_started", false)):
		st.kowalski_call_started = true
		game.queue_speech("KOWALSKI", KOWALSKI_STORAGE, true, true, 0.35, "route2_kowalski")
	rig.recover_to_yard(game.SPAWN, -PI / 2)
	if stage_of(game.job) == "intake_waiting":
		rig.loaded = false
		rig.phase = "idle"
		sync_visuals(game)
	game.drive_marks.invalidate_pickup()
	return true

func procedure(game) -> String:
	if not active(game.job):
		return ""
	var st := state(game.job)
	match str(st.get("stage", "initial")):
		"broken_roll", "reconnect":
			return GUIDE_RECONNECT
		"haul_attached":
			if bool(st.get("missed_straight", false)):
				return "Drive the clear straight stretch on Kolpack Rd by the mailboxes to check the hookup."
			return "Drive north on Kolpack Rd toward Brandt’s yard."
		"detaching_roll":
			return CAPTION_CLEAR
		"waiting_approach":
			if game.rig.in_cab:
				if game.rig.is_stopped() and is_instance_valid(game.rig.car) and game.rig.get_truck_position().distance_to(game.rig.car.position) < 42.0:
					return LOG_WALK_BACK
				return "Pull up near the loose wagon on Kolpack Rd, stop, and step out with the winch line."
			if game.rig.phase == "cable":
				return "Walk back to the wagon with the line."
			return "Take the line from the left side panel and walk back to the wagon."
		"lifting":
			return "Watch the wagon."
		"intake_waiting":
			var at: Vector3 = game.rig.get_player_position()
			if game.county.inside_yard_gate(Vector2(at.x, at.z)):
				if game.rig.in_cab:
					return "Park by the amber STORAGE posts and step out to check RUH 220 into storage."
				return "Walk up to RUH 220 between the amber STORAGE posts and check it into storage."
			return "Drive back to Brandt’s yard and check RUH 220 into storage. " + str(st.get("witness_words", KOWALSKI_STORAGE))
	return ""
