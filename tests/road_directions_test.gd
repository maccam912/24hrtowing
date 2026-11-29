extends SceneTree

const County := preload("res://scripts/county.gd")
const Directions := preload("res://scripts/road_directions.gd")

var failed := false

func check(words: String, expected: Array) -> void:
	for part: String in expected:
		if not words.to_lower().contains(part.to_lower()):
			failed = true
			printerr("Missing ‘", part, "’ in talk-in: ", words)

func check_order(words: String, expected: Array) -> void:
	var after := 0
	for part: String in expected:
		var at := words.findn(part, after)
		if at < 0:
			failed = true
			printerr("Expected ", expected, " in travel order: ", words)
			return
		after = at + part.length()

func check_itinerary() -> void:
	var nav := Directions.new()
	nav.build([
		{"name":"Highway 64", "points":PackedVector2Array([Vector2(100,100),Vector2(550,100)])},
		{"name":"Farm Road", "points":PackedVector2Array([Vector2(190,100),Vector2(190,150)])},
		{"name":"North Road", "points":PackedVector2Array([Vector2(250,100),Vector2(250,50)])},
		{"name":"KK", "points":PackedVector2Array([Vector2(310,100),Vector2(310,350)])},
		{"name":"Mill Road", "points":PackedVector2Array([Vector2(310,285),Vector2(520,285)])},
	])
	var stop := Vector2(450,279)
	var route := nav.cue(Vector2(140,100),270,stop,"mill")
	check_order(route.instruction, ["turn around","Highway 64","second right","KK","left","Mill Road","left shoulder"])
	check(route.next_instruction, ["turn around"])
	if str(route.next_instruction).contains("Mill Road"):
		failed = true
		printerr("The current-turn cue includes a later maneuver: ",route.next_instruction)
	var facing_east := nav.cue(Vector2(140,100),90,stop,"mill")
	check_order(facing_east.next_instruction, ["second right","KK"])
	var offroad := nav.cue(Vector2(140,124),90,stop,"mill")
	check(offroad.instruction, ["back to the road","KK","Mill Road","left shoulder"])
	var past_farm := nav.cue(Vector2(240,100),90,stop,"mill").instruction as String
	check_order(past_farm, ["right","KK","left","Mill Road","left shoulder"])
	if past_farm.contains("second right"):
		failed = true
		printerr("The passed farm turn still counts toward KK: ",past_farm)
	var past_turn := nav.cue(Vector2(310,190),180,stop,"mill").instruction as String
	check_order(past_turn, ["KK","left","Mill Road","left shoulder"])
	if past_turn.contains("Highway 64"):
		failed = true
		printerr("A completed road is still on the itinerary: ",past_turn)
	var missed := nav.cue(Vector2(310,327),180,stop,"mill").instruction as String
	check_order(missed, ["turn around","KK","right","Mill Road","left shoulder"])
	var from_east := nav.cue(Vector2(492,285),270,stop,"mill")
	check(from_east.instruction, ["right shoulder"])
	check(from_east.next_instruction, ["right shoulder"])
	check(nav.cue(Vector2(450,285),90,stop,"mill").instruction, ["left shoulder"])

func check_pickup_approach(nav: RefCounted) -> void:
	var stop := Vector2(367,180)
	var label := "the west hay strip"
	var road: Dictionary = nav.cue(Vector2(400,120),180,stop,label,false,true)
	check(road.instruction, ["Kolpack Rd","red triangle on the right shoulder",label])
	var across: Dictionary = nav.cue(Vector2(415,180),270,stop,label,false,true)
	check_order(across.instruction, ["west", "back to the road", "red triangle", "west shoulder"])
	var field: Dictionary = nav.cue(Vector2(380,180),270,stop,label,false,true)
	check(field.instruction, ["west",label])
	if "back to the road" in field.instruction or "triangle" in field.instruction:
		failed = true
		printerr("The truck has already crossed the marked shoulder: ",field.instruction)
	check(nav.cue(stop,270,stop,label,false,true).instruction, ["you're at",label])

func _initialize() -> void:
	check_itinerary()
	var county := County.new()
	for guide in [county.drop_guide,county.freight_guide,county.milk_guide]:
		county.add_child(guide)
	var nav := Directions.new()
	var bridge := Vector2(-435, 6)
	nav.build(county.map_roads())
	check_pickup_approach(nav)
	check(nav.cue(Directions.DRIVEWAY, 90, bridge, "river bridge").instruction, ["yard gate", "right", "County K"])
	check(nav.cue(Directions.DRIVEWAY, 90, Vector2(314,-409), "Section 3").instruction, ["left", "north"])
	check(nav.cue(Vector2(0,-20), 180, bridge, "river bridge").instruction, ["right", "co-op", "Highway 64", "west"])
	check(nav.cue(Vector2(0,32), 180, bridge, "river bridge").instruction, ["turn around", "north"])
	check(nav.cue(Vector2(-480,0), 90, bridge, "river bridge").instruction, ["right shoulder"])
	check(nav.cue(Vector2(-160,50), 270, bridge, "river bridge").instruction, ["Highway 64", "north", "back to the road"])
	check(nav.cue(Vector2(10.54,-64), 90, bridge, "river bridge").instruction, ["County K", "west", "back to the road"])
	check(nav.cue(Vector2(0,-30), 0, Directions.DRIVEWAY, "Brandt yard").instruction, ["left", "Brandt sign"])
	check(nav.cue(Vector2(0,-95), 180, Directions.DRIVEWAY, "Brandt yard").instruction, ["right", "Brandt sign"])
	check(nav.driven_road(Vector2(423,336)), ["Hoffmann lane"])
	check(nav.driven_road(Vector2(441,-463)), ["Alder Cut"])
	if nav.driven_road(Vector2(441,-535)) != "":
		failed = true
		printerr("The old logging road beyond N5420 should stay off the modern map.")
	if nav.cue(Vector2(0,-20), 180, bridge, "river bridge").maneuver != "right" or nav.cue(Vector2(0,32), 180, bridge, "river bridge").maneuver != "around":
		failed = true
		printerr("Pencil arrows should match the spoken turn and turnaround.")
	check(nav.driven_road(Vector2(180,401)), ["Hendricks Rd"])
	county.free()
	if not failed:
		print("CHECKS PASSED — route notes at the gate, junctions, missed turns, shoulders and unprinted land")
	quit(int(failed))
