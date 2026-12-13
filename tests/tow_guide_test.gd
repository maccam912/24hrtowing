extends "res://tests/shift_test.gd"

const Parking := preload("res://scripts/tow_parking.gd")

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.dispatch_seed = 84
	game._action("play")
	rig = game.rig
	var guide = game.drive_marks
	check(not guide.visible, "a new operator has no marked destination before a call")
	game._action("tutorial_tow")
	check(guide.visible and not game.tow_guidance,"tutorial activates the guide without changing the preference")
	var goal: Vector3 = guide.parking.point
	check(guide.path.size() > 8 and guide.mesh.get_surface_count() == 1, "the guide draws a route through the county")
	var original := PackedVector2Array(guide.path)
	# Miss Main and keep going on County K. The new line begins here and rejoins Main.
	rig.set_spawn(Vector3(-2,0,42),PI)
	game._refresh()
	check(guide.path != original and guide.path[0].distance_to(Vector2(-2,42)) < .2 and
		guide.path[-1].is_equal_approx(Vector2(goal.x,goal.z)), "missing a turn produces a new route to the same parking pocket")
	park_as_guided()
	check(not rig.needs_winch_position() and rig._reaches(), "the marked tutorial parking makes a clear pull")
	rig.in_cab = false
	game._refresh()
	check(not guide.visible and game.work_mark.visible, "exiting switches the line to the worksite mark")

	rig.in_cab = true
	game._refresh()
	check(guide.visible and guide.parking.point == goal, "climbing back in preserves the pickup after stepping out early")

	var slips := []
	for i in 26:
		var ticket: Dictionary = game.Dispatch.ordinary(i,84,slips,true,true)
		slips.append(game.Dispatch.issue_slip(ticket,0,0,1,30,"02:00"))
		if ticket.kind not in Parking.TOW_KINDS: continue
		rig.in_cab = true
		game.accept(ticket)
		game._refresh()
		if not game.tow_guidance:
			check(not guide.visible and not game.work_mark.visible, "ordinary jobs default to landmark navigation")
			game._action("settings_tow_guidance")
			var pose: Dictionary = guide.parking.duplicate()
			game._action("settings_tow_guidance")
			check(not guide.visible, "turning off the assist clears the active marks")
			game._action("settings_tow_guidance")
			check(guide.visible and pose == guide.parking, "enabling mid-call restores the same parking setup")
		check(guide.visible and guide.parking.point.distance_to(rig.job_site) > 8., "mark a useful parking position for %s" % ticket.id)
		if ticket.site == "bridge":
			check_clear_approach("river bridge guardrails")
		park_as_guided()
		check(rig._reaches() and not rig.needs_winch_position(),"usable cable geometry for %s at %s" % [ticket.id,ticket.site])
		if rig.semi or rig.tanker:
			check(rig.car.to_local(rig.drum_point()).z < -rig.car.get_meta("body_size").z-.6,
				"the marked setup puts the drum ahead of the heavy vehicle")
	rig.set_spawn(game.SPAWN,-PI/2)
	game.accept(game.Dispatch.HighCenter.ticket(2,0,0))
	game._refresh()
	check_clear_approach("milk lane poles and barn")
	park_as_guided()
	check(rig._reaches() and not rig.needs_winch_position(),"milk lane setup reaches the grounded axle")
	rig.set_spawn(game.SPAWN,-PI/2)
	game.accept(game.Dispatch.HighCenter.ticket(26,1,0))
	game._refresh()
	check_clear_approach("Lindquist field entrance trees")
	park_as_guided()
	check(rig._reaches() and not rig.needs_winch_position(), "shorter field entrance setup still reaches the car")
	# A rollover can occur in the woods behind the west pasture fence.
	# One end of the sedan faces a clear pull with no drivable approach.
	for recovery: String in ["nose_car", "field_car"]:
		rig.set_spawn(Vector3(-1,0,-340),PI)
		game.accept(game.Dispatch.impossible(27,recovery,Vector3(-24,0,-310),"frames","County K","pasture","Follow K."))
		game._refresh()
		check_clear_approach("west pasture fence and treeline")
		park_as_guided()
		check(rig._reaches() and rig.roll_geometry.has_leverage(rig), "the reachable pasture setup can lower the car")
	check_backing_guide()
	game.job = {}
	game.mode = "available"
	game.pending_slips = [slips[0]]
	game._refresh()
	check(guide.visible and guide.parking.point.distance_to(game.County.Sites.OFFICE_DOOR) < 10., "a completed field pull directs unpaid paperwork to the office")
	game.pending_slips.clear()
	game._refresh()
	check(not guide.visible and not game.work_mark.visible, "filing removes the final marker")
	game.accept(game.campaign.ticket(1050,"commission"))
	game._refresh()
	check(guide.visible and guide.parking.point.distance_to(game.county.story_point("tower_ladder")) < 35., "the investigation guides the truck to the Esker tower")
	check_looksee_guides(slips.slice(0,4))
	game.free()
	if not failures: print("CHECKS PASSED — tutorial override, rerouting, ordinary pickup poses, look-see parking, paperwork and guide lifecycle")
	quit(int(failures>0))

