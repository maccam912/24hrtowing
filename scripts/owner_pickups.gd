extends RefCounted
## A signed release frees a stall and preserves the intake in the register.
## It never creates a new job, files a slip or reverses the original fee.
const Tutorial := preload("res://scripts/tutorial_tow.gd")
const Store := preload("res://scripts/fuel_store.gd")
const Fittings := preload("res://scripts/yard_fittings.gd")
const Tracks := preload("res://scripts/snow_tracks.gd")
const SIGNATURES := ["C. Nowak","A. Lee","R. Schmitz","J. Lor","K. Petrowski","S. Hart","D. Wilke","F. Nygaard","B. Yang","T. Krueger","M. West","L. Bender"]
const LANE_Z := -61.6
const STARTER := "Co-op got that starter fixed, Brandt. The owner signed for the blue sedan and drove it home."

var history := []
var tracks: Tracks
var departing: Node3D
var stub: Node3D
var customer: Node3D
var rescued := {}
var thanked := 0
var last_distance := 0.

func save_state() -> Dictionary:
	return {"history":history.duplicate(true),"rescued":rescued.duplicate(),"thanked":thanked}

func restore(data: Dictionary) -> void:
	for node in [tracks,stub,customer]:
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	tracks = null
	departing = null
	stub = null
	customer = null
	history = data.get("history",[]).duplicate(true)
	rescued = data.get("rescued",{}).duplicate()
	thanked = int(data.get("thanked",0))
	last_distance = 0.

func stall_point(game, slot: int) -> Vector3:
	return game.PARKING[slot] if slot < game.PARKING.size() else Fittings.west_stall(slot-game.PARKING.size())

# A ticket's index in the active list can change. Its physical stall must
# stay put. Older ledgers used the array index for the same assignment.
func admit(stored: Array, job: Dictionary) -> void:
	var row: Dictionary = stored.back()
	var used := {}
	for i in stored.size()-1:
		used[int(stored[i].get("yard_slot",i)) if stored[i] is Dictionary else i] = true
	var slot := 0
	while used.has(slot): slot += 1
	row.yard_slot = slot
	row.owner_pickup = job.get("id") in ["rotation","high_center","tutorial_tow"] and job.get("kind")=="hazard" \
		and not (job.has("case_id") or job.has("aftermath_key") or job.has("recovery") or job.has("sheriff_order"))

func sync(game) -> void:
	if not rescued.is_empty() and not is_instance_valid(customer):
		customer = Store.returning_driver(game.world,int(rescued.variant))
	if history.is_empty(): return
	var latest: Dictionary = history.back()
	if is_instance_valid(stub) and stub.get_meta("number") == latest.number: return
	if is_instance_valid(stub):
		stub.hide()
		stub.queue_free()
	stub = Fittings.clip_release(game.world,latest)
	stub.set_meta("number",latest.number)
	if not is_instance_valid(tracks):
		tracks = Tracks.new()
		tracks.name = "OwnerTireTracks"
		tracks.build(game.world,game.county)
	tracks.restore([])
	if int(latest.yard_slot) < int(latest.capacity) and game.completed <= int(latest.filed)+2:
		_lay_tracks(stall_point(game,int(latest.yard_slot)))
		for driver in game.rig.departures:
			if driver.identity.get("owner_release",false) and driver.identity.vin == latest.vin:
				_follow_departure(driver.car)
				break

# Through the gap between the impound book and the amber corner post,
# around the outside of the west evidence enclosure and right onto K.
func _lay_tracks(at: Vector3) -> void:
	var path := Curve3D.new()
	var side := 1. if at.z < LANE_Z else -1.
	path.add_point(at-Vector3.BACK*side*1.3,Vector3.ZERO,Vector3.BACK*side*3.7)
	if at.x < -81.:
		var aisle := -73.3 if side > 0. else -53.3
		path.add_point(Vector3(at.x+5.,0,aisle),Vector3.LEFT*3.,Vector3.RIGHT*4.)
		path.add_point(Vector3(-67.,0,LANE_Z),Vector3.LEFT*6.,Vector3.RIGHT*4.)
	else:
		if at.x == -56. or at.x == -35.:
			at.x += 1.55
			path.add_point(Vector3(at.x,0,-73.5),Vector3.FORWARD*2.3,Vector3.BACK*6.)
		path.add_point(Vector3(at.x+6.,0,LANE_Z),Vector3.LEFT*5.,Vector3.RIGHT*2.)
	path.add_point(Vector3(-8.,0,LANE_Z),Vector3.LEFT*2.,Vector3.RIGHT*3.2)
	path.add_point(Vector3(-2.15,0,LANE_Z+6.),Vector3.FORWARD*3.2)
	for i in ceili(path.get_baked_length()):
		var p := path.sample_baked(i)
		var tangent := path.sample_baked(i+.45)-path.sample_baked(i-.45)
		tracks.mark(p,atan2(tangent.x,tangent.z),.89,.23)

