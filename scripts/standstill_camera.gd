extends Camera3D
## Exterior coverage of the county hold. Shots depend only on the current beat,
## so Continue can cut straight back to the same part of a move.

const PUMP_CANOPY := AABB(Vector3(-76.65,3.93,12.45),Vector3(11.3,.65,7.1))
const WRECKER := AABB(Vector3(-1.4,.18,-4.25),Vector3(2.8,3.35,9.0))
var shot := &""
var angle := 0.0
var lift := 0.0

func present(game, scene, phase: String, time: float, lights) -> void:
	if phase == "hold_1" and time < scene.NUDGE_1_TIME-2.0:
		var truck: Node3D = game.rig.truck
		var at := truck.to_global(Vector3(-1.8,4.35,3.75))
		# A rig parked by the pumps can put the shoulder shot inside the canopy.
		if PUMP_CANOPY.intersects_segment(scene.CARS_FOCUS,at) != null or not game.rig.cast_ray(scene.CARS_FOCUS,at).is_empty():
			_track(game,&"forecourt",scene.CARS_FOCUS,Vector3(10,5,9),Vector3(9,4.6,9),smoothstep(0.,3.,time),scene.CARS_FOCUS,53.)
		else:
			_frame(at,scene.CARS_FOCUS,53.0)
	elif phase in ["hold_1","nudge_1"] or (phase == "hold_2" and time < 1.2):
		# Keep the lens at the stripe: the car grows in frame as its tire passes it.
		var nose: Vector3 = scene.car_1.global_position + Vector3(-1.0,.83,.45)
		_track(game,&"first_tire",scene.CAR1_BASE,Vector3(-4.6,.83,4.25),Vector3(-4.6,.83,4.25),0.0,nose,44.0)
	elif phase in ["hold_2","nudge_2"]:
		var wagon: Vector3 = scene.car_2.global_position + Vector3(-.20,.89,0.0)
		_track(game,&"second_car",scene.CAR2_BASE,Vector3(-4.6,1.15,-5.1),Vector3(-4.6,1.15,-5.1),0.0,wagon,41.0)
	elif phase == "final_quiet" and scene.recheck_time > 1.2 and scene.recheck_time < scene.RECHECK_DURATION - 1.2:
		var truck: Node3D = game.rig.truck
		var offset := truck.global_basis*Vector3(-9.,4.6,-7.)
		_track(game,&"cab_recheck",truck.global_position,offset,offset,0.,lights.focus_point(),54.)
	elif phase == "departing" and scene.inspection_time > 66.1 and is_instance_valid(lights):
		var origin: Vector3 = lights.launch_origin(scene.inspection_time)
		var perch := origin + Vector3(-25.0,-3.4,-16.0)
		perch.y = maxf(2.45,perch.y)
		if not game.rig.clear_sightline(origin,perch): perch.y += 7.0
		_frame(perch,origin+Vector3(39.0,2.5,-.5),52.0)
	elif phase == "departing" or (phase == "final_quiet" and time >= 62.0 and time <= 66.0):
		# Leave the horizon still. The lights cross the frame and converge on the road's vanishing point.
		_frame(Vector3(-81.5,2.45,-10.8),Vector3(-16.0,9.1,4.4),49.0)
	elif phase == "final_quiet":
		var light_at: Vector3 = lights.focus_point() if is_instance_valid(lights) else scene.CARS_FOCUS
		if time > 66.0:
			_reprise(game,scene,fposmod(time-66.0,36.0),light_at)
		else:
			_search(game,scene,time,light_at)
	else:
		release_view(game)
		return
	if not current: make_current()

func release_view(game) -> void:
	if current and is_instance_valid(game.rig):
		game.rig.get_camera().make_current()
	shot = &""

func _frame(at: Vector3, aim: Vector3, lens: float) -> void:
	global_position = at
	look_at(aim,Vector3.UP)
	fov = lens

