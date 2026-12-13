extends Node3D

signal recovered(kind:String)
signal dropped
signal sound_event(id:String)

const WheelFault := preload("res://scripts/damaged_axle.gd")
const PoolRepair := preload("res://scripts/pool_repair.gd")
const WestBay := preload("res://scripts/west_hold_bay.gd")
const Rollback := preload("res://scripts/rollback_deck.gd")
const Flowage := preload("res://scripts/flowage_pull.gd")
const Rollover := preload("res://scripts/rollover.gd")
const WinchedLoad := preload("res://scripts/winched_load.gd")
var winched_load: WinchedLoad
const Levers := preload("res://scripts/recovery_levers.gd")
const Roof := preload("res://scripts/coop_roof.gd")
const TreeRecovery := preload("res://scripts/tree_recovery.gd")
const Truck = preload("res://scripts/rig_truck.gd")
const Scene = preload("res://scripts/rig_scene.gd")
const Semi := preload("res://scripts/semitrailer.gd")
const Reserve := preload("res://scripts/reserve_tank.gd")
const Tanker := preload("res://scripts/milk_tanker.gd")
const Dairy := preload("res://scripts/dairy_transfer.gd")
const RiverLanes := preload("res://scripts/river_lanes.gd")
const DepartingDriver := preload("res://scripts/departing_driver.gd")
const VehicleDrifts = preload("res://scripts/vehicle_drifts.gd")
const Kit = preload("res://scripts/rig_mesh.gd")
const YardDrop = preload("res://scripts/yard_drop.gd")
const Highway := preload("res://scripts/tamarack_highway.gd")
const GAME_MILE := 400.0
const CABLE_REACH := 37.0
const ICE_LINE := 52.0
const TURN_WRECKER := "Park with the rear winch facing the nearest bumper for a clear pull."
const STOW_TO_REPOSITION := "Stow the cable at the yellow panel, then turn the rear winch toward the nearest bumper."
const DRUM_SLIP_NOTE := "Cable slipped. Release the winch and let the drum settle."
const WINCH_FUEL_PER_SECOND := 0.00013
const DRY_RIG_HINT := "Out of diesel. Get in the cab and radio for a fuel can. The rigging can stay in place."
const BOOM_REACH := 15.0
const WALK_EYES := 1.68
const FOOTSTEP_DISTANCE := 2.1
const MPH_PER_MPS := 2.237
const MAX_SPEED := 40.0 / MPH_PER_MPS
const MAX_LOADED := 34.0 / MPH_PER_MPS
const IDLE_RPM := 680.0
# Road speeds in m/s at 2050 RPM, from first gear to overdrive.
const GEAR_TOP_SPEEDS: Array[float] = [3.6, 6.4, 9.5, 12.6, 15.6, 19.2]
const MAX_STEER_ANGLE := deg_to_rad(36.0)
const START_ODO := 82146.2
const CHASE_ELEVATION := 0.25
# The wrecker's visible bodywork has no physics collider.
const TRUCK_PANELS := [
	AABB(Vector3(-1.05,3.16,-1.62),Vector3(2.1,.17,1.73)),
	AABB(Vector3(-.96,1.04,-3.87),Vector3(1.92,.76,2.12)),
	AABB(Vector3(-1.04,1.03,-1.73),Vector3(2.08,1.05,1.73)),
	AABB(Vector3(-1.12,.83,.18),Vector3(2.24,.94,3.95)),
]
var world: Node3D
var truck:Node3D
var body:Node3D
var eyes:=Camera3D.new()
var torch:=SpotLight3D.new()
var car:Node3D
var semi: Semi
var tanker: Tanker
const HighCenter := preload("res://scripts/high_center.gd")
var berm: HighCenter
const Redirect := preload("res://scripts/field_redirect.gd")
var redirect: Redirect
var axle_fault: WheelFault
const Route2 := preload("res://scripts/route2_mail.gd")
var game_owner: Node
var road_wheels: Scene.RoadWheels
var aux_tank: Reserve
var reserve_fuel := 0.0
var tow_signals: Truck.RoadSignals
var car_lamps:Node3D
var beacon_target := Vector3.INF
var bootprints: Array[MeshInstance3D] = []
var bootprint_step := 0
var bootprint_mesh: QuadMesh
var flash_time:=0.0
var rollback_active := false
var rollback_deck: Rollback
var flowage: Flowage
var roll_geometry: Rollover
var rollover: Rollover
var active_levers: Levers:
	get:
		if roof: return roof
		return tree_recovery if tree_recovery else rollover
var roof: Roof
var tree_recovery: TreeRecovery
var special_work := 0.0
var second_line := false
var sighting_calm := 0.0
var road_contact := Vector2(1.,0.) # Tire grip and heat rising from the lane.
var sighting_light := Vector3.INF
var electrical_fade := 0.0
var ems_partner: Node3D
var witness:Node3D
var survey_passenger: Node3D
var flame:Node3D
var chocks:Node3D
var dollies:Node3D
var cable:=MeshInstance3D.new()
var cable_mesh:=ImmediateMesh.new()
var cable_mat:=StandardMaterial3D.new()
const SnowTracks := preload("res://scripts/snow_tracks.gd")
var truck_tracks := SnowTracks.new()
var tow_tracks := SnowTracks.new()
var camera_yaw:=0.0
var camera_pitch:=-.067
var driving_view := "chase"
var chase_heading := 0.0
var chase_orbit := 0.0
var chase_elevation := CHASE_ELEVATION
var chase_look_hold := 0.0
var chase_scene_weight := 0.0
var chase_scene_offset := Vector3.ZERO
var horn_held := false
var horn_tap := 0.0
var in_cab:=true
var foot:=Vector3.ZERO
var speed:=0.0
var motion:=Vector3.ZERO # Velocity at the rear tandem, in world space.
var steering:=0.0 # Equivalent front road-wheel angle in radians, positive right.
var heading:=0.0
var acceleration:=0.0
var compression_brake := 0.0
var drive_gear := 0
var engine_rpm := IDLE_RPM
var engine_load := 0.0
var odo:=START_ODO
var fuel:=.84
var warmth:=1.0
var climate := preload("res://scripts/cab_heater.gd").new()
var spot_on := false
var wear:=0.0
var ground_spring:=0.0
var pitch:=0.0
var roll:=0.0
var phase:="idle"
var kind:=""
var loaded:=false
var lift_blend:=1.0
var working:=false
var tension:=0.0
var job_site:=Vector3.ZERO
var job_yaw:=0.0
var vehicle_identity := {}
var line_end:=-1
var free_line:=0.0
var reverse_timer:=0.0
var slip_cooldown:=0.0
var departures: Array[DepartingDriver] = []
const RiderWalk := preload("res://scripts/passenger_walk.gd")
const Rides := preload("res://scripts/passenger_call.gd")
var boarding_walk: RiderWalk
var exiting_riders: Array[RiderWalk] = []
var walked:=0.0
var dropoff: Dictionary:
	get:
		if axle_fault: return PoolRepair.DROP
		if vehicle_identity.has("sheriff_order"): return WestBay.DROP
		if tanker: return Dairy.DROP
		return RiverLanes.DROP if semi else YardDrop.for_vehicle(kind)
var bumper_shape := BoxShape3D.new()
var bumper_query := PhysicsShapeQueryParameters3D.new()
var ground_period:=0.0
var ground_targets:=Vector3.ZERO
var tire_contacts := PackedFloat32Array([0.,0.,0.,0.,0.,0.])
var assist:=true
var tire_chains:=false:
	set(value):
		tire_chains=value
		if body:
			body.set_chains(value)
var snatch_block := false
var auxiliary_drum: Node3D
var second_winch := false:
	set(value):
		second_winch = value
		if body and value and not auxiliary_drum:
			auxiliary_drum = Semi.fit_auxiliary_drum(body)
		if auxiliary_drum:
			auxiliary_drum.visible = value and not rollback_active
var pulley: Node3D
var highlight:MeshInstance3D
var info:=""
var info_timer:=0.0
var _ready_to_run:=false

func setup(county:Node3D) -> void:
	bumper_shape.size = Vector3(2.34,1.14,.18)
	bumper_query.shape = bumper_shape
	bumper_query.collision_mask = 1 << (preload("res://scripts/county_mesh.gd").OBSTACLE_LAYER-1)
	bumper_query.margin = .025
	if _ready_to_run:
		return
	world=county
	truck=Kit.joint(self,Vector3.ZERO,"Wrecker")
	body=Truck.new()
	truck.add_child(body)
	body.build()
	body.set_chains(tire_chains)
	if second_winch:
		auxiliary_drum = Semi.fit_auxiliary_drum(body)
	pulley = Scene.snatch_block(self)
	add_child(eyes)
	eyes.name="OperatorsEyes"
	eyes.make_current()
	eyes.near=.045
	eyes.far=570.0
	eyes.fov=76.0
	eyes.add_child(torch)
	torch.light_color=Color("#ece6ce")
	torch.light_energy=2.2
	torch.spot_range=38.0
	torch.spot_angle=27.0
	torch.spot_attenuation=1.55
	torch.spot_angle_attenuation=2.1
	torch.shadow_enabled=true
	torch.shadow_bias=.28
	torch.shadow_normal_bias=2.8
	torch.position=Vector3(.15,-.18,-.10)
	torch.visible=false
	cable_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	cable_mat.albedo_color=Color("#7f8683")
	cable_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	cable.mesh=cable_mesh
	add_child(cable)
	highlight=MeshInstance3D.new()
	var ring:=TorusMesh.new()
	ring.inner_radius=.079
	ring.outer_radius=.099
	ring.rings=16
	ring.ring_segments=4
	var mark:=StandardMaterial3D.new()
	mark.albedo_color=Color("#e2c8aa")
	mark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material=mark
	highlight.mesh=ring
	add_child(highlight)
	highlight.visible=false
	truck_tracks.build(self,world)
	tow_tracks.build(self,world)
	_ready_to_run=true
	set_spawn(Vector3.ZERO)
	if rollback_active: use_rollback(true)

func use_rollback(on: bool) -> void:
	rollback_active = on
	if not is_instance_valid(body): return
	if on and not rollback_deck:
		rollback_deck = Rollback.new()
		rollback_deck.assemble(body)
	if rollback_deck: rollback_deck.visible = on
	var lamp_mount: Node3D = rollback_deck.bed if on else body.boom_tip
	if body.work_light.get_parent() != lamp_mount:
		body.work_light.reparent(lamp_mount,false)
		body.work_light.position = Vector3(0,1.09,-2.90) if on else Vector3(0,.13,.1)
		body.work_light.rotation = Vector3(-.28 if on else -.38,PI,0)
	for equipment: Node3D in [body.service_body,body.boom,body.lift,body.get_node("Hydraulics")]:
		equipment.visible = not on
	if auxiliary_drum: auxiliary_drum.visible = second_winch and not on
	if pulley: pulley.visible = snatch_block and not on

func offer_front_seat() -> bool:
	if kind != "passenger" or phase != "scene" or not witness or not is_stopped():
		return false
	var walk := RiderWalk.new(witness,vehicle_identity.driver_variant)
	if not walk.plot(self,passenger_step()):
		show_note("Leave room beside the passenger door and offer the ride again.",5)
		return false
	boarding_walk = walk
	phase = "boarding"
	return true

func passenger_step() -> Vector3:
	return truck.to_global(Vector3(1.78,0,Truck.DOOR.z))

func _seat_rider() -> void:
	witness.hide()
	phase = "passenger"
	set_survey_passenger(true,true)
	boarding_walk = null

func let_rider_out(ticket: Dictionary) -> bool:
	if kind != "passenger" or phase != "passenger" or not is_stopped():
		return false
	var drop: String = Rides.rider(ticket).drop
	var threshold := Rides.inside_door(ticket)
	var sidewalk := Vector3(threshold.x,0,threshold.z-(2.25 if drop == "esker" else 1.5))
	var walker := RiderWalk.new(witness,vehicle_identity.driver_variant)
	witness.position = passenger_step()
	witness.position.y = ground_height(witness.position)
	if _obstructed(truck.to_global(Vector3(0,.80,Truck.DOOR.z)),truck.global_basis.x*1.80) or not walker.plot(self,sidewalk,drop):
		show_note("Pull ahead a little. The passenger needs a clear step to the curb.",5)
		return false
	walker.entering_store = drop == "esker"
	walker.route.append(threshold)
	witness.show()
	witness = null
	exiting_riders.append(walker)
	set_survey_passenger(false)
	sound_event.emit("door")
	return true

func _advance_riders(dt: float) -> void:
	if boarding_walk:
		if not is_stopped():
			boarding_walk = null
			phase = "scene"
			witness.get_node("AnimationPlayer").play("idle")
			show_note("The driver stepped back. Park before offering the front seat.",5)
		elif boarding_walk.advance(self,dt):
			_seat_rider()
			sound_event.emit("door")
			show_note("Passenger aboard.",3)
	for i in range(exiting_riders.size()-1,-1,-1):
		var walker := exiting_riders[i]
		if walker.advance(self,dt):
			walker.person.queue_free()
			exiting_riders.remove_at(i)

func set_survey_passenger(on_board: bool, rider:=false) -> void:
	body.seat_gear.visible = not on_board
	var model := int(vehicle_identity.get("driver_variant",2)) if rider else 3
	if on_board and is_instance_valid(survey_passenger) and survey_passenger.get_meta("model",-1) != model:
		survey_passenger.hide()
		survey_passenger.queue_free()
		survey_passenger=null
	if on_board and not is_instance_valid(survey_passenger):
		survey_passenger = Scene.person(body,false,model)
		survey_passenger.name = "RoadPassenger" if rider else "TouVang"
		survey_passenger.set_meta("model",model)
		survey_passenger.position = Vector3(.54, 1.05, -.43)
		survey_passenger.rotation.y = .16
		var animation := survey_passenger.get_node("AnimationPlayer") as AnimationPlayer
		animation.get_animation("seated").loop_mode = Animation.LOOP_LINEAR
		animation.play("seated")
		animation.advance(0.0)
	if is_instance_valid(survey_passenger):
		survey_passenger.visible = on_board

