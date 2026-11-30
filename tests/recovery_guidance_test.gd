extends "res://tests/shift_test.gd"

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game._action("play")
	rig = game.rig
	game.tow_guidance = true
	game.account.equipment.snatch_block = true
	game.account.equipment.second_winch = true
	game.fit_equipment()
	# The custody slip unlocks wheel-fault calls. Feed dispatch its actual slips so all
	# later rotation families appear, including the alternate senders and receivers.
	var history := [{"kind":"hold"}]
	var checked := {}
	var sites := {}
	var families := {}
	for i in 240:
		var ticket: Dictionary = game.Dispatch.ordinary(i,84,history,true,true)
		history.append(game.Dispatch.issue_slip(ticket,0,0,1,30,"02:00"))
		if ticket.kind == "passenger": continue # Exercised with actual boarding and unloading in passenger_calls_test.
		var key := "%s/%s/%s" % [ticket.kind,ticket.id,ticket.site]
		if checked.has(key): continue
		checked[key] = true
		families[ticket.id] = true
		sites[ticket.site] = true
		await check_available_trucks(ticket)
	for site: String in game.Dispatch.SITES:
		check(sites.has(site),"the ordinary rotation exercised guidance at "+site)
	for family: String in ["rotation","angie","farm","pool_repair","stuck_plow","squad_pull",
			"jackknife","milk_tanker","pasture_pull","high_center","memorial_ems"]:
		check(families.has(family),"the rotation exercised the "+family+" contract")
	for id: String in game.Dispatch.RECOVERIES:
		var point: Vector3 = game.sightings.FIXED.get(id,Vector3(-24,0,-310))
		if id in ["shoulder_car","walker_car"]: point = Vector3(6,0,-310)
		await check_available_trucks(game.Dispatch.impossible(500,id,point,id,"County K","the reported sedan","Follow K."))
	await check_legacy_tickets()
	game.free()
	if not failures: print("CHECKS PASSED — marked pickups across %d ordinary contract/site combinations and every extraordinary recovery" % checked.size())
	quit(int(failures>0))

func check_legacy_tickets() -> void:
	# Version-one jobs were reconstructed from the index of the active contract.
	var seen := {}
	for completed in 100:
		var ticket: Dictionary = game.Dispatch.legacy_ticket(completed,game.audio.lines)
		if seen.has(ticket.id): continue
		seen[ticket.id] = true
		await check_ticket(ticket)
	for id: String in game.Dispatch.Legacy.OPENING + game.Dispatch.Legacy.ORDINARY.keys():
		check(seen.has(id), "legacy contract reconstructed and guided for " + id)
	# Pre-upgrade Route 2 saves keep the ordinary hookup and can use either truck.
	var mail: Dictionary = game.campaign.ticket(1100,"mail")
	mail.legacy_mail = true
	for carrier: bool in [false,true]:
		rig.use_rollback(carrier)
		await check_ticket(mail)
	rig.use_rollback(false)

func check_available_trucks(ticket: Dictionary) -> void:
	await check_ticket(ticket)
	if game.RollbackDeck.supports(ticket):
		rig.use_rollback(true)
		await check_ticket(ticket)
		rig.use_rollback(false)

func check_ticket(ticket: Dictionary) -> void:
	rig.set_spawn(game.SPAWN,-PI/2)
	rig.in_cab = true
	game.accept(ticket)
	await physics_frame
	game._refresh()
	var guide = game.drive_marks
	var label := "%s at %s on the %s" % [ticket.id,ticket.site,"rollback" if rig.rollback_active else "wrecker"]
	check(guide.visible and guide.path.size() >= 2 and guide.mesh.get_surface_count() == 1,
		"visible driving arrows for "+label)
	if not guide.visible: return
	var pose: Dictionary = guide.parking
	rig.set_spawn(pose.point,atan2(-pose.forward.x,-pose.forward.z))
	check(rig._reaches() and not rig.needs_winch_position(),"marked parking reaches a clear tow eye for "+label)
	if rig.rollback_active and rig.rollback_deck.hauls(rig):
		check(rig.rollback_deck.lined_up(rig),"the carrier can deploy its bed from the marked pickup for "+label)
	rig.in_cab = false
	game._refresh()
	check(game.work_mark.visible and game.work_mark.global_position.is_finite(),"on-foot work marker for "+label)
