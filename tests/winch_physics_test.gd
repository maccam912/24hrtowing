extends "res://tests/rig_test.gd"

class Ditch extends Node3D:
	func ground_height(x: float,z: float) -> float:
		# A diagonal bank has different heights under all four contact patches.
		return -1.36*smoothstep(4.5,9.5,x+z*.19)
	func road_distance(x: float,_z: float) -> float:
		return absf(x)

func hook(kind: String, at: Vector3, yaw: float) -> void:
	rig.set_spawn(Vector3.ZERO)
	rig.start_job(kind,at,yaw)
	rig.in_cab = false
	rig.phase = "rigged"
	rig.line_end = -1
	rig.free_line = rig.drum_point().distance_to(rig.eyelet_point(-1))+.45
	stand_at(rig.panel_point())

func run() -> void:
	var world := Ditch.new()
	root.add_child(world)
	rig=Rig.new()
	world.add_child(rig)
	rig.setup(world)
	await physics_frame
	hook("ditch",Vector3(12,0,13),-.24)
	var low: float = rig.car.position.y
	var initial_heading: float = rig.car.rotation.y
	var pitch := 0.
	var roll := 0.
	for i in 1700:
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,true,false,STEP)
		if rig.phase!="rigged": break
		pitch = maxf(pitch,absf(rig.car.rotation.x))
		roll = maxf(roll,absf(rig.car.rotation.z))
	require(rig.phase=="departing" and rig.car.position.y-low>.9,"the driver receives the car after it crests the bank")
	require(pitch>.07 and roll>.06 and absf(angle_difference(initial_heading,rig.car.rotation.y))>.3,
		"an oblique bumper pull pivots the nose, pitches the chassis and loads the downhill tires")
	print("Ditch body pitch %.1f°, roll %.1f°." % [rad_to_deg(pitch),rad_to_deg(roll)])
	hook("hazard",Vector3(0,0,17),0.)
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.,3.,.6)
	var shape := CollisionShape3D.new()
	shape.shape = box
	wall.add_child(shape)
	world.add_child(wall)
	wall.position = Vector3(0,1.5,10.)
	await physics_frame
	for i in 1500: rig.set_controls(Vector2.ZERO,Vector2.ZERO,true,false,STEP)
	require(rig.phase=="rigged" and rig.car.position.z>12.1 and rig.car.position.z<13.,
		"the casualty's collision hull stops at the barrier under sustained power")
	wall.free()
	await physics_frame
	for i in 1400:
		if rig.phase=="at_lift": break
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,true,false,STEP)
	require(rig.phase=="at_lift","clearing the pull lets the same vehicle reach the lift")
	for side: float in [-1.,1.]:
		for toward_block: bool in [false,true]:
			rig.set_spawn(Vector3(side*14.,0,0.),-side*PI*.5)
			rig.start_job("hazard",Vector3.ZERO,0.,{"recovery":"roll","two_drum_roll":true})
			rig.second_winch = true
			rig.snatch_block = true
			rig.phase = "rigged"
			rig.in_cab = false
			rig.rollover.fetched = true
			rig.rollover.set_block(rig)
			rig.rollover.take_controls(rig)
			var restrain := Vector2.UP if toward_block else Vector2.LEFT
			var haul := Vector2.LEFT if toward_block else Vector2.UP
			var target: Vector3 = rig.rollover.ground_block.position if toward_block else rig.drum_point()
			var eye_side := 1. if toward_block else -1.
			var span := target.distance_to(rig.rollover.axle_eye(rig,eye_side))
			var start: Vector3 = rig.car.position
			for i in 135: rig.rollover.stroke(rig,restrain,STEP)
			rig.restore_state(rig.save_state())
			for i in 120: rig.rollover.stroke(rig,haul,STEP)
			var turn: float = side*(-1. if toward_block else 1.)
			require((rig.car.position.x-start.x)*turn>.5 and target.distance_to(rig.rollover.axle_eye(rig,eye_side))<span-.6,
				"the car tips toward the working anchor and that loaded line shortens from either shoulder")
	world.queue_free()
	await process_frame
	if not failed: print("CHECKS PASSED — oblique cable torque, ditch suspension, solid obstacle, four mirrored drum/anchor choices and saved setup")
	quit(int(failed))
