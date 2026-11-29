extends SceneTree

var game
var failures := 0

func check(condition: bool, note: String) -> void:
	if not condition:
		failures += 1
		printerr("Sighting check failed: ",note)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._action("play")
	var director = game.sightings
	var rig = game.rig
	for key: String in ["tape_swamp", "tape_dairy", "tape_church"]:
		var parked: Node3D = director.scene.remnants[key]
		check(parked.has_node("RoadCar/SheriffTape") and not parked.has_node("RoadCar/VehicleLamps"),
			key + " is checked by the sheriff and parked with its lights out")
	check(not director.CLOSE.has("walker") and director.CLOSE.has("woods_car"), "aimless human walker is retired from new draws while woods_car stays")
	game.dispatch_seed = 23
	# Twenty filed and paid ordinary jobs, ignoring the case. Start each real
	# ticket, drive on its road, then finish at the yard using the normal fax.
	for i in 20:
		game._take_rotation()
		var job: Dictionary = game.job
		var p: Vector3 = job.point
		if job.route in ["frames","angie","farm","ff_barn"]: p.x = roundf(p.x/400.)*400.
		else: p.z = roundf(p.z/400.)*400.
		rig.set_spawn(p)
		rig.speed = 6.
		rig.in_cab = false
		director.advance(4.,game)
		check(director.active.is_empty(),"never begins on foot")
		rig.in_cab = true
		rig.tension = .52
		director.advance(4.,game)
		check(director.active.is_empty(),"never begins on a live cable")
		rig.tension = 0
		director.advance(20.,game)
		if i<2: check(director.seen.is_empty(),"first two tickets stay quiet")
		if i==2: check(director.active=="swamp_lights","first sight on ticket three")
		check(director.active != "walker","new drives never draw the retired human walker")
		if not director.active.is_empty():
			director.advance(88.,game)
			director.advance(17.,game)
			check(director.active.is_empty(),"no second major event on the outbound")
		if job.kind == "passenger":
			rig.speed = 0
			rig.set_spawn(rig.get_witness_position()+Vector3(3,0,4))
			rig.offer_front_seat()
			for frame in 1000:
				if rig.phase == "passenger":
					break
				rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,1./60.)
			rig.set_spawn(game.Rides.target(job))
			game._action("interact")
		else:
			game._recovered(job.kind)
		if job.kind=="hazard":
			game.mode="haul"
			rig.loaded=true
			director.advance(20.,game)
			director.advance(88.,game)
			game._dropped()
		rig.set_spawn(game.SPAWN)
		rig.in_cab=false
		rig.foot=game.FAX
		game._action("fax")
		game.desk.dismiss()
		rig.in_cab=true
		check(game.completed==i+1,"ordinary fax %d" % (i+1))
	check(game.campaign.stage==0 and not game.survey.unit_reported and not game.held,"a whole shift can ignore the surveyor")
	check(game.account.earned>0 and director.seen.size()>=5 and director.seen.has("pacing_lights"),"paid ordinary calls encounter lights at multiple tiers")
	check(director.tier(40,0)==4 and director.tier(12,2)==3,"slips or story bring lights closer")
	# Sweep 200 seeds at close/high tiers to verify walker is never drawn while woods_car can be drawn.
	var drew_walker := false
	var drew_woods := false
	for seed_val in 200:
		game.dispatch_seed = seed_val
		game.job = {"number": 1200 + seed_val, "kind": "ditch", "point": Vector3(0, 0, 520), "route": "angie"}
		director.level = 3 if seed_val % 2 == 0 else 4
		director.drive = 1200 + seed_val
		director.seen = {"field_car": 1}
		var pick: String = director._choose(game, "County K", Vector3(0, 0, -245))
		if pick == "walker": drew_walker = true
		if pick == "woods_car": drew_woods = true
	check(not drew_walker and drew_woods, "200 seeds never draw walker while woods_car stays in the close pool")
	game.dispatch_seed = 23

	game._take_rotation()
	rig.set_spawn(Vector3(0,0,-245),0)
	# Build every moving/aftermath set piece, including temporary events unlikely
	# to appear for this drive's seed, and advance each through its ending.
	var ids: Array = director.PACING+director.CLOSE+director.HIGH
	for id: String in ids:
		director._start(id,game,rig.truck.position,"County K",false)
		director._advance_live(director.duration*.48,game,rig.truck.position)
		director._advance_live(director.duration*.60,game,rig.truck.position)
	check(director.aftermath.has("field_car") and director.aftermath.has("woods_tracks"),"live scenes leave physical evidence")
	# A clock skip needs a clear, straight segment that shortens this run.
	game.job = {"number":1040,"kind":"ditch","point":Vector3(0,0,720)}
	game.mode = "fieldwork"
	rig.set_spawn(Vector3(0,0,535),PI)
	rig.in_cab=true
	rig.loaded=false
	rig.phase="scene"
	rig.speed=5.
	var before_seconds: float = game.shift_seconds
	var before_fuel: float = rig.fuel
	var before: Vector3 = rig.truck.position
	game.county.advance_storm(0.)
	director._start("missing_time",game,before,"County K",false)
	director._advance_live(1.65,game,before)
	check(rig.truck.position.distance_to(game.job.point)<before.distance_to(game.job.point) and rig.truck.position.z<600.,"clock skip only advances toward the call")
	check(is_equal_approx(game.shift_seconds,before_seconds+2400.) and is_equal_approx(rig.fuel,before_fuel),"forty missing minutes preserve tank level")
	director._advance_live(2.,game,rig.truck.position)
	rig.loaded=true
	check(not director._jump_point(game).is_finite(),"loaded wrecker is ineligible for missing time")
	rig.loaded=false
	var data: Dictionary = JSON.parse_string(JSON.stringify(director.save_state()))
	director.restore(data,game.county)
	director.snow_over(game.completed+10)
	check(director.aftermath.has("field_car") and not director.aftermath.has("bare_ring"),"upturned car survives ten jobs and a reload while rings snow over")
	check(director.scene.remnants.field_car.has_node("RoadCar/VehicleLamps/TailpipeVapor"),
		"the car set down in the field keeps its running lights and exhaust")

	# Legacy walker_car aftermath recovery still keeps its identity and pay.
	director._record("walker_car", Vector3(24, 0, 560), 0.0, 1, 0.0, "County K")
	var legacy_walker: Dictionary = director.recovery_offer(5, game.county, true, false, true)
	check(not legacy_walker.is_empty() and legacy_walker.has("plate") and legacy_walker.has("vin"), "pre-existing aftermath orders still issue with full identity")

	# Scripted rides: Tou's clearing storm_hole and overhead pass still work; mail no longer triggers carrier_follow.
	director.restore({},game.county)
	game.campaign.stage=4
	game.job.case_id="mail"
	rig.loaded=true
	game.mode="haul"
	director.advance(.1,game)
	check(director.active != "mirror_follow","Route 2 wagon no longer triggers the old carrier_follow mirror pursuit")
	rig.loaded=false
	game.mode="fieldwork"
	game.campaign.stage=6
	game.job.case_id="ride"
	rig.set_spawn(Vector3(441,0,-530))
	director.advance(.1,game)
	check(director.active=="storm_hole","clear patch over Tou")
	game.campaign.evidence.passenger=true
	rig.speed=4.
	director.advance(.1,game)
	check(director.active=="overhead","lights cross the occupied cab on the way out")
	director.advance(director.duration+1.,game)

	# Post-departure silence: zero new live encounters, zero synthetic recovery generation,
	# mundane freight/milk/ditch/plow/passenger calls across 22+ calls (2 offer cycles), overnight clock, and reload.
	game.job = {}
	game.mode = "available"
	game.campaign.stage = game.Campaign.ORDER.size()
	game.account.equipment["snatch_block"] = true
	game.account.equipment["second_winch"] = true
	game.fit_equipment()
	# Place one pre-hold aftermath vehicle before departure to confirm backlog survives with Arlene's line.
	director._record("field_car", Vector3(23, 0, 596), 0.0, 0, 0.0, "County K")
	var backlog_vin: String = director.aftermath.field_car.vehicle.vin
	director.once["story_departed"] = true
	director.standstill.phase = "complete"
	director.clear_post_departure(game)
	game.rotation_offer = {}
	game.completed = 60
	game._take_rotation()
	check(game.job.get("aftermath_key") == "field_car" and game.job.vin == backlog_vin, "recorded pre-hold aftermath car remains recoverable after departure")
	check("Jess’s sheet before we parked" in game.subtitle, "Arlene notes the pre-hold backlog car on acceptance")
	game._recovered(game.job.kind)
	game._dropped()
	game.job = {}
	game.mode = "available"
	# No synthetic post-story cars generated once backlog is worked off.
	check(director.recovery_offer(61, game.county, true, true, true).is_empty(), "post-departure stops generating synthetic roof/ice/tree/gate cars")
	# 24 ordinary post-departure calls across two 11-call cycles + overnight clock + reload.
	var unusual_reply := false
	for k in 24:
		if k == 12:
			game.shift_seconds += 36000.0
			game.save()
			var snap: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))
			game._restore(snap)
			director = game.sightings
		game.rotation_offer = {}
		game._take_rotation()
		var t: Dictionary = game.job
		if t.get("reply", "") in ["displaced_driver","gentle_driver","lost_hours","summer_driver","duane_ditch","freight_lights","milk_herd"]:
			unusual_reply = true
		if "three lights" in str(t.get("dispatch", "")) or "standing in the snow" in str(t.get("dispatch", "")):
			unusual_reply = true
		rig.set_spawn(Vector3(0, 0, -245), 0)
		rig.in_cab = true
		rig.speed = 8.0
		director.advance(25.0, game)
		check(director.active.is_empty(), "no live presence encounter on post-departure call %d" % (k + 1))
		game.job = {}
		game.mode = "available"
		game.completed += 1
	check(not unusual_reply, "24 post-departure calls across two cycles, overnight clock and reload stay ordinary")
	# Scanner sheriff reports stay quiet after departure.
	game.scanner.channel = "sheriff"
	game.scanner.wait_seconds = 0.0
	game.scanner.rx_left = 0.0
	game.scanner.advance(1.0, game)
	check(not game.speaker.begins_with("SCANNER"), "sheriff sighting scanner channel is quiet after departure")

	game.free()
	if failures==0: print("CHECKS PASSED — twenty ordinary shifts, retired walker, sighting tiers, Tou's ride and post-departure county silence")
	quit(int(failures>0))
