extends SceneTree

const County := preload("res://scripts/county.gd")
const Dispatch := preload("res://scripts/dispatch.gd")
const Addresses := preload("res://scripts/fire_numbers.gd")
var failed := false

func _initialize() -> void:
	run.call_deferred()

func clear_box(space: PhysicsDirectSpaceState3D, center: Vector3, size: Vector3, location: String) -> void:
	var volume := BoxShape3D.new()
	volume.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = volume
	query.transform.origin = center
	if not space.intersect_shape(query,1).is_empty():
		printerr("Static scenery obstructs ",location)
		failed = true

func run() -> void:
	var county := County.new()
	root.add_child(county)
	county.fit_yard(false,false,true)
	await physics_frame
	await physics_frame
	var space := county.get_world_3d().direct_space_state
	# Sweep the full plowed width at bumper and cab height up to the signed closures.
	for road: Dictionary in county.map_roads():
		var a: Vector2 = road.points[0]
		var b: Vector2 = road.points[-1]
		var width := 4.9 if road.name == "Hoffmann lane" else 9.8
		var span := a-b
		var length := span.length()-.4
		var size := Vector3(length,2.5,width) if absf(span.x)>absf(span.y) else Vector3(width,2.5,length)
		clear_box(space,Vector3((a.x+b.x)*.5,1.6,(a.y+b.y)*.5),size,road.name)
	clear_box(space,Vector3(-80,1.5,-63),Vector3(32,2.5,8),"west storage aisle")
	clear_box(space,Vector3(1983,1.5,46.5),Vector3(6,2.5,2.5),"salt shed office aisle")
	clear_box(space,Vector3(133,1.5,413),Vector3(22,2.5,12),"milk transfer pull-through")
	# At a signed pickup there must be room to stand behind either bumper and work the hook.
	for id: String in Dispatch.SITES:
		if not Addresses.PARCELS.has(id): continue
		var site: Dictionary = Dispatch.SITES[id]
		var plate: Vector2 = Addresses.PARCELS[id].at
		var side := Vector2.RIGHT if site.get("north_south",false) else Vector2.DOWN
		for shoulder: float in [-8.4,-5.6,5.6,8.4]:
			var location: Vector2 = site.station+side*shoulder
			if location.distance_to(plate)<6.3:
				printerr("Fire plate occupies the recovery work area at ",id)
				failed = true
	# Siding, plinth or round footing must meet the actual terrain at the downhill wall.
	for at: Vector3 in [Vector3(370.9,0,655),Vector3(377.7,0,653.6),Vector3(19.1,0,-214),Vector3(40,0,737)]:
		var point := PhysicsPointQueryParameters3D.new()
		point.position = county.surface_point(at)+Vector3.UP*.05
		if space.intersect_point(point,1).is_empty():
			printerr("Unsupported building edge at ",at)
			failed = true
	county.free()
	if not failed:
		print("CHECKS PASSED — paved road widths, west storage aisle, highway garage and hillside foundations")
	quit(int(failed))