func _search(game,scene,time: float,light_at: Vector3) -> void:
	if time < 7.0:
		var approach := smoothstep(0.0,7.0,time)
		var target := Vector3(-73,3.6,7).lerp(light_at,.35)
		_track(game,&"arrival",scene.CARS_FOCUS,Vector3(14,3.1,10),Vector3(11.7,4.9,10),approach,target,57)
	elif time < 17.0:
		_inspect(game,&"sedan",scene.car_1.global_position,time-7,light_at,Vector3(4.9,2.45,6.4),Vector3(.8,1.7,7.0))
	elif time < 27.0:
		_inspect(game,&"wagon",scene.car_2.global_position,time-17,light_at,Vector3(-3.9,1.5,-7.6),Vector3(-5.1,2.65,-5.8))
	elif time < 37.0:
		_inspect(game,&"squad",scene.squad_car.global_position,time-27,light_at,Vector3(5.5,1.85,7.85),Vector3(1.65,2.2,7.3))
	elif time < 47.0:
		_inspect(game,&"plow",scene.plow_truck.global_position,time-37,light_at,Vector3(-8.6,1.5,7.5),Vector3(-5.2,3.1,9.0))
	elif time >= 50.8 and time < 53.4:
		# One light passes within arm's reach of Brandt's window. Catch it from his seat.
		var cab: Node3D = game.rig.body
		var outside := cab.to_local(light_at)
		outside.x = minf(outside.x,-2.3)
		outside.z = clampf(outside.z,-4.4,.85)
		_frame(cab.to_global(game.rig.Truck.EYE),cab.to_global(outside),69.0)
	elif time < 57.0:
		var truck: Node3D = game.rig.truck
		var driver_side := truck.global_basis*Vector3(-6.4,2.6,-7.1)
		var alongside := truck.global_basis*Vector3(-8.4,2.35,-3.2)
		_inspect(game,&"wrecker",truck.global_position,time-47,light_at,driver_side,alongside)
	else:
		var lift_out := smoothstep(57.0,62.0,time)
		var lot := Vector3(-58.5,0.0,6.0)
		_track(game,&"regroup",lot,Vector3(11,11,19),Vector3(8,14,20),lift_out,lot.lerp(light_at,.52),55)

func _inspect(game, key: StringName, center: Vector3, time: float, light_at: Vector3, start: Vector3, finish: Vector3) -> void:
	# Stay with the vehicle as the lights arrive. Then let the lens follow the low pass over the glass.
	var focus := center + Vector3.UP*1.35
	var light_offset := (light_at-focus).limit_length(5.4)
	var pan := smoothstep(0.0,2.0,time)
	_track(game,key,center,start,finish,smoothstep(0.0,10.0,time),focus+light_offset*pan*.40,48.0)

func _reprise(game,scene,time: float,light_at: Vector3) -> void:
	var center: Vector3
	if time < 9.0:
		center = game.rig.get_truck_position()
		_track(game,&"circle_back",center,Vector3(7,6.3,12),Vector3(10,6.5,11),smoothstep(0.,9.,time),center.lerp(light_at,.63),58.)
	elif time < 15.0:
		center = scene.CARS_FOCUS
		_track(game,&"across_the_lot",center,Vector3(6,3.4,9),Vector3(3.6,4.8,9.2),smoothstep(9.,15.,time),center.lerp(light_at,.58),57.)
	elif time < 27.0:
		# Travel down the stopped line with the lights as they cross from squad to blade.
		var cross := smoothstep(17.,25.,time)
		center = scene.squad_car.global_position.lerp(scene.plow_truck.global_position,cross)
		_track(game,&"along_main",center,Vector3(-3,4.4,14),Vector3(4,4,13),cross,center.lerp(light_at,.68),58.)
	else:
		center = Vector3(-56.,0.,4.)
		_track(game,&"over_main",center,Vector3(12.,7.5,21.),Vector3(10.,5.,21.),smoothstep(27.,36.,time),center.lerp(light_at,.73),56.)

func _track(game,key: StringName,center: Vector3,start: Vector3,finish: Vector3,progress: float,aim: Vector3,lens: float) -> void:
	if shot != key:
		shot = key
		angle = 0.0
		lift = 0.0
		# Brandt may park on either side of a setup. Pick one clear camera track on the cut.
		for yaw: float in [0.0,PI*.5,-PI*.5,PI]:
			angle = yaw
			if _clear(game,center,start.rotated(Vector3.UP,yaw),key) and _clear(game,center,finish.rotated(Vector3.UP,yaw),key):
				break
			if yaw == PI:
				angle = 0.0
				lift = 5.0
	var offset := start.lerp(finish,progress).rotated(Vector3.UP,angle)
	_frame(center+offset+Vector3.UP*lift,aim,lens)

func _clear(game,center: Vector3,offset: Vector3,key: StringName) -> bool:
	var at := center+offset
	var target := center + Vector3.UP*1.30
	if PUMP_CANOPY.intersects_segment(target,at) != null or not game.rig.cast_ray(target,at).is_empty():
		return false
	var truck: Node3D = game.rig.truck
	return key == &"wrecker" or WRECKER.intersects_segment(truck.to_local(target),truck.to_local(at)) == null