func _due(game) -> int:
	for i in game.stored.size():
		if game.stored[i] is not Dictionary: continue
		var row: Dictionary = game.stored[i]
		var index := int(row.get("number",0))-1001
		if index < 0 or index >= game.slips.size() or row.get("mail",false) or row.get("turned_north",false): continue
		var slip: Dictionary = game.slips[index]
		if slip.get("kind") != "hazard" or slip.get("vin","") != row.get("vin") or slip.get("number") != row.number: continue
		if not row.has("plate") or not row.has("variant"): continue
		if slip.has("case_id") or slip.has("sheriff_order") or slip.has("recovery") or slip.has("wheel_fault"): continue
		# Before releases existed, only known rotation VINs and the co-op car
		# can be identified with confidence. Preserve handwritten older entries.
		if Tutorial.matches(row): return i
		var ordinary := str(row.get("vin","")).begins_with("1BTRS39C5WJ") or slip.has("field_berm")
		if not row.get("owner_pickup",ordinary): continue
		var wait := 6 + posmod(str(row.vin).hash(),10)
		if game.completed-index-1 >= wait: return i
	return -1

func _release(game, i: int, witnessed: bool) -> void:
	var capacity: int = game._yard_capacity()
	var record: Dictionary = game._storage_tag(i)
	var slot := int(record.get("yard_slot",i))
	record.yard_slot = slot
	record.from_stall = record.stall
	record.collected_at = game.clock()
	record.filed = game.completed
	record.capacity = capacity
	record.owner = "D. Kroll" if Tutorial.matches(record) else SIGNATURES[posmod(str(record.vin).hash(),SIGNATURES.size())]
	history.append(record)
	# Keep old tags tied to real stalls, even for a prior unnumbered row.
	# A waiting overflow car comes in first, just as when the west gate opens.
	for j in game.stored.size():
		if game.stored[j] is not Dictionary:
			game.stored[j] = {"route":game.stored[j]}
		var entry: Dictionary = game.stored[j]
		if j >= capacity:
			entry.yard_slot = slot if i < capacity and j == capacity else j-int(j>i)
		elif not entry.has("yard_slot"):
			entry.yard_slot = j
	game.stored.remove_at(i)
	game._display_storage()
	if witnessed: _drive_out(game,record)
	game.save()

func _drive_out(game, record: Dictionary) -> void:
	# The customer is already through the storage turn when Brandt comes
	# back into sight. Hand off to the same persistent traffic as a ditch pull.
	var rig = game.rig
	var ticket := {"owner_release":true,"plate":record.plate,"vin":record.vin,
		"variant":int(record.variant),"driver_variant":0}
	var car: Node3D = rig.Scene.car(rig,"ditch",ticket.variant,ticket)
	car.position = Vector3(maxf(-44.,stall_point(game,record.yard_slot).x+6.),0,LANE_Z)
	car.rotation.y = -PI*.5
	var driver: Node3D = rig.Scene.person(rig,false)
	driver.hide()
	var lights: Node3D = rig.Scene.car_lamps(car,"running",-1)
	var ride = rig.DepartingDriver.new(rig,car,driver,lights,car.position,car.rotation.y,ticket)
	rig.departures.append(ride)
	_follow_departure(car)

func _follow_departure(car: Node3D) -> void:
	departing = car
	tracks.multimesh.visible_instance_count = 0
	_expose_tracks()

# An owner still in sight shouldn't leave tire prints ahead of the car.
func _expose_tracks() -> void:
	var end := tracks.multimesh.visible_instance_count
	while end < tracks.history.size()*2:
		var pair: Array = tracks.history[end/2]
		if mini(pair[0],-800) > departing.position.x*100. or (pair[0] > -800 and pair[1] > departing.position.z*100.): break
		end += 2
	tracks.multimesh.visible_instance_count = end
	if end == tracks.history.size()*2: departing = null