func set_spawn(at:Vector3, yaw:=0.0) -> void:
	truck.position=at
	truck.position.y=ground_height(at)
	heading=yaw
	chase_heading=yaw
	truck.rotation.y=yaw
	body.rotation=Vector3.ZERO
	ground_spring=0
	ground_period=0
	ground_targets=Vector3(truck.position.y,0,0)
	foot=at
	walked=0.0
	update_eyes()

func recover_to_yard(at: Vector3, yaw: float) -> void:
	in_cab = true
	stop_motion()
	camera_yaw = 0.0
	camera_pitch = -.067
	info_timer = 0.0
	_reset_chase()
	set_spawn(at,yaw)
	eyes.make_current()

func fit_reserve(owned: bool) -> void:
	if owned and not aux_tank:
		aux_tank = Reserve.new()
		aux_tank.install(body)
	if aux_tank:
		aux_tank.visible = owned
		aux_tank.set_reading(reserve_fuel if owned else 0)
	if not owned:
		reserve_fuel = 0.0

func reserve_valve_in_reach() -> bool:
	if in_cab or not is_stopped() or not aux_tank or not aux_tank.visible:
		return false
	var local := body.to_local(foot)
	return local.x > 1.1 and in_range(body.to_global(Reserve.PUMP),1.95)

func reserve_hint() -> String:
	if reserve_fuel > .0001 and aux_tank and aux_tank.visible:
		return "Transfer reserve diesel at the curb-side bed rail, just behind the cab."
	return DRY_RIG_HINT

func stop_motion() -> void:
	compression_brake = 0.0
	speed = 0.0
	motion = Vector3.ZERO
	acceleration = 0.0
	steering = 0.0
	pitch = 0.0
	roll = 0.0
	drive_gear = 0
	engine_load = 0.0
	engine_rpm = IDLE_RPM if fuel > 0 else 0.0
	reverse_timer = 0.0

func ground_height(p:Vector3) -> float:
	if world and world.has_method("surface_point"):
		return world.surface_point(p).y
	if world and world.has_method("ground_height"):
		return world.ground_height(p.x,p.z)
	return 0.0

func road_distance(p:Vector3) -> float:
	if world and world.has_method("road_distance"):
		return world.road_distance(p.x,p.z)
	return 0.0

func cast_ray(a:Vector3,b:Vector3) -> Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(a,b,1)
	return get_world_3d().direct_space_state.intersect_ray(query)

func _wheel_ground(x:float,z:float) -> float:
	var p:Vector3=truck.to_global(Vector3(x,0,z))
	var base:=ground_height(p)
	var hit:=cast_ray(Vector3(p.x,base+1.1,p.z),Vector3(p.x,base-1.8,p.z))
	if not hit.is_empty() and absf(hit.position.y-base)<.45:
		return hit.position.y
	return base

func _suspension(dt:float) -> void:
	ground_period-=dt
	if ground_period<=0:
		ground_period=.065
		for i in body.wheels.size():
			var hub:Node3D = body.wheels[i].get_parent_node_3d()
			tire_contacts[i] = _wheel_ground(hub.position.x,hub.position.z)
		var fl := tire_contacts[0]
		var fr := tire_contacts[3]
		var bl := (tire_contacts[1]+tire_contacts[2])*.5
		var br := (tire_contacts[4]+tire_contacts[5])*.5
		var loaded_sag := .058 if loaded else 0.0
		if loaded and road_wheels:
			# Lifting the engine end puts more weight on the tandem.
			loaded_sag *= 1.07 if line_end < 0 else .82
			if car.get_meta("body_size") == Scene.PICKUP_SIZE: loaded_sag *= 1.25
		ground_targets=Vector3((fl+fr+bl+br)*.25-loaded_sag,atan2((fl+fr-bl-br)*.5,Truck.WHEELBASE)+loaded_sag*.50,atan2((fr+br-fl-bl)*.5,2.0*Truck.HALF_TRACK))
	ground_spring+=((ground_targets.x-truck.position.y)*60.0-ground_spring*13.0)*dt
	truck.position.y+=ground_spring*dt
	var sprung_pitch:=ground_targets.y+clampf(acceleration*.003,-.036,.024)
	pitch=lerpf(pitch,sprung_pitch,1-exp(-6.8*dt))
	var lateral_accel := speed * speed * tan(steering) / Truck.WHEELBASE
	roll=lerpf(roll,ground_targets.z+clampf(lateral_accel*.008,-.06,.06),1-exp(-6*dt))
	body.rotation=Vector3(pitch,0,roll)
	body.place_tires(tire_contacts)

func _obstructed(a:Vector3,displacement:Vector3) -> bool:
	if displacement.length_squared()<.000001:
		return false
	var hit:=cast_ray(a,a+displacement)
	return not hit.is_empty() and absf((hit.normal as Vector3).y)<.72

func truck_obstacle(step:Vector3, turn:float) -> bool:
	if step.is_zero_approx(): return false
	for z in [-4.06,6.43 if rollback_active else 4.22]:
		# A thin pole can pass between both corner rays. Sweep the entire bumper
		# through its travel, including its sideways arc around the tandem.
		var offset := truck.global_basis.z*float(z)
		bumper_query.transform = Transform3D(truck.global_basis.rotated(Vector3.UP,turn*.5),truck.global_position+offset+Vector3.UP*.98)
		bumper_query.motion = step+offset.rotated(Vector3.UP,turn)-offset
		var clearance := get_world_3d().direct_space_state.cast_motion(bumper_query)
		if clearance[0] < 1.: return true
		for x in [-1.12,1.12]:
			var corner:Vector3=truck.global_basis*Vector3(x,.91,z)
			var sweep:=step+corner.rotated(Vector3.UP,turn)-corner
			if _obstructed(truck.global_position+corner,sweep+sweep.normalized()*.08):
				return true
	# Out in a work scene, the bumper stops against the casualty.
	if car and phase in ["scene","flared","cable","rigged"]:
		if semi and semi.crosses_wrecker(truck,step,turn,speed): return true
		var tip_offset:Vector3 = truck.global_basis.z*((6.43 if rollback_active else 3.95) if speed < 0. else -3.95)
		var at:=car.to_local(truck.global_position+step+tip_offset.rotated(Vector3.UP,turn))
		var old:=car.to_local(truck.global_position+tip_offset)
		var size: Vector3 = car.get_meta("body_size")
		if absf(at.x)<size.x+1.04 and absf(at.z)<size.z-.04 and Vector2(at.x,at.z).length_squared()<Vector2(old.x,old.z).length_squared():
			return true
	if loaded and rollback_active:
		var predicted := Transform3D(Basis(Vector3.UP,turn)*car.global_basis,truck.position+step+(car.position-truck.position).rotated(Vector3.UP,turn))
		return load_obstructed(car,predicted,.95,1.23,[-2.12,0.,2.12])
	if loaded and road_wheels:
		var z := line_end*road_wheels.axle_z
		var size: Vector3 = car.get_meta("body_size")
		var pose := forecast_tow(step,turn,z,-z)
		return load_obstructed(car,pose,size.x,.72,[-size.z,-size.z*.5,0.,size.z*.5,size.z])
	if loaded and tanker:
		var pose := forecast_tow(step,turn,Tanker.FRONT_AXLE,Tanker.REAR_AXLE)
		return load_obstructed(tanker,pose,Tanker.SIZE.x,1.0,[-Tanker.SIZE.z,0,Tanker.SIZE.z])
	return loaded and semi != null and semi.tow_obstructed(self,step,turn)

# The horizontal travel of the underlift kingpin about the rear tandem.
# Sprung body pitch, roll and movement of the lift change the load's pose
# without driving the tires sideways across the road.
func _pin_travel(step: Vector3, turn: float) -> Vector3:
	var arm := truck.global_basis.z*Truck.HITCH.z
	return step+arm.rotated(Vector3.UP,turn)-arm

func _tow_yaw(pin_travel: Vector3, truck_yaw: float, wheelbase: float, rear_hook: bool) -> float:
	var yaw := car.rotation.y-(PI if rear_hook else 0.)
	if not pin_travel.is_zero_approx():
		var axle := Vector3.BACK.rotated(Vector3.UP,yaw)*wheelbase-pin_travel
		yaw = atan2(axle.x,axle.z)
	return truck_yaw+clampf(angle_difference(truck_yaw,yaw),-PI/3,PI/3)

func forecast_tow(step: Vector3, turn: float, front_axle: float, rear_axle: float) -> Transform3D:
	var travel := _pin_travel(step,turn)
	var rear_hook := front_axle>rear_axle
	var yaw := _tow_yaw(travel,heading+turn,absf(front_axle-rear_axle),rear_hook)
	var pose := Basis(Vector3.UP,yaw+(PI if rear_hook else 0.0))
	var at := _hitch()+travel-pose*Vector3(0,0,front_axle)
	at.y = car.position.y
	return Transform3D(pose,at)

func load_obstructed(payload: Node3D, pose: Transform3D, half_width: float, probe_height: float, stations: Array) -> bool:
	for side:float in [-1.,1.]:
		for z:float in stations:
			var local := Vector3(side*half_width,probe_height,z)
			var from := payload.to_global(local)
			var sweep := pose*local-from
			sweep.y = 0
			if _obstructed(from,sweep): return true
	return false

func set_controls(move:Vector2,look:Vector2,operate:bool,brake:bool,dt:float,on_ladder := false) -> void:
	if not _ready_to_run: return
	road_contact = world.road_contact(get_player_position()) if world and world.has_method("road_contact") else Vector2(1.,0.)
	dt=minf(dt,.0667)
	info_timer=maxf(0,info_timer-dt)
	if in_cab and driving_view == "chase":
		if not look.is_zero_approx() or absf(speed)>1.0 or chase_scene_weight<1.0:
			chase_scene_weight=move_toward(chase_scene_weight,0.0,dt*1.5)
		chase_orbit = wrapf(chase_orbit-look.x,-PI,PI)
		chase_elevation = clampf(chase_elevation+look.y,-0.08,0.95)
		if not look.is_zero_approx():
			chase_look_hold = 1.4
		else:
			chase_look_hold = maxf(0.0,chase_look_hold-dt)
			if chase_look_hold == 0.0 and absf(speed) > 1.5:
				chase_orbit = lerp_angle(chase_orbit,0.0,1.0-exp(-2.5*dt))
				chase_elevation = lerpf(chase_elevation,CHASE_ELEVATION,1.0-exp(-2.5*dt))
	else:
		camera_yaw=wrapf(camera_yaw-look.x,-PI,PI)
		camera_pitch=clampf(camera_pitch-look.y,-1.34,1.29)
	var pin_travel := Vector3.ZERO
	var braking := in_cab and (brake or speed*move.y > .20)
	if in_cab:
		pin_travel = _drive(move,brake,dt)
		chase_heading = lerp_angle(chase_heading,heading,1.0-exp(-5.5*dt))
	else:
		_update_engine(0.0,dt)
		if not on_ladder and not (active_levers and active_levers.holds_operator(move)):
			_walk(move,dt)
		_face_operator(dt)
		_suspension(dt)
	body.weather_mirrors(dt,sighting_calm,speed,fuel > 0)
	if body.search_beam:
		if in_cab:
			var spot_yaw := camera_yaw if driving_view == "cab" else wrapf(chase_heading+chase_orbit-heading,-PI,PI)
			body.point_spot(spot_on,spot_yaw,camera_pitch if driving_view == "cab" else -.06)
		elif body.search_on:
			body.point_spot(false,0,0)
	if active_levers and active_levers.controls:
		active_levers.stroke(self,move,dt)
		active_levers.frame_load(self,look,dt)
	else:
		_winch(operate,dt)
	if berm and not berm.cleared: berm.seat_blocks(self,dt)
	_trail(dt,pin_travel)
	if absf(speed)>.05: _lay_tracks()
	var backing := in_cab and speed < -.10
	var signals: Truck.RoadSignals = rollback_deck.signals if rollback_active else body.signals
	signals.set_lit(braking,backing)
	if tow_signals: tow_signals.set_lit(loaded and braking,loaded and backing)
	update_eyes()
	_cable_curve()
	update_highlight()
	climate.advance(self,dt)
	if fuel>0:
		fuel=maxf(fuel-dt*.000017,0)
	body.glass_material.set_shader_parameter("cold",1.0-climate.air)
	body.move_driver_window(climate.cracked,dt)
	body.animate(dt,speed,steering,engine_rpm,tension,fuel,odo,compass_degrees(),in_cab and driving_view == "cab",beacons_active())

func beacons_active() -> bool:
	if beacon_target.is_finite():
		return flat_distance(truck.position,beacon_target) < 75.0
	return not loaded and phase != "departing" and near_casualty(70.0)

