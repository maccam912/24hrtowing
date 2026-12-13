extends RefCounted
## A familiar landmark can change once, between visits. Keep the pass count
## with the physical car, so a vehicle lifted by the lights can't come back.
static func survey(game) -> void:
	var director = game.sightings
	if not game.rig.in_cab or director.once.has("turned_roadside") or director.is_departed(): return
	var at: Vector3 = game.rig.truck.position
	for key: String in director.aftermath:
		var spot: Dictionary = director.aftermath[key]
		if spot.id != "roadside_tape": continue
		var point := Vector3(spot.x,0,spot.z)
		var distance := at.distance_to(point)
		if distance < 35. and not spot.get("passing",false) and absf(game.rig.speed)>1.5:
			if game.rig.eyes.is_position_in_frustum(point+Vector3.UP):
				spot.passing = true
				spot.passes = int(spot.get("passes",0))+1
		if distance < 140.: continue
		spot.erase("passing")
		if game.completed < 8 or int(spot.get("passes",0)) < 3: continue
		if not director.active.is_empty() or director.standstill.is_active(): continue
		if game.rig.eyes.is_position_in_frustum(point+Vector3.UP): continue
		spot.yaw = wrapf(float(spot.yaw)+PI,-PI,PI)
		spot.observed_kind = "turned_roadside"
		spot.observation_key += "/turned"
		director.once.turned_roadside = true
		director.scene.remove_remnant(key)
		director.scene.add_remnant(key,spot)
		game.save()
		return
