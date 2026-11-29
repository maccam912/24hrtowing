extends "res://scripts/recovery_levers.gd"
## A direct line and a redirected line work opposite sides of the ground pivot.
## One drum hauls the car over center while the other controls the landing.

const HAYFIELD := Vector3(374,0,182)
var fetched := false
var check_cleared := false
var preload_fraction := 0.
var lead_side := 0.0
var holding_drum := ""
var ground_block: Node3D

static func hayfield(draw, county) -> void:
	# Three old corner posts extend from the road into the hay. Leave an
	# open path alongside them for the wrecker and its cable.
	for i in 3:
		var at := HAYFIELD + Vector3(4.+7.*i,0,4.8)
		at.y = county.ground_height(at.x,at.z)
		draw.box(at+Vector3.UP*.54,Vector3(.16,1.08,.16),"wood",true,Vector3(0,0,.045*i))
		draw.box(at+Vector3.UP*1.09,Vector3(.18,.05,.18),"snow")
	for i in 24:
		var at := HAYFIELD + Vector3(cos(i*2.3)*(3.8+i*.49),0,sin(i*2.3)*(4.+i*.43))
		at.y = county.ground_height(at.x,at.z)
		draw.beam(at,at+Vector3(.07,.23,0),.035,.026,"stripe")
		draw.beam(at+Vector3.RIGHT*.12,at+Vector3(.01,.16,.07),.032,.026,"wood")
	for i in 2:
		var at := HAYFIELD + Vector3(-14.-3.*i,0,8.5-i*3.)
		at.y = county.ground_height(at.x,at.z)+.68
		draw.add("cylinder",at,Vector3(1.39,1.60,1.39),"stripe",Vector3(0,.1,PI*.5))
		draw.add("mound",at+Vector3.UP*.47,Vector3(1.61,.46,.98),"snow")

func setup(rig, saved_side := 0.) -> void:
	var direction: Vector3 = rig.drum_point()-rig.job_site
	var axis := travel_axis(rig)
	lead_side = saved_side if saved_side != 0. else (1. if direction.dot(axis)>=0. else -1.)

func has_leverage(rig) -> bool:
	var toward: Vector3 = rig.drum_point()-rig.car.position
	toward.y = 0.
	return absf(toward.normalized().dot(travel_axis(rig))) >= .42

func travel_axis(rig) -> Vector3:
	var local := Vector3.BACK if rig.recovery_kind()=="nose" else Vector3.RIGHT
	return local.rotated(Vector3.UP,rig.job_yaw)

func axle_eye(rig, side: float) -> Vector3:
	var size: Vector3 = rig.car.get_meta("body_size")
	if rig.recovery_kind()=="nose":
		return rig.car.to_global(Vector3(side*size.x*.89,.39,size.z*.63))
	# On its roof the local X axis is reversed. The lifting sling crosses
	# the floor pan from the far wheels to roll over the near roof rail.
	return rig.car.to_global(Vector3(-side*lead_side*size.x,.37,side*.29))

func sling_tail(rig, side: float) -> Vector3:
	var axle := axle_eye(rig,side)
	var reach := Vector3.RIGHT.rotated(Vector3.UP,rig.job_yaw)
	if rig.recovery_kind()=="roll" and rig.special_work<.5: reach *= lead_side
	var at := axle + reach*side*.37
	at.y = rig.ground_height(at)+.62
	return at

func set_block(rig) -> void:
	if is_instance_valid(ground_block): return
	var axis := travel_axis(rig)
	var at: Vector3 = rig.job_site-axis*lead_side*7.5+axis.cross(Vector3.UP)*3.4
	at.y = rig.ground_height(at)
	ground_block = rig.Kit.joint(rig,at,"CheckLineGroundAnchor")
	var kit = rig.Kit.new(ground_block)
	for side: float in [-1.,1.]:
		kit.beam(Vector3(side*.47,0,.09),Vector3(side*.33,.36,-.12),.095,.10,Color("#7d5940"))
		kit.beam(Vector3(side*.33,.34,-.12),Vector3(0,.20,0),.045,.047,Color("#cb9a48"))
	kit.ring(Vector3(0,.22,0),.09,.14,Color("#d49b4d"),Vector3(0,0,PI*.5))
	kit.finish()

func draw_lines(rig) -> void:
	var main := axle_eye(rig,-1.)
	var check := axle_eye(rig,1.)
	var aux: Vector3 = rig.body.to_global(Vector3(.87,1.97,4.10))
	var hand: Vector3 = rig.eyes.global_transform*Vector3(.25,-.32,-.46)
	if rig.phase == "cable":
		rig.cable_strand(main,rig.side_eye(-1.))
		rig.cable_strand(check,rig.side_eye(1.))
		main = rig.side_eye(-1.) if rig.second_line else hand
		check = hand
	rig.cable_strand(rig.drum_point(),main)
	if is_instance_valid(ground_block):
		var sheave: Vector3 = ground_block.position+Vector3.UP*.28
		rig.pulley.global_position = sheave
		rig.cable_strand(aux,sheave)
		rig.cable_strand(sheave,check)
	else:
		rig.pulley.global_position = main

func reverse_drums(rig) -> bool:
	# A nose stand must land wheels first. When the truck is on the roof
	# side the redirected drum draws the high axle; the direct drum restrains it.
	return lead_side<0. if rig.recovery_kind()=="nose" else holding_drum=="main"