func _drive(move:Vector2, handbrake:bool, dt:float) -> Vector3:
	var forward:Vector3=-truck.global_basis.z
	var throttle:float=-move.y
	compression_brake = 0.
	if absf(throttle)<.04 and not handbrake and speed>2.6 and fuel>0.:
		var front := (tire_contacts[0]+tire_contacts[3])*.5
		var rear := (tire_contacts[1]+tire_contacts[2]+tire_contacts[4]+tire_contacts[5])*.25
		var descent := (rear-front)/Truck.WHEELBASE
		compression_brake = smoothstep(.011,.083,descent)*smoothstep(2.6,5.1,speed)
	var road_dist:=road_distance(truck.position)
	var offroad:=smoothstep(5.1,11.0,road_dist)
	# A packed yard and parking lots provide the same support as a road.
	if Rect2(-65,-90,68,61).has_point(Vector2(truck.position.x,truck.position.z)) or RiverLanes.LOT.has_point(Vector2(truck.position.x,truck.position.z)):
		offroad=0
	var prev:=speed
	var packed_speed := (37. / MPH_PER_MPS if rollback_active else MAX_LOADED) if loaded else MAX_SPEED
	var snow_speed := 7.2 if loaded else 9.1
	if tire_chains:
		snow_speed *= 1.30
	var load_factor := 0.80 if loaded and vehicle_identity.get("heavy_recovery",false) else 1.0
	if tanker and loaded:
		load_factor *= .88
		if handbrake:
			load_factor *= 1.0-clampf(tanker.surge.y,0,1)*.36
		if Dairy.APRON.has_point(Vector2(truck.position.x,truck.position.z)):
			offroad = 0
	var max_forward := lerpf(packed_speed,snow_speed,offroad) * load_factor
	var tire_grip:float=1.36 if tire_chains else 1.0
	var surface := road_contact.x
	if tire_chains and surface<1.: surface = lerpf(surface,1.,.50)
	tire_grip *= surface
	var coast_decel := .56 + offroad*.78 + speed*speed*.0018
	var demand := 0.0
	if is_chocked():
		speed = 0.0
		if fuel > 0.0 and absf(throttle) > .04 and info_timer <= 0:
			show_note("Wheels chocked. Step out and finish or stow the rigging.",4)
	elif handbrake:
		speed=move_toward(speed,0,dt*(5.2 if loaded else 7.2)*tire_grip*load_factor)
		if absf(speed)<.20 and absf(prev)>=.20: sound_event.emit("air_brake")
	elif absf(throttle)>.04 and fuel > 0.0:
		var reversing:=speed*throttle<-.20
		var target:float=throttle*(max_forward if throttle>0 else 5.15)
		var accel := 2.44
		if reversing:
			accel = (3.8 if loaded else 5.8) * tire_grip
		elif throttle > 0:
			# The diesel pulls steadily out of the yard, then gains speed slowly above 30 mph.
			var road_pull := lerpf(1.0, .10, smoothstep(8.5, 13.4, speed))
			accel = (1.0 if loaded else 1.45) * road_pull
		if tire_chains and not reversing:
			accel *= lerpf(1.0,1.28,offroad)
		var rate := coast_decel if speed > target and throttle > 0 else accel * load_factor
		speed=move_toward(speed,target,rate*dt)
		if not reversing:
			# Ease back once the truck reaches its governed road speed.
			var pulling := smoothstep(0.0, 2.5, absf(target)-absf(speed))
			demand = absf(throttle) * lerpf(.52, .87, pulling)
			if loaded:
				demand = minf(1.0, demand * 1.2)
	else:
		speed=move_toward(speed,0,coast_decel*dt)
	if fuel<=0 and info_timer<=0: show_note(reserve_hint() if reserve_fuel > .0001 else "Tank empty. Use the cab radio to call Arlene for a fuel can.",6.0)
	# Digital controls use full steering lock in the yard and finer angles at road speed.
	var cornering_grip := (3.05 if loaded else 4.25) * tire_grip
	if loaded and tanker:
		cornering_grip *= 1.0-clampf(absf(tanker.surge.x),0,1)*.32
	var lock_angle := minf(MAX_STEER_ANGLE, atan2(Truck.WHEELBASE*cornering_grip, speed*speed))
	var steer_rate := lock_angle * (2.0 if absf(move.x) > .04 else 2.8)
	steering = move_toward(steering, clampf(move.x,-1,1)*lock_angle, steer_rate*dt)

	# Integrate the rear tandem along its rolling direction. The cab swings around
	# that axle, and signed travel automatically reverses the arc when backing up.
	var distance := speed * dt
	var turn := -distance * tan(steering) / Truck.WHEELBASE
	var midway := forward.rotated(Vector3.UP, turn*.5)
	var right := midway.cross(Vector3.UP)
	var next_forward := forward.rotated(Vector3.UP,turn)
	# Above yard speed, momentum can push the drive tires sideways on snow.
	var slip_limit := maxf(0.0,absf(speed)-4.2) * (0.27 if loaded else 0.34)
	var lateral_speed := clampf(motion.dot(right)*exp(-1.85*tire_grip*dt),-slip_limit,slip_limit)
	if loaded and tanker:
		lateral_speed += tanker.surge.x*minf(absf(speed)*.25,3.0)*dt
	motion = midway*speed + right*lateral_speed
	var step := motion*dt + (next_forward-forward)*Truck.REAR_AXLE_Z
	if truck_obstacle(step,turn):
		wear=minf(1,wear+clampf(absf(speed)-4,0,12)*.0015)
		motion=Vector3.ZERO
		speed=0
		step=Vector3.ZERO
		turn=0.0
	# The storm boundary softens to a stop; reverse remains available.
	var p:=truck.position+step
	if Highway.boundary_distance(p) > Highway.boundary_distance(truck.position):
		step=Vector3.ZERO
		turn=0.0
		motion=Vector3.ZERO
		speed=0
	var pin_travel := _pin_travel(step,turn) if loaded and not rollback_active else Vector3.ZERO
	truck.position+=step
	heading=wrapf(heading+turn,-PI,PI)
	truck.rotation.y=heading
	var driven := absf(speed)*dt
	odo+=driven/GAME_MILE
	fuel=maxf(0,fuel-driven*(.000065 if loaded else .000046))
	acceleration=clampf((speed-prev)/dt,-11,6)
	if loaded and tanker:
		tanker.step_liquid(dt,Vector2(-speed*speed*tan(steering)/Truck.WHEELBASE*.31,-acceleration*.23))
	_update_engine(demand,dt)
	reverse_timer=maxf(0.0,reverse_timer-dt)
	if speed<-.10 and is_zero_approx(reverse_timer):
		reverse_timer=1.0
		sound_event.emit("reverse")
	_suspension(dt)
	return pin_travel

func _update_engine(demand:float, dt:float) -> void:
	# Downshift below the upshift point so easing off won't hunt between gears.
	while drive_gear < GEAR_TOP_SPEEDS.size()-1 and speed > GEAR_TOP_SPEEDS[drive_gear]:
		drive_gear += 1
	while drive_gear > 0 and speed < GEAR_TOP_SPEEDS[drive_gear-1] * .78:
		drive_gear -= 1
	var gear_speed := 6.1 if speed < 0.0 else GEAR_TOP_SPEEDS[drive_gear]
	engine_load = demand
	var target_rpm := maxf(IDLE_RPM + 570.0*demand, 2050.0*absf(speed)/gear_speed)
	if fuel <= 0:
		target_rpm = 0.0
		engine_load = 0.0
	engine_rpm = lerpf(engine_rpm, target_rpm, 1.0-exp(-6.0*dt))

func _walk(move:Vector2, dt:float) -> void:
	if roof and roof.step(self,move,dt): return
	var dir:=Vector3(move.x,0,move.y).rotated(Vector3.UP,camera_yaw)
	var start:=foot
	var pace := 3.0 if phase == "cable" else 3.55
	var dest := foot+dir.limit_length(1)*dt*pace
	var local:=truck.to_local(dest)
	var tail := (lerpf(6.43,9.22,rollback_deck.extension) if rollback_active else 4.22)
	if absf(local.x)<1.34 and local.z<tail and local.z> -4.11:
		var before:=truck.to_local(foot)
		if absf(before.x)>=1.32: local.x=signf(before.x)*1.35
		else: local.z=tail+.01 if before.z>0 else -4.12
		dest=truck.to_global(local)
	if car and car.visible:
		var c:=car.to_local(dest)
		var size: Vector3 = car.get_meta("body_size")
		if absf(c.x)<size.x+.14 and absf(c.z)<size.z+.18:
			var old:=car.to_local(foot)
			if absf(old.x)>size.x+.11: c.x=signf(old.x)*(size.x+.15)
			else: c.z=(size.z+.19) * (1.0 if old.z>0 else -1.0)
			dest=car.to_global(c)
		if semi: dest = semi.outside_trailer(dest,foot)
	if flowage and phase=="cable": dest = flowage.limit_hook_walk(self,foot,dest)
	var eye:=foot+Vector3.UP*.80
	if _obstructed(eye,dest-foot+dir*.17):
		var x_move:=Vector3(dest.x-foot.x,0,0)
		var z_move:=Vector3(0,0,dest.z-foot.z)
		if _obstructed(eye,x_move+x_move.normalized()*.17): dest.x=foot.x
		if _obstructed(eye,z_move+z_move.normalized()*.17): dest.z=foot.z
	if Highway.boundary_distance(dest) > Highway.boundary_distance(foot):
		dest = foot
	dest.y=ground_height(dest)
	foot=dest
	walked+=Vector2(foot.x-start.x,foot.z-start.z).length()
	if walked>=FOOTSTEP_DISTANCE:
		walked-=FOOTSTEP_DISTANCE
		sound_event.emit("footstep")
		_leave_bootprint()

func _leave_bootprint() -> void:
	if not world or not ("materials" in world) or not world.materials.has("bootprint") or (world.has_method("indoors") and world.indoors(foot)):
		return
	var side := Vector3.RIGHT.rotated(Vector3.UP, camera_yaw) * (0.12 if bootprint_step % 2 == 0 else -0.12)
	if not bootprint_mesh:
		bootprint_mesh = QuadMesh.new()
		bootprint_mesh.size = Vector2(0.22, 0.39)
		bootprint_mesh.orientation = PlaneMesh.FACE_Y
		bootprint_mesh.material = world.materials["bootprint"]
	var mark: MeshInstance3D
	if bootprints.size() < 48:
		mark = MeshInstance3D.new()
		mark.mesh = bootprint_mesh
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
		bootprints.append(mark)
	else:
		mark = bootprints[bootprint_step % bootprints.size()]
	var at := foot + side
	at.y = ground_height(at) + 0.055
	mark.position = at
	# The sole points along local -Z, matching the view even when backing or strafing.
	mark.rotation = Vector3(0.0, camera_yaw + (-0.08 if bootprint_step % 2 == 0 else 0.08), 0.0)
	bootprint_step += 1

func toggle_driving_view() -> void:
	if not in_cab:
		return
	driving_view = "cab" if driving_view == "chase" else "chase"
	camera_yaw = 0.0
	camera_pitch = -.067
	_reset_chase()
	_frame_nearby_car()
	update_eyes()

func _reset_chase() -> void:
	chase_heading = heading
	chase_orbit = 0.0
	chase_elevation = CHASE_ELEVATION
	chase_look_hold = 0.0
	chase_scene_weight = 0.0

func _frame_nearby_car() -> void:
	if driving_view!="chase" or absf(speed)>.65 or phase not in ["scene","flared","departing"] or not near_casualty(CABLE_REACH):
		return
	# Across the shoulder, both vehicles are visible and the wrecker cannot
	# hide a car that was just behind it when the operator returned to the cab.
	chase_scene_offset=car.global_position-truck.global_position
	var side:=Vector3(-chase_scene_offset.z,0,chase_scene_offset.x).normalized()
	if side.dot(truck.global_basis.x)>0.0: side=-side
	var view:Vector3=(side*.85+truck.global_basis.z*.35).normalized()
	chase_orbit=wrapf(atan2(view.x,view.z)-heading,-PI,PI)
	chase_scene_weight=1.0

func _update_chase() -> void:
	# Start the boom above the cab so it can shorten over the roof in tight yards.
	var pivot := truck.global_position + Vector3.UP*3.7
	var behind := Vector3.BACK.rotated(Vector3.UP,chase_heading+chase_orbit)
	var length := 17.0 if loaded else 11.2
	var focus:Vector3=truck.global_position+Vector3.UP*2.05-behind*(.35 if loaded else 2.6)
	if chase_scene_weight>0.0 and car:
		pivot+=chase_scene_offset*.48*chase_scene_weight
		focus=focus.lerp(truck.global_position+chase_scene_offset*.48+Vector3.UP*1.2,chase_scene_weight)
		length+=chase_scene_offset.length()*.65*chase_scene_weight
	elif loaded and car:
		# Aim over the coupling, keeping the free axle in the lower half of the view.
		focus=truck.global_position.lerp(car.global_position,.32)+Vector3.UP*1.45
	var offset := (behind*cos(chase_elevation) + Vector3.UP*sin(chase_elevation))*length
	var hit := cast_ray(pivot,pivot+offset)
	if not hit.is_empty():
		offset = offset.normalized()*maxf(0.0,pivot.distance_to(hit.position)-0.35)
	var at := pivot + offset
	at.y = maxf(at.y,ground_height(at)+0.55)
	# The high boom can clear a sign while the driver's view of the truck
	# still passes through its face.
	var obstruction := cast_ray(focus,at)
	if not obstruction.is_empty():
		var clearance := maxf(0.05,focus.distance_to(obstruction.position)-0.35)
		at = focus + focus.direction_to(at)*clearance
	eyes.global_position = at
	eyes.look_at(focus,Vector3.UP)

func update_eyes() -> void:
	if berm and berm.bundle: berm.bundle.visible = berm.collected and berm.placed!=3 and not berm.cleared and not in_cab
	eyes.fov = 62.0 if in_cab and driving_view == "chase" else 76.0
	if in_cab and driving_view == "chase":
		_update_chase()
	elif in_cab:
		var view:=body.global_transform*Transform3D(Basis.from_euler(Vector3(camera_pitch,camera_yaw,0),EULER_ORDER_YXZ),Truck.EYE)
		eyes.global_transform=view
	else:
		eyes.global_position=foot+Vector3.UP*WALK_EYES
		eyes.rotation=Vector3(camera_pitch,camera_yaw,0)
	torch.visible=not in_cab

func wipeable_mirror() -> int:
	if in_cab:
		return -1
	for i in body.mirror_centers.size():
		if body.mirror_ice[i] < .12:
			continue
		var target: Vector3 = body.mirror_centers[i].global_position
		var towards := target-eyes.global_position
		if towards.length() < 2.6 and towards.normalized().dot(-eyes.global_basis.z) > .96:
			return i
	return -1

func heading_degrees() -> float:
	return fposmod(-rad_to_deg(heading),360)

func set_sighting(calm: float, light_at: Vector3, electrical: float) -> void:
	sighting_calm = clampf(calm,0,1)
	sighting_light = light_at
	# Preserve road visibility when braking hard or working up a grade.
	electrical_fade = clampf(electrical,0,1)
	if absf(acceleration) > 4.5 or absf(pitch) > .10:
		electrical_fade = 0.0
	body.set_electrics(electrical_fade)

func compass_degrees() -> float:
	if sighting_light == Vector3.INF:
		return heading_degrees()
	var toward := sighting_light - truck.global_position
	var bearing := atan2(toward.x,-toward.z)
	return fposmod(rad_to_deg(lerp_angle(deg_to_rad(heading_degrees()),bearing,sighting_calm)),360.0)