func check_looksee_guides(history: Array) -> void:
	var tickets := [game.Dispatch.looksee(40)]
	for seed_value in 3:
		tickets.append(game.CountyVisits.offer(seed_value,history,41+seed_value,-1))
	var guide = game.drive_marks
	for ticket: Dictionary in tickets:
		rig.set_spawn(game.SPAWN,-PI/2)
		rig.in_cab = true
		game.tow_guidance = false
		game.accept(ticket)
		game._refresh()
		check(not guide.visible and not is_instance_valid(rig.car),"look-see %s starts without a tow or forced guide" % ticket.id)
		game._action("settings_tow_guidance")
		check(guide.visible and guide.path.size() > 8 and guide.mesh.get_surface_count() == 1,
			"enabling the guide draws a road route for %s without a casualty" % ticket.id)
		if not guide.visible: continue
		var goal: Vector3 = guide.parking.point
		check(goal.distance_to(ticket.point) < 25. and not guide.parking.reverse_in,
			"%s parks near the visit instead of the office or a winching setup" % ticket.id)
		park_as_guided()
		var query := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.9,2.0,10.5)
		query.shape = box
		query.collision_mask = rig.bumper_query.collision_mask
		check(not Parking._obstacle(rig,query,rig.truck.global_basis,goal-guide.parking.forward*.85),
			"%s leaves both bumpers clear of buildings and site equipment" % ticket.id)
		rig.in_cab = false
		game._refresh()
		check(not guide.visible,"stepping out at %s clears the driving line" % ticket.id)
		rig.in_cab = true
		game._refresh()
		check(guide.visible and guide.parking.point == goal,"returning to the cab preserves %s parking" % ticket.id)
		resume_shift()
		# Test sessions do not write the separate cab-options file.
		game.tow_guidance = true
		game._refresh()
		guide = game.drive_marks
		check(guide.visible and guide.parking.point == goal,
			"continuing a saved %s restores its active guide" % ticket.id)
		game._action("settings_tow_guidance")
		check(not guide.visible,"turning the assist off clears %s marks" % ticket.id)
		game.tow_guidance = true
		game.pending_slips.clear()
		game._clear_field_job()
		game._refresh()
		check(guide.visible and guide.parking.point.distance_to(game.County.Sites.OFFICE_DOOR) < 10.,
			"reported %s guides its unfiled paperwork to the office" % ticket.id)
		game.pending_slips.clear()
		game._refresh()
		check(not guide.visible,"filing %s clears the final route" % ticket.id)

func park_as_guided() -> void:
	var pose: Dictionary = game.drive_marks.parking
	var hood: Vector3 = pose.forward
	rig.set_spawn(pose.point,atan2(-hood.x,-hood.z))

func check_clear_approach(landmark: String) -> void:
	var path: PackedVector2Array = game.drive_marks.path
	check(path.size() >= 2, "marked approach available at %s" % landmark)
	if path.size() < 2: return
	var query := PhysicsShapeQueryParameters3D.new()
	var truck := BoxShape3D.new()
	truck.size = Vector3(2.6,1.7,9.)
	query.shape = truck
	query.collision_mask = rig.bumper_query.collision_mask
	for i in range(1,path.size()):
		var direction := path[i-1].direction_to(path[i])
		var rotation := Basis(Vector3.UP,atan2(-direction.x,-direction.y))
		for metre in ceili(path[i-1].distance_to(path[i]))+1:
			var point := path[i-1].move_toward(path[i],metre)
			if point.distance_to(path[-1]) > 35.: continue
			if Parking._obstacle(rig,query,rotation,Vector3(point.x,0.,point.y)):
				check(false,"the truck on the marked approach hits the %s at %s" % [landmark,point])
				return

func check_backing_guide() -> void:
	# The flowage approach first passes over the same snow the truck will
	# reverse along. The line must finish both legs without snapping back.
	rig.set_spawn(Vector3(rig.Flowage.ROAD_X,0,-94),0.)
	game.accept(game.campaign.ticket(1050,"bridge"))
	game._refresh()
	var guide = game.drive_marks
	var route: PackedVector2Array = guide.path
	var distances: PackedFloat32Array = guide.distances
	var change: float = guide._reverse_start
	check(is_finite(change),"the bank approach gives the operator a place to stop for reverse")
	if not is_finite(change): return
	var saw_stop := false
	var saw_reverse := false
	for step in ceili(distances[-1])+1:
		var station := minf(step,distances[-1])
		var i := clampi(distances.bsearch(station),1,route.size()-1)
		var direction := route[i-1].direction_to(route[i])
		var at := route[i-1]+direction*(station-distances[i-1])
		var hood := direction if station < change else -direction
		rig.set_spawn(Vector3(at.x,0,at.y),atan2(-hood.x,-hood.y))
		guide.refresh(game,true)
		saw_stop = saw_stop or "double bar" in guide.driving_instruction(rig)
		saw_reverse = saw_reverse or "Back into" in guide.driving_instruction(rig)
	check(saw_stop and saw_reverse and guide.progress > distances[-1]-1.,
		"guide progresses from the forward stop bar to the actual backing spot")
	check(rig.flowage.supported(rig) and rig._reaches(),"the marked stop keeps the wrecker on solid ground with the drum in reach")