func survey(game) -> void:
	if game.sightings.standstill.is_active() or not game.active: return
	_meet_again(game)
	var distance: float = game.rig.get_truck_position().distance_to(game.SPAWN)
	var inbound := last_distance > distance
	last_distance = distance
	if not history.is_empty():
		var last: Dictionary = history.back()
		if not last.get("announced",false) and distance < 49. and game.rig.in_cab and not game.speech_busy() \
				and game.sightings.active.is_empty() and not game.job.has("case_id"):
			last.announced = true
			if Tutorial.matches(last):
				game.speak("DISPATCH",STARTER,true)
			elif int(last.yard_slot) < int(last.capacity):
				game.rig.show_note("%s signed out %s from %s." % [last.owner,last.plate,last.from_stall],6.)
			game.save()
		if game.completed <= int(last.filed): return
		if game.completed > int(last.filed)+2 and distance > 100. and is_instance_valid(tracks) and not tracks.history.is_empty():
			tracks.restore([])
	if distance < 90. or game._near(game.SPAWN,90.) or game.stored.is_empty(): return
	var i := _due(game)
	if i < 0: return
	# A second truck across the driveway can hide the entire exit.
	var blocked: bool = is_instance_valid(game.fleet.model) and absf(game.fleet.model.position.z-LANE_Z)<7.
	var witness: bool = history.size()%3 == 1 and not blocked and i < game._yard_capacity() and not Tutorial.matches(game.stored[i])
	if witness and (not inbound or distance > 111.): return
	_release(game,i,witness)

# A real driver from a completed ditch pull. No one leaves the road scene
# to appear here and the counter never changes while the player is inside.
func _meet_again(game) -> void:
	if game._near(Store.CUSTOMER,32.): return
	if is_instance_valid(customer):
		if thanked < int(rescued.number): return
		customer.hide()
		customer.queue_free()
		customer = null
		rescued = {}
	for list in [game.pending_slips,game.slips]:
		for i in range(list.size()-1,-1,-1):
			var slip: Dictionary = list[i]
			var number := int(slip.get("number",0))
			if number <= thanked+4: break
			if slip.get("kind") != "ditch" or not Store.THANKS.has(slip.get("reply","")): continue
			if game.rig.departures.any(func(d): return d.identity.get("vin") == slip.get("vin")): continue
			rescued = {"number":number,"variant":slip.get("driver_variant",0),"reply":slip.reply,
				"road":str(slip.location).get_slice(" · ",0),"vehicle":str(slip.vehicle).to_lower()}
			customer = Store.returning_driver(game.world,int(rescued.variant))
			return

func advance(dt: float, game) -> void:
	if is_instance_valid(departing):
		_expose_tracks()
	elif is_instance_valid(tracks) and tracks.multimesh.visible_instance_count < tracks.history.size()*2:
		tracks.multimesh.visible_instance_count = tracks.history.size()*2
	if not is_instance_valid(customer) or game.rig.in_cab: return
	var toward: Vector3 = game.rig.foot-customer.global_position
	if toward.length_squared() > 22.: return
	customer.rotation.y = rotate_toward(customer.rotation.y,atan2(-toward.x,-toward.z),dt*2.2)
	if thanked < int(rescued.number) and not game.speech_busy() and not greeting(game).is_empty():
		greet(game)
		game.save()

func greeting(game) -> String:
	if not is_instance_valid(customer) or game.rig.in_cab or thanked == int(rescued.number): return ""
	if game.county.inside_fuel_store(game.rig.foot) and game.is_facing(customer.global_position,1.95):
		return "Talk to the driver from %s" % rescued.road
	return ""

func greet(game) -> void:
	if greeting(game).is_empty(): return
	thanked = int(rescued.number)
	game.speak("DRIVER","Brandt! You pulled my %s out on %s. %s" % [rescued.vehicle,rescued.road,Store.THANKS[rescued.reply]])

func mai_story(game) -> bool:
	if not is_instance_valid(customer) or rescued.get("mai",false): return false
	rescued.mai = true
	game.speak("MAI","The one by the coffee pot was asking about you. Said you got them out on %s." % rescued.road)
	return true