func start_job(job_kind:String,target:Vector3,yaw:float,ticket := {},initial_phase := "scene") -> void:
	end_job()
	kind=job_kind
	phase=initial_phase
	job_site=target
	job_yaw=yaw
	# Saves made before dispatch recorded a model used the site to choose one.
	var old_variant: int = (2 if target.x>0 else 3) if kind=="hazard" else (0 if target.x<100 else 1)
	var variant := int(ticket.get("variant",old_variant))
	vehicle_identity = {"variant":variant,"driver_variant":int(ticket.get("driver_variant",old_variant)),
		"plate":ticket.get("plate",""),"vin":ticket.get("vin",""),"heavy_recovery":ticket.get("heavy_recovery",false)}
	for key in ["field_berm", "field_gate", "wheel_fault", "wheel_side", "sheriff_order", "case_id", "cot_released", "rider", "recovery", "fold", "paint", "gallons", "seal", "two_drum_roll", "canopy_spreader", "mail", "running", "open_door", "untaped"]:
		if ticket.has(key):
			vehicle_identity[key] = ticket[key]
	if ticket.has("checked_tape"):
		vehicle_identity.checked_tape = ticket.checked_tape
	if kind == "hold":
		vehicle_identity.open_door = true
	car=Scene.car(self,kind,variant,vehicle_identity,kind in ["hazard","hold","ditch"])
	road_wheels = car.get_node_or_null("RoadWheels") as Scene.RoadWheels
	semi = car as Semi
	tanker = car as Tanker
	car.position=Vector3(target.x,ground_height(target),target.z)
	car.rotation.y=yaw
	match recovery_kind():
		"milk":
			var left := car.to_global(Vector3.LEFT*Tanker.SIZE.x)
			var right := car.to_global(Vector3.RIGHT*Tanker.SIZE.x)
			car.rotation.z = clampf(atan2(ground_height(right)-ground_height(left),Tanker.SIZE.x*2),-.17,.17)
			VehicleDrifts.place(car,ground_height)
		"semi":
			semi.park_at(car.position,yaw,vehicle_identity.get("fold",1.12),ground_height)
		"roll":
			car.rotation.z = PI
			car.position.y += Scene.SEDAN_SIZE.y + 1.25
		"nose":
			car.rotation.x = -PI/2
			car.position.y += Scene.SEDAN_SIZE.z
		"roof", "tree":
			car.position.y += target.y if target.y > 0 else (4.75 if recovery_kind()=="roof" else 5.0)
		"gate":
			car.position.y += target.y
		"":
			if vehicle_identity.has("field_berm"):
				berm = HighCenter.new(car,int(vehicle_identity.field_berm),ground_height)
				berm.pack_truck(self)
			elif vehicle_identity.has("wheel_fault"):
				WheelFault.settle_on_shoulder(car,ground_height)
			elif road_wheels and kind == "ditch":
				WheelFault.settle_on_shoulder(car,ground_height)
			elif kind == "hazard" and not vehicle_identity.get("running",false):
				if road_wheels: WheelFault.settle_on_shoulder(car,ground_height)
				VehicleDrifts.place(car, ground_height)
			elif _county_plow():
				var nose := car.to_global(Vector3.FORWARD*3.4)
				var tail := car.to_global(Vector3.BACK*3.2)
				car.rotation.x = clampf(atan2(ground_height(nose)-ground_height(tail),6.6),-.17,.17)
				VehicleDrifts.place(car,ground_height)
	if recovery_kind() == "ice" and Flowage.on_flowage(job_site):
		flowage = Flowage.new()
		flowage.fit_marks(self)
	if recovery_kind() == "roof" and vehicle_identity.get("canopy_spreader",false): roof = Roof.new()
	if vehicle_identity.has("field_gate"): redirect = Redirect.new(int(vehicle_identity.field_gate))
	if vehicle_identity.has("wheel_fault"):
		axle_fault = WheelFault.new(vehicle_identity)
		if phase in ["scene","flared","cable","rigged"]: axle_fault.drag_mark(self)
	if recovery_kind() == "tree": tree_recovery = TreeRecovery.new()
	if _roll_job():
		roll_geometry = Rollover.new()
		roll_geometry.setup(self)
		if vehicle_identity.get("two_drum_roll",false): rollover = roll_geometry
	set_car_lamps("running" if _running_car() else "hazard")
	if kind in ["ditch","hold","passenger"] or semi or tanker or vehicle_identity.has("sheriff_order"):
		witness=Scene.person(self,kind=="hold" or vehicle_identity.has("sheriff_order"),vehicle_identity.driver_variant)
		var point:Vector3=car.to_global(Vector3(-2.4,0,1.65))
		witness.position=Vector3(point.x,ground_height(point),point.z)
		witness.rotation.y=yaw-1.14
	if variant == Scene.Ambulance.VARIANT and not vehicle_identity.get("cot_released",false):
		ems_partner = Scene.person(self,false,Scene.Ambulance.ATTENDANT)
		var at := car.to_global(Vector3(0,0,5.30))
		ems_partner.position = Vector3(at.x,ground_height(at),at.z)
		var toward := Rides.Memorial.DOOR-ems_partner.position
		ems_partner.rotation.y = atan2(-toward.x,-toward.z)
	update_highlight()

func cot_at_line() -> bool:
	if vehicle_identity.get("variant",-1) != Scene.Ambulance.VARIANT:
		return false
	if ems_partner:
		return true
	for walker in exiting_riders:
		if walker.variant == Scene.Ambulance.ATTENDANT and flat_distance(walker.person.position,job_site)<9.0:
			return true
	return false

func send_cot_inside() -> bool:
	if not ems_partner or phase == "scene":
		return false
	var walker := RiderWalk.new(ems_partner,Scene.Ambulance.ATTENDANT)
	var door := Rides.Memorial.DOOR
	if not walker.plot(self,door+Vector3.FORWARD*1.1,"ems_cot"):
		show_note("Leave Kit a clear route to the hospital curb.",5)
		return false
	walker.route.append(door+Vector3.BACK*.7)
	exiting_riders.append(walker)
	ems_partner = null
	vehicle_identity.cot_released = true
	return true

func end_job() -> void:
	if winched_load: winched_load.queue_free()
	winched_load = null
	lift_blend = 1.0
	if berm: berm.dispose()
	berm = null
	if redirect: redirect.remove_webbing()
	redirect = null
	if rollback_deck: rollback_deck.reset()
	if roof: roof.clear()
	roof = null
	if tree_recovery: tree_recovery.clear_sling()
	tree_recovery = null
	if flowage and is_instance_valid(flowage.markers): flowage.markers.queue_free()
	flowage = null
	if roll_geometry and roll_geometry.ground_block: roll_geometry.ground_block.queue_free()
	roll_geometry = null
	rollover = null
	boarding_walk = null
	# The customer keeps the same car and driver when the radio assigns a new scene.
	if kind=="passenger" and phase=="passenger":
		set_survey_passenger(false)
	if phase == "departing":
		car = null
		witness = null
	for n in [car,witness,ems_partner,flame,chocks,dollies]:
		if is_instance_valid(n): n.queue_free()
	car=null
	ems_partner=null
	semi=null
	tanker=null
	road_wheels=null
	axle_fault=null
	tow_signals=null
	car_lamps=null
	flash_time=0
	witness=null
	flame=null
	chocks=null
	dollies=null
	phase="idle"
	kind=""
	vehicle_identity={}
	loaded=false
	working=false
	tension=0
	line_end=-1
	free_line=0
	special_work=0.0
	second_line=false
	if body:
		body.stow_boom()
		body.crossbar.release()
		body.stinger.position.z=-1.31
		body.work_light.hide()
	if cable_mesh: cable_mesh.clear_surfaces()
	if highlight: highlight.visible=false

func store_vehicle(job_kind:String,point:Vector3,yaw:float,ticket := {}) -> Node3D:
	var variant:=int(ticket.get("variant",3 if job_kind in ["bridge","river"] else 2))
	var model_kind:="hold" if job_kind=="hold" else "hazard"
	var waiting: bool = ticket.get("kind","")=="hazard" and not ticket.has("yard_tag")
	var stored:=Scene.car(self,model_kind,variant,ticket,waiting)
	stored.position=Vector3(point.x,ground_height(point),point.z)
	stored.rotation.y=yaw
	if ticket.has("field_berm"):
		HighCenter.new(stored,int(ticket.field_berm),ground_height)
	elif ticket.has("wheel_fault"):
		WheelFault.settle_on_shoulder(stored,ground_height)
	elif model_kind == "hazard":
		if ticket.has("yard_tag"):
			Scene.K.soft_patch(stored,Vector3(0,.048,0),Vector2(3.4,6.5))
		if waiting and not ticket.get("running",false) and stored.has_node("RoadWheels"):
			WheelFault.settle_on_shoulder(stored,ground_height)
		VehicleDrifts.place(stored, ground_height)
	return stored

func _face_operator(dt: float) -> void:
	if not witness or not witness.visible or phase in ["boarding","departing"]:
		return
	var distance := flat_distance(foot, witness.position)
	if distance < 0.4 or distance > 4.3:
		return
	var toward := foot - witness.position
	var yaw := atan2(-toward.x, -toward.z)
	witness.rotation.y = rotate_toward(witness.rotation.y, yaw, dt * 1.8)

func get_witness_position() -> Vector3:
	return witness.global_position if witness and witness.visible else Vector3.INF

func get_player_position() -> Vector3:
	return truck.global_position if in_cab else foot

func get_truck_position() -> Vector3:
	return truck.global_position

func get_camera() -> Camera3D:
	return eyes

func clear_sightline(from: Vector3, to: Vector3) -> bool:
	var start := body.to_local(from)
	var end := body.to_local(to)
	for panel: AABB in TRUCK_PANELS:
		if panel.intersects_segment(start,end) != null: return false
	return cast_ray(from,to).is_empty()

func readable_license_plate() -> String:
	if in_cab: return ""
	var best_alignment := 0.92
	var number := ""
	for plate: Label3D in get_tree().get_nodes_in_group(&"license_plates"):
		var sight := plate.global_position-eyes.global_position
		if sight.length_squared() > 8.5*8.5 or not plate.is_visible_in_tree(): continue
		var direction := sight.normalized()
		var alignment := direction.dot(-eyes.global_basis.z)
		if alignment <= best_alignment or direction.dot(plate.global_basis.z) > -0.3: continue
		if not clear_sightline(eyes.global_position,plate.global_position): continue
		best_alignment = alignment
		number = plate.text
	return number

func get_target_position() -> Vector3:
	return car.global_position if car else Vector3.INF

func near_casualty(radius:float) -> bool:
	return car and car.visible and flat_distance(get_player_position(),car.global_position)<radius

func flat_distance(a:Vector3,b:Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func panel_point() -> Vector3:
	return body.to_global(Rollback.PANEL if rollback_active else Truck.PANEL)

func drum_point() -> Vector3:
	return rollback_deck.drum(self) if rollback_active else body.to_global(Truck.DRUM)

func _hitch() -> Vector3:
	return body.stinger.to_global(Truck.HITCH)

func _route2_stage() -> String:
	return Route2.stage_of(game_owner.job) if is_instance_valid(game_owner) else ""

func _route2_broken_end() -> int:
	if is_instance_valid(game_owner) and Route2.active(game_owner.job):
		var st := Route2.state(game_owner.job)
		if bool(st.get("eye_broken", false)):
			return int(st.get("broken_end", 0))
	return 0

func eyelet_point(end:int) -> Vector3:
	var size: Vector3 = car.get_meta("body_size")
	var local := Scene.tow_eye(size,end)
	if _route2_broken_end() == end:
		local += Route2.sound_eye_offset(end)
	return car.to_global(local)

func _direct_hookup() -> bool:
	return recovery_kind().is_empty() and not redirect and not _county_plow()

func nearest_eyelet() -> int:
	if tanker: return -1
	if _county_plow(): return 1
	var broken := _route2_broken_end()
	if broken != 0 and _clear_direct_pull(broken):
		return broken
	var origin := drum_point() if _direct_hookup() else foot
	return 1 if flat_distance(origin,eyelet_point(1))<flat_distance(origin,eyelet_point(-1)) else -1

func _clear_direct_pull(end: int) -> bool:
	var drum := drum_point()
	if truck.to_local(eyelet_point(end)).z < truck.to_local(drum).z:
		return false
	# Follow the line out from the eye to the nearer flank. Allow shallow
	# angled pulls that clear the rounded bumper corners.
	var size: Vector3 = car.get_meta("body_size")
	var local_drum := car.to_local(drum)
	var flank := minf(1.0, size.x / maxf(absf(local_drum.x), .001))
	return lerpf(Scene.tow_eye(size,end).z,local_drum.z,flank) * end >= size.z-.12

func needs_winch_position() -> bool:
	return car and _direct_hookup() and not _clear_direct_pull(nearest_eyelet())

func _county_plow() -> bool:
	return vehicle_identity.get("variant",-1) == Scene.Snowplow.VARIANT

func duane_on_scene() -> bool:
	if _county_plow() and phase != "done":
		return true
	for driver in departures:
		if driver.identity.get("variant",-1) == Scene.Snowplow.VARIANT:
			return true
	return false

func _reaches() -> bool:
	var reach := CABLE_REACH
	if recovery_kind() == "ice":
		reach = ICE_LINE
	elif boom_job():
		reach = BOOM_REACH
	return car and flat_distance(drum_point(),car.position)<=reach

func recovery_kind() -> String:
	return vehicle_identity.get("recovery","")

func boom_job() -> bool:
	return recovery_kind() in ["roof","tree"]

func boom_landing() -> Vector3:
	var ground_start := Vector3(job_site.x,ground_height(job_site),job_site.z)
	var toward := drum_point()-ground_start
	toward.y = 0
	var travel := minf(8.25,toward.length()-2.5)
	var landing := ground_start+toward.normalized()*travel
	landing.y = ground_height(landing)
	return landing

func _clear_to_lower() -> bool:
	var landing := boom_landing()
	if flat_distance(landing,job_site) < 5.9: return false
	# Check the actual car footprint under the raised boom before committing
	# to the lift. A car can't be lowered through the roof it is sitting on.
	for x: float in [-.96,.96]:
		for z: float in [-2.18,2.18]:
			var at := landing+Vector3(x,0,z).rotated(Vector3.UP,job_yaw)
			var hit := cast_ray(at+Vector3.UP*11,at+Vector3.UP*.55)
			if not hit.is_empty(): return false
	return true

func _roll_job() -> bool:
	return recovery_kind() in ["roll","nose"]

func _running_car() -> bool:
	return kind == "hold" or not recovery_kind().is_empty() or vehicle_identity.get("running",false)

func side_eye(side: float) -> Vector3:
	return roll_geometry.sling_tail(self,side)

func in_range(at:Vector3,dist:float, require_facing:=true) -> bool:
	var offset:=at-eyes.global_position
	if flat_distance(foot,at)>dist or absf(offset.y)>3:
		return false
	# Forgiving hands' reach for mobile. At the edge, turn toward what you want.
	return not require_facing or offset.length()<1.5 or (-eyes.global_basis.z).dot(offset.normalized())>-.13

func at_dropoff() -> bool:
	if is_instance_valid(game_owner) and Route2.active(game_owner.job):
		return false
	if rollback_active and loaded: return rollback_deck.fits_bay(self)
	if axle_fault: return loaded and PoolRepair.fits(car,car.global_transform)
	if vehicle_identity.has("sheriff_order"): return loaded and WestBay.fits(car)
	if semi: return loaded and semi.fits(RiverLanes.BAY)
	if tanker: return loaded and tanker.fits(Dairy.BAY)
	return loaded and is_instance_valid(car) and (YardDrop.contains(dropoff.center, car.position)
		or YardDrop.contains(dropoff.center, truck.position))

func wrecker_overlaps(area: Rect2) -> bool:
	# Include the forks behind the rear bumper, even after stowing the lift.
	var rear: float = lerpf(6.43,9.22,rollback_deck.extension) if rollback_active else Truck.HITCH.z + body.stinger.position.z + .32
	var outline := PackedVector2Array()
	for corner: Vector3 in [Vector3(-1.4,0,-4.2), Vector3(1.4,0,-4.2), Vector3(1.4,0,rear), Vector3(-1.4,0,rear)]:
		var p := truck.to_global(corner)
		outline.append(Vector2(p.x, p.z))
	var floor_outline := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y),
		area.end, Vector2(area.position.x, area.end.y)])
	return not Geometry2D.intersect_polygons(outline, floor_outline).is_empty()

