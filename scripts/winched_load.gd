extends CharacterBody3D
## The casualty keeps its artwork, tow eyes and wheels. This collision body
## carries their weight while the line is loaded, then hands them back to the lift.
var yaw_speed := 0.0
var pitch_speed := 0.0
var roll_speed := 0.0
var footprint: Vector3
var blocked := false

func fit(rig) -> void:
	name = "WinchedChassis"
	collision_layer = 0
	collision_mask = 1
	footprint = rig.car.get_meta("body_size")
	var shape := BoxShape3D.new()
	shape.size = Vector3(footprint.x*1.92,footprint.y+0.43,footprint.z*1.88)
	var hull := CollisionShape3D.new()
	hull.position.y = footprint.y+.12+shape.size.y*.5
	hull.shape = shape
	add_child(hull)
	rig.add_child(self)
	global_transform = rig.car.global_transform

func brake() -> void:
	velocity = Vector3.ZERO
	yaw_speed = 0.0
	pitch_speed = 0.0
	roll_speed = 0.0

func pull(rig, anchor: Vector3, reel_speed: float, dt: float) -> void:
	global_transform = rig.car.global_transform
	var eye: Vector3 = rig.eyelet_point(rig.line_end)
	var direction := eye.direction_to(anchor)
	var yaw_frame := Basis(Vector3.UP,rotation.y)
	var local_velocity := yaw_frame.inverse()*velocity
	var lateral := Vector3(local_velocity.x,0,0)
	# The line can only pull. Resistance across the tires exceeds rolling resistance.
	var acceleration := direction * (reel_speed*3.8)
	acceleration -= yaw_frame*(lateral*2.7+Vector3(local_velocity.x,0,local_velocity.z)*2.1)
	var center_of_mass := global_position+global_basis.y*(footprint.y+.16)
	var torque := yaw_frame.inverse()*((eye-center_of_mass).cross(direction)*(reel_speed*3.8))
	var axle := footprint.z*.61
	var track := footprint.x
	var pitch_inertia := (footprint.z*footprint.z+.65)/3.
	var roll_inertia := (track*track+.65)/3.
	var yaw_inertia := (footprint.z*footprint.z+track*track)/3.
	acceleration.y -= 9.81
	# Four sprung tire contacts act independently, including across a diagonal ditch.
	for side: float in [-1.,1.]:
		for end: float in [-1.,1.]:
			var offset := global_basis * Vector3(side*track,0,end*axle)
			var tire := global_position+offset
			var ground: float = rig.ground_height(tire)
			var vertical_speed := velocity.y-pitch_speed*end*axle+roll_speed*side*track
			var support := clampf(9.81*.25+45.*(ground-tire.y)-3.9*vertical_speed,0.,28.)
			acceleration.y += support
			torque.x -= end*axle*support
			torque.z += side*track*support
	velocity += acceleration*dt
	pitch_speed += (torque.x/pitch_inertia-pitch_speed*1.6)*dt
	roll_speed += (torque.z/roll_inertia-roll_speed*1.6)*dt
	yaw_speed += (torque.y/yaw_inertia-yaw_speed*2.5)*dt
	var old_position := global_position
	blocked = false
	var hit := move_and_collide(velocity*dt,false,.002)
	if hit:
		var normal := hit.get_normal()
		blocked = absf(normal.y)<.6 and direction.dot(normal)<-.40
		velocity = velocity.slide(normal)
		var slide := hit.get_remainder().slide(normal)
		if slide.length_squared()>.0000001: move_and_collide(slide,false,.002)
	var old_rotation := rotation
	rotation += Vector3(pitch_speed,yaw_speed,roll_speed)*dt
	# A swinging bumper cannot turn through a wall just because the center cleared it.
	if rig.load_obstructed(rig.car,global_transform,track,footprint.y+.32,[-footprint.z,footprint.z]):
		rotation = old_rotation
		yaw_speed = 0.0
		if hit: global_position = old_position
	rig.car.global_transform = global_transform
	if rig.road_wheels:
		var radius: float = rig.road_wheels.radius
		for i in rig.road_wheels.hubs.size():
			var hub: Node3D = rig.road_wheels.hubs[i]
			var tread := to_global(Vector3(hub.position.x,0,hub.position.z))
			var travel: float = (rig.ground_height(tread)-tread.y)/maxf(.55,global_basis.y.y)
			hub.position.y = radius+clampf(travel,-.16,.16)
			if not rig.axle_fault: rig.road_wheels.roll_on_ground(i,false)