func pose(rig, before: float, after: float) -> void:
	var nose: bool = rig.recovery_kind()=="nose"
	var size: Vector3 = rig.car.get_meta("body_size")
	var axis := Vector3.RIGHT if nose else Vector3.BACK
	var upright := Basis(Vector3.UP,rig.job_yaw)
	var direction := -1. if nose else lead_side*(-1. if reverse_drums(rig) else 1.)
	# Read the angle the operator actually left on the brakes. Earlier saves
	# used a different progress curve and can resume at any point on it.
	var old_basis: Basis = rig.car.basis
	var up := upright.inverse()*old_basis.y
	var angle := direction*atan2(Vector2(up.x,up.z).length(),up.y)
	var next_angle := angle*(1.-after)/maxf(.000001,1.-before)
	var next_basis := upright*Basis(axis,next_angle)
	var midpoint := upright*Basis(axis,(angle+next_angle)*.5)
	# Roll without slipping around whichever part of the hull bears the
	# weight now: roof rail, sill, then the tread of the landing tires.
	var contact := Vector3.ZERO
	var lowest := INF
	for side: float in [-1.,1.]:
		for end: float in [-1.,1.]:
			for point: Vector3 in [
				Vector3(side*size.x*.81,size.y+1.23,end*size.z*.28),
				Vector3(side*size.x,size.y+.28,end*size.z),
				Vector3(side*size.x,0,end*size.z*.61)]:
				var height := (midpoint*point).y
				if height < lowest:
					lowest = height
					contact = point
	var center: Vector3 = rig.car.position+old_basis*contact-next_basis*contact
	var foot := center+next_basis*contact
	center.y += rig.ground_height(foot)-foot.y
	rig.car.transform = Transform3D(next_basis,center)

func action(rig, panel: bool) -> String:
	if rig.phase=="flared" and panel and rig._reaches() and rig.snatch_block and rig.second_winch and not has_leverage(rig): return "roll_position"
	if controls: return "roll_leave"
	if rig.phase == "rigged" and rig.special_work >= 1. and not check_cleared:
		if rig.in_range(rig.side_eye(1.),2.3): return "roll_clear"
		if panel: return "roll_hold"
	if rig.phase == "cable" and rig.special_work<1. and rig.second_line and not fetched:
		return "roll_fetch" if panel else ""
	if rig.phase == "rigged" and rig.special_work < 1. and panel:
		return "roll_levers"
	return ""

func instruction(rig) -> String:
	if rig.recovery_kind()=="roll" and holding_drum.is_empty():
		return "Tension check to roll toward truck, main toward block"
	var reversed := reverse_drums(rig)
	if preload_fraction < 1.:
		return "Take slack on the main line" if reversed else "Take slack on the check line"
	if rig.special_work < .5:
		return "Reel the check line through the ground block" if reversed else "Reel main until the load tips"
	return "Pay out main to land on the tires" if reversed else "Pay out check to land on the tires"

func stroke(rig, move: Vector2, dt: float) -> void:
	if not rig.second_winch or not rig.snatch_block:
		release()
		rig.working = false
		return
	var used_dt := minf(dt,float(rig.fuel)/rig.WINCH_FUEL_PER_SECOND)
	var command := move if move.length() > .15 else Vector2.ZERO
	var old_preload := preload_fraction
	var old_progress := float(rig.special_work)
	var main_in := maxf(0.,-command.y)
	var check_in := maxf(0.,-command.x)
	if rig.recovery_kind()=="roll" and holding_drum.is_empty() and maxf(main_in,check_in)>.15:
		holding_drum = "main" if main_in>check_in else "check"
	var reversed := reverse_drums(rig)
	if preload_fraction < 1.:
		var restrain := main_in if reversed else check_in
		preload_fraction = minf(1.,preload_fraction+restrain*used_dt*.65)
	elif rig.special_work < .5:
		var haul := check_in if reversed else main_in
		var anchor: Vector3 = ground_block.position if reversed and ground_block else rig.drum_point()
		var angle := absf((anchor-rig.car.position).normalized().dot(travel_axis(rig)))
		rig.special_work = minf(.5,rig.special_work+haul*used_dt*(.11+.08*angle))
	else:
		var payout := maxf(0.,command.y if reversed else command.x)
		rig.special_work = minf(1.,rig.special_work+payout*used_dt*.135)
	var moved: bool = preload_fraction != old_preload or rig.special_work != old_progress
	if moved:
		rig.fuel = maxf(0.,rig.fuel-used_dt*rig.WINCH_FUEL_PER_SECOND)
		if not rig.working: rig.sound_event.emit("winch_start")
		if rig.special_work != old_progress: pose(rig,old_progress,rig.special_work)
	rig.working = moved and rig.fuel > 0.
	rig.tension = move_toward(rig.tension,(.49+.25*sin(PI*rig.special_work)) if moved else 0.,dt*.65)
	if rig.special_work >= 1.:
		release()
		rig.working = false
		rig.free_line = rig.flat_distance(rig.drum_point(),rig.eyelet_point(rig.line_end))+.30
		rig.sound_event.emit("ratchet")
		rig.show_note("Both axles down. Unpin the check line on the far side.",6.)
	elif rig.fuel <= 0.:
		release()
		rig.working = false
		rig.show_note(rig.reserve_hint(),6.)