func is_stopped() -> bool:
	return speed == 0.0

func is_chocked() -> bool:
	return (rollback_active and not rollback_deck.motion.is_empty()) or phase in ["cable","rigged","at_lift","dollies"]

func at_dry_rig_door() -> bool:
	return not in_cab and fuel <= 0.0 and is_chocked() and at_door()

func _in_panel_reach() -> bool:
	# Take the controls while facing them. Keep hold while watching the load.
	var at_controls := working or slip_cooldown > 0.0
	return in_range(panel_point(),2.70 if at_controls else 2.65,not at_controls)

# Querying the controls from a distance lets guidance lead to the cab when the
# next action is to reposition. Keep the same checks used at the controls.
func cable_setup_action() -> String:
	if redirect:
		var setup := redirect.action(self,true)
		if not setup.is_empty(): return setup
	if rollback_active and rollback_deck.hauls(self): return rollback_deck.action(self,true)
	if roof: return roof.action(self,true)
	if flowage:
		var setup := flowage.action(self,true)
		if not setup.is_empty(): return setup
	if rollover:
		var setup := rollover.action(self,true)
		if not setup.is_empty(): return setup
	if tanker and not tanker.checked: return "milk_seal"
	if not _reaches(): return "too_far"
	if (semi or rollover) and not second_winch: return "need_second_winch"
	if semi or tanker:
		var set_up := car.to_local(drum_point())
		var nose:float = car.get_meta("body_size").z
		if set_up.z > -nose-.6 or absf(set_up.x)>12.: return "milk_position" if tanker else "freight_position"
	if boom_job() and not _clear_to_lower(): return "boom_space"
	if not flowage and recovery_kind()=="ice" and (flat_distance(drum_point(),job_site)<22.0 or ground_height(truck.position)< -1.0): return "shore"
	if needs_winch_position(): return "turn_wrecker"
	return "need_block" if vehicle_identity.heavy_recovery and not snatch_block else "cable"

func action_id() -> String:
	if in_cab:
		return "exit" if is_stopped() else ""
	if at_dry_rig_door():
		return "enter"
	if kind=="passenger":
		return "enter" if at_door() else ""
	var panel_range := _in_panel_reach()
	if berm:
		var field_action := berm.action(self)
		if not field_action.is_empty(): return field_action
	if axle_fault:
		var task := axle_fault.action(self,panel_range)
		if not task.is_empty(): return task
	if phase=="flared":
		if tanker and not tanker.checked and in_range(tanker.to_global(Tanker.CABINET),2.5): return "milk_manifest"
		if panel_range: return cable_setup_action()
	if redirect:
		var task := redirect.action(self,panel_range)
		if not task.is_empty(): return task
	if rollback_active and rollback_deck.hauls(self):
		var deck_action := rollback_deck.action(self,panel_range)
		if not deck_action.is_empty(): return deck_action
		if phase == "at_lift" or not rollback_deck.motion.is_empty(): return ""
	if roof:
		var roof_action := roof.action(self,panel_range)
		if not roof_action.is_empty(): return roof_action
		if roof.on_roof or roof.ladder >= 0. or (phase in ["cable","rigged"] and special_work<1.): return "enter" if at_door() else ""
	if flowage:
		var bank_action := flowage.action(self,panel_range)
		if not bank_action.is_empty(): return bank_action
	if rollover:
		var nearby := rollover.action(self,panel_range)
		if not nearby.is_empty(): return nearby
		if phase == "cable" and special_work<1. and second_line and not rollover.fetched: return ""
	if tree_recovery:
		var nearby := tree_recovery.action(self,panel_range)
		if not nearby.is_empty(): return nearby
	if phase=="scene" and (boom_job() or recovery_kind()=="ice") and panel_range:
		return "flare"
	if phase=="scene" and near_casualty(8.5) and (in_range(car.position+Vector3.UP,8.5) or not at_door()):
		return "flare"
	if phase=="cable":
		if _route2_stage() in ["broken_roll", "detaching_roll", "lifting"]:
			return "restow" if panel_range else ""
		if semi: return semi.cable_action(self,panel_range)
		if boom_job() and special_work<1. and panel_range: return "sling"
		if tree_recovery and special_work<1.: return ""
		if _roll_job() and special_work<1.:
			if in_range(side_eye(1.0 if second_line else -1.0),2.35): return "check_line" if second_line else "roll_hook"
			return "restow" if panel_range else ""
		var end := nearest_eyelet()
		if _direct_hookup():
			if not _clear_direct_pull(end):
				if panel_range: return "restow"
				if near_casualty(5.): return "stow_to_reposition"
				return "enter" if at_door() else ""
			if flat_distance(foot,eyelet_point(-end)) < flat_distance(foot,eyelet_point(end)) and in_range(eyelet_point(-end),2.45):
				return "other_bumper"
		if in_range(eyelet_point(end),2.45):
			if _route2_stage() == "waiting_approach":
				return ""
			if flowage and drum_point().distance_to(eyelet_point(end)) > Flowage.MAX_LINE: return "ice_short"
			return "attach"
		if _county_plow() and in_range(eyelet_point(-1),2.6): return "plow_blade"
		if panel_range: return "restow"
	if phase=="rigged":
		if panel_range and cot_at_line(): return "ems_wait"
		if panel_range: return "winch"
		if semi and semi.rigging=="both": return "enter" if at_door() else ""
		if (special_work>=1. or (not boom_job() and not _roll_job())) and in_range(eyelet_point(line_end),1.8): return "unhook"
	if phase=="at_lift":
		if kind=="hold" and in_range(car.position+Vector3.UP*.35,3.3): return "dollies"
		if kind!="hold" and panel_range: return "lift"
	if phase=="dollies" and panel_range: return "lift"
	if phase=="loaded" and panel_range:
		if tanker and at_dropoff() and not tanker.is_settled(): return "milk_settle"
		return "drop" if at_dropoff() else "haul"
	if at_door(): return "enter"
	return ""

func cab_door_point() -> Vector3:
	var handle := Truck.DOOR_HANDLE
	if truck.to_local(foot).x < 0.: handle.x = -handle.x
	return body.to_global(handle)

func at_door() -> bool:
	var side := truck.to_local(foot).x
	if absf(side)<.58:
		return false
	var handle := Truck.DOOR+Vector3.UP*1.57
	handle.x=signf(side)*absf(handle.x)
	return in_range(body.to_global(handle),2.12)

func context_text() -> String:
	var action:=action_id()
	if action == "winch" and slip_cooldown > 0.0: return DRUM_SLIP_NOTE
	if berm and action.begins_with("crib_"): return berm.prompt(action)
	if redirect and action.begins_with("field_"): return redirect.prompt(action)
	if axle_fault and action.begins_with("axle_"): return axle_fault.prompt(action)
	if action == "deck_unload": return "Lower the bed at %s" % dropoff.sign
	if action == "deck_store": return "Aim the tail at the amber lamps at %s" % dropoff.sign
	if Roof.PROMPTS.has(action): return Roof.PROMPTS[action]
	if Rollback.PROMPTS.has(action): return Rollback.PROMPTS[action]
	if rollback_active and action == "winch" and rollback_deck.hauls(self):
		var control := "WINCH" if OS.has_feature("mobile") else "Space"
		return "Hold %s to pay the car down into %s" % [control,dropoff.sign] if rollback_deck.unloading else "Hold %s to reel the car up the runners" % control
	if action == "ems_wait": return "Kit and the empty cot must clear the line before the pull."
	if Semi.PROMPTS.has(action): return Semi.PROMPTS[action]
	if tanker:
		match action:
			"milk_manifest": return "Read the milk ticket and check the pump seal"
			"milk_seal": return "Check the seal on the tanker’s rear pump cabinet"
			"milk_position": return "Park ahead of the milk truck with its grille facing the lift"
			"milk_settle": return "Hold the lift steady while the milk settles"
			"attach": return "Shackle the block to the front eye"
	if flowage:
		match action:
			"ice_bank": return flowage.setup_note()
			"ice_repack": return "Rewind and lift the chocks to reposition on solid ground"
			"ice_short": return "End of the drum. Bring the truck closer on the landing."
			"ice_creep": return "Shift the drum to creep for the ice pull"
			"winch":
				if flowage.lip and not flowage.seated: return "Release WINCH while the tires settle on the bank"
	if rollover:
		match action:
			"roll_position": return "Face the rear drum toward the hood or trunk so the high axle can tip." if recovery_kind()=="nose" else "Park beside the doors. An end-on pull drags the roof instead of rolling it."
			"roll_fetch": return "Take the hook here. Its cable runs through the ground block."
			"roll_levers": return "Take the two drum levers" if fuel > 0. else reserve_hint()
			"roll_leave": return "Let go of the drum levers"
			"roll_clear": return "Unpin the check hook from the far side"
			"roll_hold": return "Walk around the car and release the check hook"
	if tree_recovery:
		match action:
			"tree_block": return "Shackle the block to the hanging sling"
			"tree_boom": return "Take the boom levers at the side panel" if fuel > 0 else reserve_hint()
			"tree_leave": return "Let go of the boom controls"
	if action in ["winch","lift","sling"] and fuel <= 0.0:
		return reserve_hint()
	if action == "enter" and is_chocked() and fuel > 0.0:
		return "Finish or stow the rigging before entering the cab."
	if action == "haul":
		return "Take the vehicle to %s" % dropoff.sign
	if action == "turn_wrecker": return TURN_WRECKER
	if action == "other_bumper": return "Walk around to the tow eye on the bumper facing the winch."
	if action == "stow_to_reposition": return STOW_TO_REPOSITION
	if action == "winch" and special_work < 1.0:
		if semi: return "Hold WINCH to bring the trailer back in line"
		if boom_job(): return "Hold WINCH to lift clear, swing out and lower"
		if _roll_job(): return "Hold WINCH to roll upright against the check line"
	var extra := {"boom_space":"Move toward the open road · leave room to swing the car clear", "shore":"Set the wrecker back on the bank · leave at least 75 ft to the sedan",
		"sling":"Swing boom over the car and set the lifting sling", "roll_hook":"Shackle the direct line to the axle sling",
		"check_line":"Attach the second line to the opposite sling"}
	if extra.has(action): return extra[action]
	if action=="too_far" and boom_job(): return "Back the rear of the wrecker to about 40 ft from the car"
	if action=="cable" and boom_job(): return "Chock wheels and unfold recovery boom"
	if vehicle_identity.get("heavy_recovery",false):
		if action == "plow_blade": return "Go around the blade to the rear recovery eye"
		if action == "attach" and _county_plow(): return "Shackle the block to the rear recovery eye"
		if action == "need_block": return "Fit the snatch block from the yard parts counter"
		if action == "cable": return "Take the snatch block and set the wheel chocks"
		if action == "attach": return "Pin the snatch block to the tow eye"
	if action=="winch":
		return "Hold WINCH · release to ease tension" if OS.has_feature("mobile") else "Hold Space to winch · release to ease tension"
	if action == "attach" and _route2_stage() in ["broken_roll", "reconnect"]:
		return "Hook the sound tow point"
	var prompts:={"enter":"Climb into cab","flare":"Set a road flare","cable":"Chock wheels & take winch cable","too_far":"Move wrecker within cable reach","attach":"Hook cable to tow eye","restow":"Stow cable","unhook":"Remove hook","dollies":"Fit wheel dollies","lift":"Raise wheel-lift & secure straps","drop":"Lower lift & unstrap vehicle"}
	return prompts.get(action,"")

