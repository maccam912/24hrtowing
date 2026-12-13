extends "res://tests/shift_test.gd"
const Dispatch := preload("res://scripts/dispatch.gd")
const Tutorial := preload("res://scripts/tutorial_tow.gd")

func slip(ticket: Dictionary) -> Dictionary:
	return Dispatch.issue_slip(ticket,0,0,1,65,"03:55")

func check_schedule() -> void:
	for seed_value in 256:
		var history := []
		var first := Dispatch.ordinary(0,seed_value,history)
		history.append(slip(first))
		var haul := Dispatch.ordinary(1,seed_value,history)
		check(Dispatch.early_ridge(1,seed_value,history,haul).is_empty(),"no hard pull before a haul")
		history.append(slip(haul))
		var waiting := Dispatch.ordinary(2,seed_value,history)
		var early := Dispatch.early_ridge(2,seed_value,history,waiting)
		check(early.has("field_berm") and early.site != waiting.site,"an optional third call leaves the regular site free")
		if early.is_empty(): return
		var declined := history+[slip(waiting)]
		var fourth := Dispatch.ordinary(3,seed_value,declined)
		check(Dispatch.early_ridge(3,seed_value,declined,fourth).has("field_berm"),"a fourth-call chance after passing once")
		history.append(slip(early))
		check(Dispatch.early_ridge(3,seed_value,history,waiting).is_empty(),"accepting once retires the early offer")
		waiting.number += 1
		history.append(slip(waiting))
		var repeat := {}
		while history.size()<36:
			var next := Dispatch.ordinary(history.size(),seed_value,history)
			if next.has("field_berm"):
				repeat = next
				break
			history.append(slip(next))
		check(repeat.get("field_berm",0)==-early.field_berm,"opposite axle on the next ridge, seed %d" % seed_value)

func check_roadside() -> void:
	var spot: Dictionary = game.sightings.aftermath.tape_church
	var vin: String = spot.vehicle.vin
	var tape: Dictionary = spot.vehicle.checked_tape.duplicate()
	var original: String = spot.observation_key
	while game.completed<8:
		game._file_slip(slip(Dispatch.ordinary(game.completed,84,game.slips)))
	rig.in_cab = true
	for i in 3:
		rig.set_spawn(Vector3(0,0,169),PI)
		rig.speed = 8.
		for tick in 5: game.RoadsideMemory.survey(game)
		check(spot.get("passes")==i+1 and spot.yaw==0.,"a pass counts once, and the car never changes while in view")
		rig.set_spawn(Vector3(0,0,370),PI)
		game.RoadsideMemory.survey(game)
	rig.stop_motion()
	check(is_equal_approx(absf(spot.yaw),PI) and spot.observation_key!=original,"a familiar roadside car turns once between visits")
	resume_shift()
	spot = game.sightings.aftermath.tape_church
	var scene: Node3D = game.sightings.scene.remnants.tape_church
	var car := scene.get_child(0) as Node3D
	check(spot.vehicle.vin==vin and spot.vehicle.checked_tape==tape and car.global_basis.z.z<-.99,"same dated tape and VIN survive the change and restart")
	rig.in_cab = false
	var mirror: Vector3 = car.get_node("SheriffTape").global_position
	stand(mirror+Vector3.RIGHT*1.04,mirror)
	game._action("interact")
	check(game.desk.page=="checked_tape" and game.sightings.observations.pending.get(spot.observation_key,{}).get("kind")=="turned_roadside","a fresh mirror inspection lets Brandt report the change")

func run() -> void:
	check_schedule()
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.dispatch_seed = 84
	game.desk._touch_mode = true
	game._action("play")
	rig = game.rig
	game._file_slip(slip(Tutorial.ticket(1001)))
	game.pending_slips.append(slip(Dispatch.ordinary(1,84,game.slips)))
	game.rotation_offer = {}
	game._prepare_offers()
	var held: String = game.rotation_offer.vin
	game._refresh()
	await tap_control("radio")
	await tap_control("take_side")
	check(rig.berm!=null and game.job.number==1003 and game.rotation_offer.vin==held,"a pending pull plus the tutorial qualify, with ordinary work held")
	game._action("talk_in")
	var turn: String = game.route_cue
	check(not turn.is_empty() and game.sub_time>0 and game.state.route_cue==turn,"the next turn remains during dispatch speech")
	game._action("interact")
	check(game.route_cue.is_empty() and not rig.in_cab,"turn folded on foot")
	resume_shift()
	stand_at_cab_door(-1)
	game._action("interact")
	check(rig.in_cab and game.route_cue==turn,"requested turn returns on re-entry after Continue")
	game._recovered("hazard")
	check(game.route_cue.is_empty() and game.requested_stop.is_empty(),"the pickup cue expires on a new leg")
	game._dropped()
	rig.in_cab = false
	stand(game.FAX+Vector3.FORWARD,game.FAX)
	game._file_invoice()
	game.desk.dismiss()
	rig.in_cab = true
	check(game.completed==3 and game.rotation_offer.vin==held and game.rotation_offer.number==1004 and game._side_offer().is_empty(),"held regular slip is renumbered after the extra job")
	check_roadside()
	game.free()
	if not failures: print("CHECKS PASSED — 256 schedules, extra and retained calls, cab directions and a familiar roadside car")
	quit(int(failures>0))