func _hint() -> String:
	if phase == "rigged" and slip_cooldown > 0.0: return DRUM_SLIP_NOTE
	if not in_cab and is_chocked() and fuel <= 0.0:
		return reserve_hint()
	if roof:
		var roof_note := roof.hint(self)
		if not roof_note.is_empty(): return roof_note
	if berm:
		var berm_note := berm.instructions(self)
		if not berm_note.is_empty(): return berm_note
	if redirect:
		var field_note := redirect.hint(self)
		if not field_note.is_empty(): return field_note
	if axle_fault:
		var note := axle_fault.instruction(self)
		if not note.is_empty(): return note
	if rollback_active:
		var deck_note := rollback_deck.instruction(self)
		if not deck_note.is_empty(): return deck_note
	if semi:
		var freight_note := semi.instructions(phase)
		if not freight_note.is_empty(): return freight_note
	if tanker:
		match phase:
			"scene": return "Park ahead of the milk truck with the wrecker’s rear toward its grille. Set a flare beside the farm lane."
			"flared": return "Check the orange seal on the rear pump cabinet and copy the gallons." if not tanker.checked else "Take the snatch block at the wrecker’s side panel."
			"cable": return "Take the block to the eye just below the tanker’s grille."
			"rigged": return "Start the pull at the left rear panel. Give the tank a moment to settle if the load needle jumps."
	if kind=="passenger":
		if phase == "boarding": return "Keep the wrecker stopped while the passenger walks to its right-hand door."
		return "Take the passenger to %s." % Rides.destination(vehicle_identity) if phase == "passenger" else "Pull up beside the driver, step down and ask if they need a lift."
	if rollover and phase == "cable" and second_line and not rollover.fetched:
		return "The main line is shackled. Go back to the panel for the check hook off the auxiliary drum."
	if rollover and phase == "rigged" and special_work < 1.:
		return rollover.instruction(self) + " at the drum levers."
	if tree_recovery and phase == "cable":
		return "Return to the side panel and take the boom levers." if tree_recovery.block_set else "Fasten the snatch block to the orange sling hanging beside the sedan."
	if tree_recovery and phase == "rigged" and special_work < 1.:
		return tree_recovery.instruction(self) + ". Use the wrecker’s side-panel levers."
	if phase == "scene" and boom_job():
		return "Back toward the car. Leave about 40 ft between the rear controls and the casualty so the boom can swing clear."
	if flowage:
		if phase in ["scene","flared"]: return flowage.setup_note()
		if phase == "cable": return "Walk the hook to the sedan. The orange wraps mark every ten feet on the long cable."
		if phase == "rigged" and not flowage.creep: return "Go back to the truck and shift the drum to creep."
	if phase == "scene" and recovery_kind()=="ice":
		return "Stay on the bank, 75–170 ft from the car. Set a flare at the rear controls and run the cable onto the ice."
	if _county_plow():
		if phase == "scene":
			return "Park on firm road behind the plow and set a flare. Duane needs a short pull back onto the crown."
		if phase == "cable":
			return "Carry the snatch block around to the rear of the salt box. Shackle it to the recovery eye below the tailgate."
	if phase == "cable":
		if boom_job() and special_work<1.: return "Set the lifting sling from the rear boom controls."
		if _roll_job() and special_work<1.: return "Attach the second line on the opposite side." if second_line else "Carry the main hook to the axle sling at the far wheels."
	if phase in ["flared","cable"] and _reaches() and needs_winch_position():
		return STOW_TO_REPOSITION if phase == "cable" else TURN_WRECKER
	var mail_stage := _route2_stage()
	if mail_stage in ["broken_roll", "reconnect"]:
		return Route2.GUIDE_RECONNECT
	if mail_stage == "waiting_approach":
		if in_cab and is_stopped():
			return Route2.LOG_WALK_BACK
		return "Take the line from the left side panel and walk back to the wagon." if phase == "flared" else "Walk back to the wagon with the line."
	match phase:
		"scene":
			if not in_cab and near_casualty(CABLE_REACH):
				return "Walk to the disabled vehicle and set a road flare."
			return "Park on the shoulder with the rear winch facing the nearest bumper, within 115 ft. Step out and set a flare beside the disabled vehicle."
		"flared": return "Take the cable at the yellow WINCH panel above the wrecker’s left rear wheels."
		"cable": return "Carry the hook to the tow eye on the bumper nearest the wrecker."
		"rigged": return "Hook set. Walk back to the wrecker’s left rear panel to winch."
		"at_lift": return "Fit wheel dollies at the county pickup before lifting." if kind=="hold" else "Use the side panel to lift and strap the axle."
		"dollies": return "At the side panel, raise the lift and secure the straps."
		"loaded": return "Unload at %s using the wrecker’s left rear panel." % dropoff.sign
		"departing","done": return "The recovery is complete."
	return ""

func interact() -> void:
	var a:=action_id()
	if berm and a.begins_with("crib_"):
		berm.handle(self,a)
		return
	if redirect and a.begins_with("field_"):
		redirect.handle(self,a)
		return
	if roof and a.begins_with("roof_"):
		if a in ["roof_setup","roof_boom"] and fuel <= 0.: show_note(reserve_hint(),5.)
		else: roof.handle(self,a)
		return
	if axle_fault and a.begins_with("axle_"):
		axle_fault.handle(self,a)
		return
	if rollback_active and a.begins_with("deck_"):
		rollback_deck.handle(self,a)
		return
	if rollback_active and a == "unhook" and rollback_deck.hauls(self):
		phase = "cable"
		tension = 0.
		sound_event.emit("ratchet")
		return
	if a == "milk_manifest":
		tanker.checked = true
		show_note("%d gallons   ·   Seal %s intact. Take the snatch block at the side panel." % [tanker.gallons,tanker.seal],6.)
		sound_event.emit("ratchet")
		return
	if a in ["milk_position","milk_seal","milk_settle","turn_wrecker","other_bumper","stow_to_reposition"]:
		show_note(context_text(),4.)
		return
	if a=="freight_position":
		show_note(context_text(),4)
		return
	if semi and a.begins_with("freight_"):
		semi.handle_work(self,a)
		update_highlight()
		return
	if a in ["lift","sling","winch","tree_boom","roll_levers","ice_creep"] and fuel <= 0.0:
		show_note(reserve_hint(),6.0)
		return
	match a:
		"exit":
			# A bay wall or a closed chain can be flush against the driver's door.
			var aisle := truck.to_global(Vector3(0,.80,Truck.DOOR.z))
			var step_out := -truck.global_basis.x * (absf(Truck.DOOR.x) + .27)
			var clearance := step_out + step_out.normalized()*.20
			if _obstructed(aisle,clearance):
				if _obstructed(aisle,-clearance):
					show_note("Both doors are blocked. Move the wrecker into the open.",3)
					return
				step_out = -step_out
			motion=Vector3.ZERO
			speed=0
			foot=aisle+step_out
			foot.y=ground_height(foot)
			walked=0.0
			if driving_view == "chase":
				camera_yaw = wrapf(chase_heading+chase_orbit,-PI,PI)
				camera_pitch = -.067
			else:
				camera_yaw=wrapf(camera_yaw+heading,-PI,PI)
			in_cab=false
			sound_event.emit("door")
		"enter":
			if is_chocked() and fuel > 0.0:
				show_note("Finish or stow the rigging first.",2.5)
				return
			# Looking down at the exterior door handle should not leave the
			# seated operator facing their lap or the back wall of the cab.
			camera_yaw=0.0
			camera_pitch=-.067
			in_cab=true
			_reset_chase()
			_frame_nearby_car()
			sound_event.emit("door")
		"flare":
			var loc:=foot+(car.position-foot).normalized()*.55
			loc.y=ground_height(loc)
			flame=Scene.flare(self,loc)
			phase="flared"
			sound_event.emit("flare")
		"cable":
			phase="cable"
			set_chocks()
			sound_event.emit("chock")
			if tree_recovery: tree_recovery.deploy(self)
			if roll_geometry and special_work<1.: roll_geometry.setup(self)
		"tree_block":
			tree_recovery.block_set = true
			sound_event.emit("ratchet")
			show_note("Block set. Take the boom levers at the truck.",4)
		"tree_boom": tree_recovery.engage(self)
		"tree_leave": tree_recovery.release()
		"ice_creep":
			flowage.creep = true
			sound_event.emit("ratchet")
			show_note("Drum in creep. Pull slowly until the first tires reach the bank.",5.)
		"ice_short","ice_bank": show_note(context_text(),5.)
		"roll_levers": rollover.take_controls(self)
		"roll_leave": rollover.release()
		"roll_hold","roll_position": show_note(context_text(),5.)
		"roll_clear":
			rollover.check_cleared = true
			if rollover.ground_block: rollover.ground_block.hide()
			sound_event.emit("ratchet")
			show_note("Check line clear. Winch to the wheel-lift.",4.)
		"roll_fetch":
			rollover.fetched = true
			rollover.set_block(self)
			sound_event.emit("ratchet")
		"roll_hook":
			second_line=true
			if roll_geometry and not rollover: roll_geometry.set_block(self)
			sound_event.emit("ratchet")
		"sling","check_line":
			line_end=nearest_eyelet()
			phase="rigged"
			free_line=drum_point().distance_to(eyelet_point(line_end))+.45
			sound_event.emit("lift" if a=="sling" else "ratchet")
		"attach":
			if kind=="hold":
				Scene.close_driver_door(car)
			line_end=nearest_eyelet()
			phase="rigged"
			free_line=drum_point().distance_to(eyelet_point(line_end))+.45
			if redirect and redirect.selected>=0:
				redirect.route_used = true
				free_line = redirect.anchor(self,redirect.selected).distance_to(eyelet_point(line_end))+.45
			if is_instance_valid(game_owner):
				game_owner.route2.on_reconnected(game_owner)
			sound_event.emit("hook")
		"restow","unhook","ice_repack":
			if berm: berm.blocked=false
			if redirect:
				redirect.remove_webbing()
				redirect.easing=false
			if flowage:
				flowage.creep = false
				flowage.cable_out = 0.
				if a=="ice_repack": show_note(flowage.setup_note(),7.)
			if roll_geometry and roll_geometry.ground_block:
				roll_geometry.ground_block.queue_free()
				roll_geometry.ground_block = null
			if rollover: rollover.fetched = false
			if tree_recovery:
				tree_recovery.clear_sling()
				tree_recovery.block_set = false
			if semi: semi.rigging = "tractor"
			second_line=false
			phase="flared"
			tension=0
			body.stow_boom()
			if chocks: chocks.queue_free()
			chocks=null
			sound_event.emit("ratchet")
		"dollies":
			phase="dollies"
			fit_dollies()
			sound_event.emit("ratchet")
		"lift":
			phase="loaded"
			loaded=true
			lift_blend=0.0
			body.stinger.position.z=0.0
			_track_underlift(Vector3.ZERO,true)
			set_car_lamps("tow")
			if chocks: chocks.queue_free()
			chocks=null
			sound_event.emit("lift")
			finish_recovery()
		"drop":
			phase="done"
			loaded=false
			body.crossbar.release()
			car.rotation.x=0
			car.rotation.z=0
			car.position.y=ground_height(car.position)
			if road_wheels: road_wheels.release(dollies)
			sound_event.emit("lift")
			dropped.emit()
		"need_block": show_note("This recovery needs a double line. Order the snatch block at the yard.",4)
		"need_second_winch": show_note(context_text(),4)
		"plow_blade": show_note(context_text(),3)
		"boom_space": show_note("The car needs open ground under all four wheels. Move back toward the road.",4)
		"shore": show_note("Ice won't hold the wrecker. Set up on the bank.",4)
		"too_far": show_note(context_text(),3)
	update_eyes()

func set_chocks() -> void:
	chocks=Kit.joint(truck,Vector3.ZERO,"Chocks")
	var k=Kit.new(chocks)
	for s in [-1,1]:
		k.box(Vector3(s*1.02,.115,3.40),Vector3(.36,.20,.30),Color("#915c39"),Vector3(-.27,0,0))
	k.finish()

func fit_dollies() -> void:
	dollies = road_wheels.fit_dollies(line_end)
	road_wheels.ground_axle(line_end,ground_height,dollies)

func _winch(operate:bool,dt:float) -> void:
	var prev_work:=working
	slip_cooldown=maxf(0,slip_cooldown-dt)
	var paying := rollback_active and rollback_deck.motion == "pay"
	working=(phase=="rigged" or paying) and not in_cab and operate and fuel>0.0 and _in_panel_reach() and slip_cooldown<=0
	if working and ((vehicle_identity.heavy_recovery and not snatch_block) or (semi and not second_winch)):
		working = false
	if working and cot_at_line(): working = false
	if flowage and not flowage.prepare(self,operate,dt): working = false
	if (active_levers and special_work < 1.) or (rollover and not rollover.check_cleared): working = false
	if redirect and redirect.easing: working = false
	if working and axle_fault and rollback_active and not axle_fault.skates: working=false
	if not working:
		if winched_load: winched_load.brake()
		tension=move_toward(tension,0.0,dt*.72)
		if tanker:
			if not loaded:
				tanker.update_during_pull(dt,0,tanker.global_basis.inverse()*(drum_point()-tanker.global_position).normalized())
			elif not in_cab:
				tanker.step_liquid(dt,Vector2.ZERO)
		return
	if not prev_work: sound_event.emit("winch_start")
	# A partial last stroke uses only the diesel still in the tank.
	if fuel <= dt * WINCH_FUEL_PER_SECOND:
		dt = fuel / WINCH_FUEL_PER_SECOND
		fuel = 0.0
		working = false
		show_note(reserve_hint(),6.0)
	else:
		fuel -= dt * WINCH_FUEL_PER_SECOND
	if berm and not berm.cleared:
		berm.pull(self,dt)
		return
	if rollback_active and rollback_deck.hauls(self):
		if paying: rollback_deck.pay(self,dt)
		else: rollback_deck.reel(self,dt)
		if axle_fault: axle_fault.roll_free_wheels(self)
		return
	if semi and semi.rigging == "both":
		semi.straighten(self,dt)
		return
	if special_work < 1.0 and (_roll_job() or boom_job()):
		_work_casualty(dt)
		return
	var attach:=eyelet_point(line_end)
	var fairlead:=drum_point()
	var pulling_round_tree := redirect != null and redirect.selected>=0
	if pulling_round_tree: fairlead = redirect.anchor(self,redirect.selected)
	var toward:=fairlead-attach
	toward.y=0
	var gap:=toward.length()
	var cable_span := fairlead.distance_to(attach)
	var axial:float=absf(toward.normalized().dot(car.global_basis.z))
	var drum_lead := drum_point()-fairlead if pulling_round_tree else toward
	drum_lead.y=0
	var sideways:float=1.0-absf(drum_lead.normalized().dot(truck.global_basis.z))
	var ridge := maxf(0.0,sin(gap*1.15+job_site.x*.13))*.22
	var resistance:=.54+ridge+(.13 if kind=="hold" else 0.0)+(1-axial)*.32+sideways*.17
	if road_distance(car.position)>6.8: resistance+=.12
	if warmth<.24: resistance+=.04
	var shortening:=dt*(1.52 if kind=="hold" else 1.84)*(1.0-wear*.22)
	if recovery_kind()=="ice":
		shortening*=.72
		resistance*=.78
	if vehicle_identity.heavy_recovery:
		# The utility load needs more than one part of line. The block shares
		# that load across two strands and halves travel per turn of the drum.
		resistance=(resistance+.68)*.5
		shortening*=.5
	if pulling_round_tree: resistance += .035
	if axle_fault: resistance += .075
	if tanker:
		resistance += clampf(tanker.surge.length()*.28,0,.31)
	free_line=maxf(.30,free_line-shortening)
	var taut:=maxf(0,cable_span-free_line)
	if winched_load and winched_load.blocked: resistance = maxf(resistance,1.05)
	tension=move_toward(tension,resistance*clampf(taut/.34,0,1),dt*(.23+taut*.38))
	if tension>=.99:
		slip_cooldown=1.14
		show_note(DRUM_SLIP_NOTE,slip_cooldown)
		free_line=cable_span+.38
		tension=.60
		wear=minf(1,wear+.012)
		sound_event.emit("cable_slip")
		return
	if taut<=.014: return
	if winched_load and winched_load.blocked and info_timer<=0.:
		show_note("The car caught on an obstacle. Unhook and move the wrecker for a clear pull.",6.)
	var traction:float=clampf((tension-.16)*1.65,0,1)
	var amount:float=minf(taut,minf(gap,shortening*(.37+traction*.72)))
	var before_pull: Vector3 = car.position
	if not winched_load:
		winched_load = WinchedLoad.new()
		winched_load.fit(self)
	winched_load.pull(self,fairlead,amount/maxf(.001,dt),dt)
	if is_instance_valid(game_owner) and game_owner.route2.check_first_pull_break(game_owner, gap, before_pull.distance_to(car.position)):
		return
	if tanker:
		tanker.update_during_pull(dt,winched_load.velocity.dot(toward.normalized()),tanker.global_basis.inverse()*toward.normalized())
	if semi: semi.follow(ground_height)
	if axle_fault: axle_fault.roll_free_wheels(self)
	if pulling_round_tree and gap <= Redirect.BLOCK_CLEARANCE:
		redirect.easing = true
		free_line = gap+.55
		working = false
		tension = 0.
		show_note("Past the corner. Slack is off. Walk to the tree and take the block out.",6.)
		return
	if not pulling_round_tree and ((gap<=1.15 and not redirect) or (kind=="ditch" and road_distance(car.position)<4.55 and car.position.distance_to(job_site)>3.0)):
		tension=0
		working=false
		if kind=="ditch":
			phase="departing"
			_begin_departure()
			if _county_plow():
				show_note("Plow free · Duane's taking the route back.",6.0)
			else:
				show_note("Pull complete. File the slip at Brandt’s OFFICE / FAX, or take another call on the cab radio.",8.0)
			if chocks: chocks.queue_free()
			chocks=null
			sound_event.emit("ratchet")
			finish_recovery()
		else:
			phase="at_lift"
			if road_wheels: WheelFault.settle_on_shoulder(car,ground_height)
			sound_event.emit("ratchet")

func _work_casualty(dt: float) -> void:
	var duration := 9.0 if boom_job() else 7.0
	var previous := special_work
	special_work = move_toward(special_work,1.0,dt/duration)
	tension = move_toward(tension,.57+.15*sin(PI*special_work),dt*.32)
	if _roll_job(): roll_geometry.pose(self,previous,special_work)
	else:
		var height := job_site.y if job_site.y>0 else (4.75 if recovery_kind()=="roof" else 5.0)
		var start := Vector3(job_site.x,ground_height(job_site)+height,job_site.z)
		var landing := boom_landing()
		car.position = start.lerp(Vector3(landing.x,start.y,landing.z),smoothstep(.19,.68,special_work))
		car.position.y = lerpf(start.y+.65*smoothstep(0,.17,special_work),landing.y,smoothstep(.68,1,special_work))
		body.aim_boom(car.global_position+Vector3.UP*2.15)
	if special_work >= 1.0:
		if roll_geometry and roll_geometry.ground_block: roll_geometry.ground_block.hide()
		free_line = flat_distance(drum_point(),eyelet_point(line_end))+.30
		body.stow_boom()
		show_note("On its wheels. Keep winching to the underlift.",4)

func finish_recovery() -> void:
	if flame:
		flame.queue_free()
		flame=null
	recovered.emit(kind)

func set_car_lamps(mode:String) -> void:
	if car_lamps:
		car_lamps.hide()
		car_lamps.queue_free()
	if mode == "running" and vehicle_identity.get("variant") == Scene.Ambulance.VARIANT:
		mode = "ems_scene"
	car_lamps=semi.freight_lamps() if semi and mode=="tow" else Scene.car_lamps(car,mode,line_end)
	tow_signals = car_lamps.get_node_or_null("RoadSignals")

func _track_underlift(pin_travel := Vector3.ZERO, first_hook := false) -> void:
	if rollback_active:
		rollback_deck.track(self)
		return
	var size: Vector3 = car.get_meta("body_size")
	var half_wheelbase:=size.z*.61
	var wheel_height:=.43 if size == Scene.PICKUP_SIZE else .355
	var lifted_axle:=Vector3(0,wheel_height,line_end*half_wheelbase)
	var rolling_axle:=Vector3(0,wheel_height,-lifted_axle.z)
	if semi or tanker:
		wheel_height = Tanker.WHEEL_RADIUS if tanker else Semi.WHEEL_RADIUS
		lifted_axle = Vector3(0,wheel_height,Tanker.FRONT_AXLE if tanker else Semi.FRONT_AXLE)
		rolling_axle = Vector3(0,wheel_height,Tanker.REAR_AXLE if tanker else Semi.REAR_AXLE)
		half_wheelbase = (rolling_axle.z-lifted_axle.z)*.5
	var lift_rise := Truck.WheelLift.AXLE_HEIGHT * lerpf(0.25, 1.0, smoothstep(0.0, 1.0, lift_blend))
	var hitch:=_hitch()+Vector3.UP*lift_rise
	var trailing_yaw := _tow_yaw(pin_travel,heading,2.0*half_wheelbase,line_end>0)
	if first_hook:
		var tail := car.to_global(rolling_axle)-hitch
		trailing_yaw = heading+clampf(angle_difference(heading,atan2(tail.x,tail.z)),-PI/3,PI/3)
	var rear_contact:=hitch+Vector3.BACK.rotated(Vector3.UP,trailing_yaw)*2.0*half_wheelbase
	var contact_height := ground_height(rear_contact)
	var tow_roll := 0.0
	var vehicle_yaw := trailing_yaw+(PI if line_end>0 else 0.0)
	if road_wheels:
		var side := Vector3.RIGHT.rotated(Vector3.UP,vehicle_yaw)*size.x
		var left := ground_height(rear_contact-side)
		var right := ground_height(rear_contact+side)
		contact_height = (right+left)*.5
		if dollies: contact_height += Scene.RoadWheels.DOLLY_RISE
		var lateral := speed*speed*tan(steering)/Truck.WHEELBASE
		tow_roll = atan2(right-left,2*size.x)+clampf(lateral*.007,-.04,.04)*(-line_end)
	var rise:=hitch.y-contact_height-wheel_height
	car.rotation=Vector3(-line_end*asin(clampf(rise/(2.0*half_wheelbase),-.60,.60)),vehicle_yaw,tow_roll)
	var half_track := size.x
	if tanker: half_track = Tanker.HALF_TRACK
	if semi: half_track = Semi.HALF_TRACK
	body.crossbar.follow_axle(car,line_end,half_track,wheel_height)
	car.global_position=body.crossbar.to_global(Vector3.UP*Truck.WheelLift.AXLE_HEIGHT)-car.global_basis*lifted_axle
	if road_wheels: road_wheels.ground_axle(line_end,ground_height,dollies)
	if semi: semi.follow(ground_height,first_hook or not pin_travel.is_zero_approx())

func _begin_departure() -> DepartingDriver:
	var driver := DepartingDriver.new(self,car,witness,car_lamps,job_site,job_yaw,vehicle_identity)
	driver.flash_time = flash_time
	departures.append(driver)
	return driver

func in_wrecker(point:Vector3) -> bool:
	var local:=truck.to_local(point)
	return absf(local.x)<1.75 and local.z> -4.5 and local.z<(6.6 if rollback_active else 5.1)

func _trail(dt:float, pin_travel := Vector3.ZERO) -> void:
	body.lift.position.y=move_toward(body.lift.position.y,.39 if loaded else .03,dt*.65)
	if loaded:
		lift_blend = move_toward(lift_blend, 1.0, dt * 1.9)
	_advance_riders(dt)
	for i in range(departures.size()-1,-1,-1):
		var driver := departures[i]
		if driver.advance(dt):
			if driver.car == car:
				car.hide()
				phase = "done"
			else:
				driver.car.queue_free()
				driver.witness.queue_free()
			departures.remove_at(i)
	if rollback_active and car: rollback_deck.animate_bed(self,dt)
	var mail_stage := _route2_stage()
	var empty_straps_out := mail_stage in ["detaching_roll", "waiting_approach", "lifting", "intake_waiting"]
	if not car:
		body.stinger.position.z=move_toward(body.stinger.position.z,0.0 if empty_straps_out else -1.31,dt*1.5)
		return
	body.work_light.visible=loaded or near_casualty(CABLE_REACH)
	var extending:=(kind!="ditch" and phase in ["rigged","at_lift","dollies","loaded"]) or empty_straps_out
	body.stinger.position.z=move_toward(body.stinger.position.z,0.0 if extending else -1.31,dt*1.5)
	if loaded and not (rollback_active and rollback_deck.motion == "tip"):
		_track_underlift(pin_travel)
	if car_lamps and phase not in ["loaded","done","departing","route2_loose"]:
		flash_time=fmod(flash_time+dt,1.0)
		car_lamps.visible=_running_car() or flash_time<.5
		if vehicle_identity.get("variant") == Scene.Ambulance.VARIANT: Scene.Ambulance.flash(car_lamps,flash_time)

func _cable_curve() -> void:
	cable_mesh.clear_surfaces()
	if flowage: flowage.markers.visible = phase in ["cable","rigged"]
	pulley.visible=snatch_block and not rollback_active
	if snatch_block:
		pulley.global_transform=body.global_transform*Transform3D(Basis.IDENTITY,Vector3(-.89,1.85,3.40))
	if not phase in ["cable","rigged","at_lift","dollies"]: return
	if rollback_active and rollback_deck.motion == "return": return
	if roof and special_work<1.:
		if roof.installed: roof.lines(self)
		return
	if redirect and redirect.selected>=0:
		redirect.lines(self)
		return
	if semi:
		semi.draw_lines(self)
		return
	var a:=drum_point()
	if boom_job() and special_work<1 and phase in ["cable","rigged"]:
		body.aim_boom(car.global_position+Vector3.UP*2.15)
		if tree_recovery and phase=="cable":
			pulley.global_position = tree_recovery.eye if tree_recovery.block_set else eyes.global_transform*Vector3(.25,-.32,-.46)
			cable_strand(a,pulley.global_position)
		if phase=="rigged":
			var sling_top: Vector3=body.boom_tip.global_position
			if recovery_kind()=="tree":
				sling_top=car.to_global(Vector3(0,1.87,0))
				pulley.global_position=sling_top
				pulley.rotation.y=body.boom.global_rotation.y
				for side: float in [-1.0,1.0]:
					var offset: Vector3 = pulley.global_basis.x*(side*.07)
					cable_strand(body.boom_tip.global_position+offset,sling_top+offset)
			for side: float in [-1.0,1.0]:
				cable_strand(sling_top,car.to_global(Vector3(side*.81,.82,0)))
		return
	if roll_geometry and phase in ["cable","rigged"] and (special_work<1. or (rollover and not rollover.check_cleared)):
		roll_geometry.draw_lines(self)
		return
	var b:=eyelet_point(line_end)
	if phase=="cable":
		b = foot + Vector3.UP*.15 if in_cab else eyes.global_transform*Vector3(.25,-.32,-.46)
	if flowage and phase in ["cable","rigged"]: flowage.mark_line(self,a,b)
	if snatch_block and not rollback_active and vehicle_identity.heavy_recovery:
		pulley.global_position=b+Vector3.UP*.12
		pulley.rotation.y=atan2(b.x-a.x,b.z-a.z)
		b=pulley.global_position
		cable_strand(body.to_global(Vector3(.67,1.34,4.09)),b+pulley.global_basis.x*.07)
		b-=pulley.global_basis.x*.07
	cable_strand(a,b)

func cable_strand(a: Vector3, b: Vector3) -> void:
	var sag:float=clampf(a.distance_to(b)*.05,.07,1.25)*(1.0-tension*.83)
	var side:Vector3=(b-a).cross(eyes.global_position-a).normalized()*.014
	if side.length_squared()<.000001: side=Vector3.RIGHT*.014
	cable_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,cable_mat)
	for i in 13:
		var t:=i/12.0
		var p:=a.lerp(b,t)
		p.y=maxf(ground_height(p)+.045,p.y-sin(t*PI)*sag)
		cable_mesh.surface_add_vertex(p-side)
		cable_mesh.surface_add_vertex(p+side)
	cable_mesh.surface_end()

func update_highlight() -> void:
	if redirect and (phase=="cable" or redirect.easing):
		var eye := redirect.marker(self) if assist and not in_cab else Vector3.INF
		highlight.visible = eye.is_finite() and foot.distance_to(eye)<9.
		if highlight.visible: highlight.global_position = eye
		return
	if roof and special_work<1. and phase in ["cable","rigged"]:
		highlight.visible = false
		if assist and roof.on_roof and roof.slings != 3:
			var side := -1. if not (roof.slings & 1) else 1.
			if roof.slings==0 and foot.distance_to(roof.pin(self,1.))<foot.distance_to(roof.pin(self,-1.)): side=1.
			highlight.global_position = roof.pin(self,side)
			highlight.visible = true
		return
	if rollover and ((phase == "cable" and special_work<1.) or (phase == "rigged" and special_work >= 1. and not rollover.check_cleared)):
		var side := 1. if second_line else -1.
		var eye := side_eye(side)
		highlight.visible = assist and (not second_line or rollover.fetched) and foot.distance_to(eye)<9.
		if highlight.visible: highlight.global_position = eye
		return
	if tree_recovery and phase == "cable":
		highlight.visible = assist and not tree_recovery.block_set and foot.distance_to(tree_recovery.eye) < 9.
		if highlight.visible: highlight.global_position = tree_recovery.eye
		return
	if semi and phase == "cable":
		var at := semi.marking(self)
		highlight.visible = not in_cab and assist and at.is_finite() and foot.distance_to(at)<9.
		if highlight.visible: highlight.global_position = at
		return
	highlight.visible=not in_cab and assist and phase=="cable" and near_casualty(9)
	if highlight.visible:
		var e:=nearest_eyelet()
		if _direct_hookup() and not _clear_direct_pull(e):
			highlight.hide()
			return
		highlight.global_position=side_eye(1.0 if second_line else -1.0) if _roll_job() and special_work<1. else eyelet_point(e)
		highlight.rotation=Vector3(PI/2,car.rotation.y,0)

func _lay_tracks() -> void:
	truck_tracks.mark(truck.to_global(Vector3.BACK*Truck.LAST_DRIVE_Z),heading,Truck.HALF_TRACK,.27)
	if not loaded or rollback_active: return
	if road_wheels:
		var free_axle := car.to_global(Vector3(0,road_wheels.radius,-line_end*road_wheels.axle_z))
		if dollies:
			# The outer casters on the two Go-Jacks run beyond the carried tires.
			tow_tracks.mark(free_axle,car.rotation.y,road_wheels.track+.27,.10)
		else:
			tow_tracks.mark(free_axle,car.rotation.y,road_wheels.track,.22)
	elif tanker:
		tow_tracks.mark(tanker.to_global(Vector3.BACK*Tanker.REAR_AXLE),tanker.rotation.y,Tanker.HALF_TRACK,.28)
	elif semi:
		tow_tracks.mark(semi.trailer.to_global(Vector3.BACK*Semi.BOGIE),semi.trailer.global_rotation.y,1.13,.28)

func show_note(message:String,seconds:float) -> void:
	info=message
	info_timer=seconds

func get_status() -> Dictionary:
	return {"in_cab":in_cab,"speed_mph":absf(speed)*MPH_PER_MPS,"speed_mps":speed,"engine_rpm":engine_rpm,"engine_load":engine_load,"heading":compass_degrees(),"odo":odo,"loaded":loaded,"phase":phase,"tension":tension,"fuel":fuel,"warmth":warmth,"blower":climate.blower,"window_open":climate.cracked,"wear":wear,"working":working,"hint":_hint(),"context":context_text()}

func pack_point(p:Vector3)->Array:
	return [p.x,p.y,p.z]

func unpack_point(a:Variant,fallback:Vector3)->Vector3:
	if a is Array and a.size()==3: return Vector3(float(a[0]),float(a[1]),float(a[2]))
	return fallback

func save_state() -> Dictionary:
	var d:={"truck":pack_point(truck.position),"heading":heading,"yaw":camera_yaw,"pitch":camera_pitch,"cab":in_cab,"foot":pack_point(foot),"odo":odo,"fuel":fuel,"warmth":warmth,"cab_heat":climate.save_state(),"spot_on":spot_on,"mirror_ice":body.mirror_ice.duplicate(),"wear":wear,"phase":phase,"kind":kind,"loaded":loaded,"site":pack_point(job_site),"site_yaw":job_yaw,"line_end":line_end,"free_line":free_line,"chains":tire_chains}
	d["driving_view"] = driving_view
	d["snow_tracks"] = [truck_tracks.snapshot(),tow_tracks.snapshot()]
	if berm: d.berm = berm.save_state()
	if redirect: d.field_block = {"selected":redirect.selected,"easing":redirect.easing,"used":redirect.route_used}
	if axle_fault: d.axle_work = {"checked":axle_fault.checked,"skates":axle_fault.skates!=null,"dollies":dollies!=null}
	d.special_work = special_work
	if rollback_active:
		d.rollback_active = true
		d.rollback_deck = rollback_deck.save_state()
	if flowage: d.flowage = flowage.save_state()
	if phase=="rigged" and winched_load:
		d.load_motion = [pack_point(winched_load.velocity),[winched_load.pitch_speed,winched_load.yaw_speed,winched_load.roll_speed]]
	if roll_geometry: d.roll_side = roll_geometry.lead_side
	if rollover: d.rollover = {"holding":rollover.holding_drum,"fetched":rollover.fetched,"clear":rollover.check_cleared,"preload":rollover.preload_fraction,"controls":rollover.controls,"watch_load":rollover.watch_load}
	if roof: d.roof_spreader = roof.save_state()
	if tree_recovery: d.tree_boom = {"block":tree_recovery.block_set,"controls":tree_recovery.controls,"watch_load":tree_recovery.watch_load}
	if aux_tank and aux_tank.visible: d.reserve_fuel = reserve_fuel
	if semi: d.freight = semi.snapshot()
	if tanker: d.milk = tanker.snapshot()
	d.second_line = second_line
	if not vehicle_identity.is_empty():
		d["identity"] = vehicle_identity.duplicate()
	if loaded:
		d["lift_height"]=body.lift.position.y
		d["ride"] = [truck.position.y,pitch,roll]
	if boarding_walk:
		d.boarding = boarding_walk.save_state(self)
	if kind == "passenger" and phase == "scene" and witness:
		d.waiting_rider = pack_point(witness.position)
	d.exiting_riders = []
	for walker in exiting_riders:
		d.exiting_riders.append(walker.save_state(self))
	d.departures = []
	for driver in departures:
		if driver.car == car:
			d.merge(driver.save_state(),true)
		else:
			d.departures.append(driver.save_state())
	if car:
		d["car"]=pack_point(car.position)
		d["car_rot"]=pack_point(car.rotation)
	if flame: d["flare"]=pack_point(flame.position)
	return d

func restore_state(d:Dictionary) -> void:
	if d.is_empty(): return
	var saved_tracks = d.get("snow_tracks",[])
	truck_tracks.restore(saved_tracks[0] if saved_tracks is Array and saved_tracks.size()>0 and saved_tracks[0] is Array else [])
	tow_tracks.restore(saved_tracks[1] if saved_tracks is Array and saved_tracks.size()>1 and saved_tracks[1] is Array else [])
	use_rollback(d.get("rollback_active",false))
	set_spawn(unpack_point(d.get("truck"),truck.position),float(d.get("heading",heading)))
	for driver in departures:
		driver.car.queue_free()
		driver.witness.queue_free()
	departures.clear()
	for walker in exiting_riders:
		walker.person.queue_free()
	exiting_riders.clear()
	for data: Dictionary in d.get("exiting_riders",[]):
		var model := int(data.get("variant",2))
		var walker := RiderWalk.new(Scene.person(self,false,model),model)
		walker.restore(self,data)
		exiting_riders.append(walker)
	for data: Dictionary in d.get("departures",[]):
		var ticket: Dictionary = data.identity
		var vehicle := Scene.car(self,"ditch",ticket.variant,ticket)
		var driver := Scene.person(self,ticket.get("west_release",false),ticket.driver_variant)
		var lamps := Scene.car_lamps(vehicle,"hazard",-1)
		var departure := DepartingDriver.new(self,vehicle,driver,lamps,unpack_point(data.site,Vector3.ZERO),data.site_yaw,ticket)
		departure.restore_state(data)
		departures.append(departure)
	var active:String=d.get("kind","")
	if active in ["ditch","hazard","hold","passenger"]:
		start_job(active,unpack_point(d.get("site"),Vector3.ZERO),float(d.get("site_yaw",0)),d.get("identity",{}),d.get("phase","idle"))
	else: end_job()
	in_cab=d.get("cab",true)
	driving_view = "cab" if d.get("driving_view") == "cab" else "chase"
	_reset_chase()
	foot=unpack_point(d.get("foot"),truck.position)
	camera_yaw=d.get("yaw",0.0)
	camera_pitch=d.get("pitch",-.067)
	odo=d.get("odo",START_ODO)
	fuel=d.get("fuel",.84)
	reserve_fuel = clampf(d.get("reserve_fuel",0.0),0.0,Reserve.CAPACITY)
	warmth=d.get("warmth",1.0)
	climate.restore(d.get("cab_heat",{}))
	body.move_driver_window(climate.cracked,3.)
	spot_on = d.get("spot_on",false)
	var ice: Array = d.get("mirror_ice",[])
	for i in body.mirror_glass.size():
		body.set_mirror_ice(i,float(ice[i]) if i < ice.size() else 0.0)
	wear=d.get("wear",0.0)
	tire_chains=d.get("chains",false)
	phase=d.get("phase","idle")
	loaded=d.get("loaded",false)
	line_end=d.get("line_end",-1)
	free_line=d.get("free_line",0)
	second_line=d.get("second_line",false)
	special_work=d.get("special_work",0.0)
	stop_motion()
	if car:
		if kind == "passenger":
			match phase:
				"passenger": _seat_rider()
				"boarding":
					boarding_walk = RiderWalk.new(witness,vehicle_identity.driver_variant)
					boarding_walk.restore(self,d.boarding)
				"scene":
					witness.position = unpack_point(d.get("waiting_rider"),witness.position)
					witness.position.y = ground_height(witness.position)
		car.position=unpack_point(d.get("car"),car.position)
		car.rotation=unpack_point(d.get("car_rot"),car.rotation)
		var motion_state = d.get("load_motion",[])
		if phase=="rigged" and motion_state is Array and motion_state.size()==2:
			winched_load = WinchedLoad.new()
			winched_load.fit(self)
			winched_load.velocity = unpack_point(motion_state[0],Vector3.ZERO)
			var turn := unpack_point(motion_state[1],Vector3.ZERO)
			winched_load.pitch_speed = turn.x
			winched_load.yaw_speed = turn.y
			winched_load.roll_speed = turn.z
		if rollback_active: rollback_deck.restore(self,d.get("rollback_deck",{}))
		if flowage: flowage.restore(self,d.get("flowage",{}))
		if roll_geometry:
			# Before direction was saved every old inverted load rolled from +PI.
			var old_side := 1. if recovery_kind()=="roll" and special_work>0. else 0.
			roll_geometry.setup(self,float(d.get("roll_side",old_side)))
			if not rollover and second_line and special_work<1.: roll_geometry.set_block(self)
		if rollover:
			var drums: Dictionary = d.get("rollover",{})
			rollover.fetched = drums.get("fetched",phase == "rigged")
			rollover.check_cleared = drums.get("clear",false)
			rollover.preload_fraction = clampf(drums.get("preload",0.),0.,1.)
			rollover.holding_drum = drums.get("holding","check" if (rollover.preload_fraction>0. or special_work>0.) else "")
			rollover.controls = drums.get("controls",false) and phase == "rigged" and not in_cab and special_work < 1. and fuel > 0.
			rollover.watch_load = drums.get("watch_load",true)
			if rollover.fetched and not rollover.check_cleared: rollover.set_block(self)
		if roof: roof.restore(self,d.get("roof_spreader",{}))
		if berm: berm.restore(self,d.get("berm",{}))
		if redirect:
			var route: Dictionary = d.get("field_block",{})
			var selected := int(route.get("selected",-1))
			if selected>=0 and selected<Redirect.ANCHORS.size(): redirect.fit_strap(self,selected)
			redirect.easing = selected>=0 and route.get("easing",false)
			redirect.route_used = route.get("used",false)
		if axle_fault:
			var work: Dictionary = d.get("axle_work",{})
			axle_fault.checked = work.get("checked",false)
			if work.get("skates",false): axle_fault.fit_skates(self)
			if work.get("dollies",false): fit_dollies()
		if tree_recovery:
			var boom: Dictionary = d.get("tree_boom",{})
			tree_recovery.block_set = boom.get("block",phase == "rigged" or special_work > 0.)
			tree_recovery.controls = boom.get("controls",false) and phase == "rigged" and not in_cab and special_work < 1. and fuel > 0.
			tree_recovery.watch_load = boom.get("watch_load",true)
			if phase == "cable": tree_recovery.deploy(self)
		if semi: semi.restore(d.get("freight",{}),ground_height)
		if tanker: tanker.restore(d.get("milk",{}))
		if kind=="hold" and phase not in ["scene","flared","cable"]:
			Scene.close_driver_door(car)
		if phase=="departing" and witness:
			_begin_departure().restore_state(d)
		elif phase=="done" and kind=="ditch":
			car.hide()
			witness.hide()
		if d.has("flare") and phase in ["flared","cable","rigged","at_lift","dollies"]:
			var flare_at := unpack_point(d.flare,car.position)
			flare_at.y = ground_height(flare_at)
			flame=Scene.flare(self,flare_at)
		if is_chocked(): set_chocks()
		if kind=="hold" and phase in ["dollies","loaded","done"]: fit_dollies()
		if loaded:
			body.stinger.position.z=0.0
			body.lift.position.y=d.get("lift_height",.39)
			# Load the springs before seating the axle on the lift. Older saves
			# have the supported vehicle but no stored suspension attitude.
			_suspension(0)
			var ride := unpack_point(d.get("ride"),ground_targets)
			truck.position.y = ride.x
			pitch = ride.y
			roll = ride.z
			body.rotation = Vector3(pitch,0,roll)
			body.place_tires(tire_contacts)
			set_car_lamps("tow")
			_track_underlift()
		elif phase=="done" and road_wheels:
			road_wheels.release(dollies)
	if in_cab:
		_frame_nearby_car()
	update_eyes()

## Readouts for the special recovery on the hook: the ice line's cable
## marks, the drum and boom instructions, the canopy ladder and the milk
## surge. Empty when an ordinary tow is rigged.
func recovery_view() -> Dictionary:
	var data := {}
	if flowage and not in_cab and (phase=="cable" or (phase=="rigged" and in_range(panel_point(),2.8,false))):
		data["ice_line"] = flowage.meter(self)
	if rollover and rollover.controls:
		data["drum_instruction"] = rollover.instruction(self)
	if roof and not in_cab:
		data["roof_action"] = action_id()
		data["roof_ladder"] = roof.ladder >= 0.
		if roof.controls:
			data["boom_instruction"] = roof.instruction(self)
			data["roof_slew"] = true
	if tree_recovery and tree_recovery.controls:
		data["boom_instruction"] = tree_recovery.instruction(self)
	if tanker and (loaded or phase == "rigged"):
		data["milk_load"] = tanker.surge
	return data
