extends "res://scripts/county_sites.gd"
## Esker's night counter opens onto the same forecourt as the two diesel pumps.
const Door = preload("res://scripts/fuel_store_door.gd")
const FORECOURT := Vector3(-71,0,18)
const ROOM := Rect2(-8.15,4.25,6.55,7.5)
const COUNTER := Vector3(-5,1.05,9.05)

static func inside(point: Vector3) -> bool:
	var local := point - FORECOURT
	return local.y >= -.3 and local.y < 3.9 and ROOM.has_point(Vector2(local.x,local.z))

func build() -> void:
	origin = FORECOURT
	_store()
	_pumps()

func _store() -> void:
	# Solid retail wings leave a short, level walk to the counter between them.
	b(-10.575,2.10,8.0,4.85,4.2,7.50,"brick",true)
	b(1.70,2.10,8.0,6.60,4.2,7.50,"brick",true)
	b(-4.87,1.98,11.65,6.6,3.96,.20,"cream",true)
	b(-4.87,3.99,8.0,6.6,.18,7.5,"cream")
	b(-4,4.25,8.0,18.5,.24,8.0,"snow")
	b(-4.87,3.47,4.35,6.58,1.52,.21,"brick",true)
	b(-7.47,1.36,4.35,1.37,2.72,.20,"green",true)
	b(-2.56,1.36,4.35,1.92,2.72,.20,"green",true)
	for jamb: float in [-6.78,-3.52]:
		b(jamb,1.36,4.24,.12,2.72,.19,"cream",true)
	b(-5.15,2.71,4.24,3.38,.11,.19,"cream")
	_entry()
	b(-4.87,.019,8.0,6.56,.038,7.50,"cream")
	for i in 10:
		b(-8.12+i*.72,.041,8.0,.014,.004,7.5,"post")
	for i in 11:
		b(-4.87,.041,4.33+i*.72,6.55,.004,.014,"post")
	b(-5.15,.050,5.32,2.25,.028,1.72,"dark")
	for groove in 10:
		b(-6.15+groove*.22,.069,5.32,.019,.008,1.60,"post")
	for x: float in [-10.5,.03,3.23]:
		window(Vector3(x,2.12,4.18),2.60,1.65,PI,true)
	placard(Vector3(-4,3.77,4.09),"ESKER  FUEL & FOOD",14.3,1.01,PI,"oxide")
	placard(Vector3(-2.57,1.78,4.21),"OPEN",1.25,.47,PI,"oxide")
	placard(Vector3(-10.5,1.89,4.00),"HOT COFFEE",2.42,.47,PI,"black")
	for x: float in [-10.55,1.70]:
		var width := 4.85 if x < 0. else 6.60
		b(x,.98,4.19,width,.13,.14,"cream")
		b(x,.82,4.19,width,.065,.14,"green")
		b(x,.11,4.12,width,.18,.35,"slush")
	b(-4.87,1.29,11.53,6.55,.10,.05,"green")
	b(-4.87,1.20,11.53,6.55,.04,.05,"oxide")
	# A night clerk can see the forecourt directly from the register.
	b(-4.86,.52,9.44,6.55,1.04,.86,"wood",true)
	b(-4.86,1.055,9.44,6.55,.08,.99,"cream")
	b(-4.86,.85,8.99,6.55,.09,.045,"green")
	b(-4.86,.14,8.99,6.55,.18,.05,"dark")
	_coffee_service()
	_community_board()
	_register()
	_cooler()
	var mai := preload("res://assets/characters/night_clerk.glb").instantiate() as Node3D
	mai.name = "MaiXiong"
	draw.parent.add_child(mai)
	mai.position = p(-4.98,.04,10.0)
	var animation: AnimationPlayer = mai.get_node("AnimationPlayer")
	animation.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	animation.play("idle")
	b(-4.85,3.76,7.72,3.3,.14,.44,"dark")
	for z: float in [7.60,7.84]:
		b(-4.85,3.66,z,3.15,.060,.085,"fluoro")
	var light := OmniLight3D.new()
	light.position = p(-4.86,2.95,7.25)
	light.light_color = Color("#ffe4b7")
	light.light_energy = 1.8
	light.omni_range = 7.4
	light.omni_attenuation = 1.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 32
	light.distance_fade_length = 12
	draw.parent.add_child(light)

func _entry() -> void:
	# Fixed side panes narrow the truck opening but leave a wide level walk.
	for side: float in [-1.0,1.0]:
		var x := -5.15 + side*1.245
		b(x,1.35,4.26,.69,2.7,.065,"shop_glass",true)
		b(x,.20,4.26,.69,.40,.08,"silver")
		b(x,1.02,4.26,.69,.072,.08,"silver")
		b(-5.15 + side*.92,1.31,4.25,.055,2.62,.09,"silver")
	b(-5.15,2.55,4.24,3.22,.24,.18,"silver")
	b(-5.15,2.64,4.12,.20,.10,.10,"black")
	var door := Door.new()
	draw.parent.add_child(door)
	door.position = p(-5.15,0,4.36)
	door.fit(world.materials)
	world.fuel_door = door

func _coffee_service() -> void:
	# The orange decaf lever matches Mai's advice at the counter.
	for x: float in [-6.76,-6.24]:
		b(x,1.14,9.36,.39,.07,.54,"black")
		cyl(x,1.43,9.47,.27,.54,"silver")
		cyl(x,1.69,9.47,.28,.08,"black")
		beam(Vector3(x,1.64,9.44),Vector3(x,1.60,9.25),.07,.06,"dark")
		b(x,1.59,9.25,.065,.10,.075,"dark")
		b(x,1.74,9.42,.15,.06,.24,"decaf" if x == -6.76 else "dark")
	for n in 3:
		cyl(-5.76,1.20+n*.075,9.39,.16,.19,"white")
		cyl(-5.76,1.29+n*.075,9.39,.167,.014,"cream")
	# A single open cup on the customer side of the urns.
	cyl(-7.17,1.17,9.13,.125,.15,"white")
	cyl(-7.17,1.18,9.13,.127,.045,"green")
	cyl(-7.17,1.245,9.13,.132,.014,"white")
	cyl(-7.17,1.252,9.13,.110,.002,"wood")
	# The wall menu hangs on its own clips above the coffee service.
	placard(Vector3(-6.60,2.24,11.50),"REGULAR  /  DECAF",2.87,.46,PI,"green")
	for x: float in [-7.72,-5.48]:
		b(x,2.50,11.52,.071,.15,.06,"silver")
	# The mugs above the urns each have a regular at the night counter.
	b(-6.60,1.62,11.35,2.68,.06,.38,"wood")
	for i in 7:
		var x := -7.66+i*.34
		var glaze: String = ["green","cream","oxide","white"][i%4]
		cyl(x,1.74,11.31,.17,.18,glaze)
		cyl(x,1.832,11.31,.144,.006,"dark")
		for y: float in [1.70,1.79]:
			b(x+.103,y,11.31,.077,.021,.027,glaze)
		b(x+.135,1.745,11.31,.021,.10,.027,glaze)

func _community_board() -> void:
	# Flush with the wall beside the coffee line. Keep the operator's
	# approach to the customer and the automatic door unobstructed.
	for x: float in [-8.13,-1.62]:
		b(x,.137,7.12,.045,.20,5.73,"dark")
		b(x,1.27,7.12,.042,.09,5.73,"green")
		b(x,1.18,7.12,.042,.04,5.73,"cream")
	b(-8.113,1.99,6.83,.075,1.27,2.34,"dark")
	b(-8.067,1.99,6.83,.021,1.18,2.25,"wood")
	placard(Vector3(-8.047,2.43,6.83),"TAMARACK COUNTY",2.18,.218,PI*.5,"green")
	var notices := ["HAY","FISH FRY","SKATES","BAKE SALE"]
	for i in notices.size():
		var z := 7.62-.515*i
		var y := 1.86+.055*(i%3)
		var paper := "cream" if i%2==0 else "white"
		var angle := -.08 if i%2==0 else .046
		draw.box(p(-8.043,y,z),Vector3(.014,.57,.425),paper,false,Vector3(angle,0,0))
		var heading := label(Vector3(-8.032,y+.15,z),notices[i],.075,PI*.5,Color("#4c3930"))
		heading.rotation.z = angle
		heading.visibility_range_end = 9.
		b(-8.021,y+.255,z,.034,.039,.039,"oxide")
		for line in 3:
			b(-8.032,y+.024-.042*line,z,.007,.011,.26-.035*line,"post")
		if i in [0,2]:
			for j in 5:
				b(-8.04,y-.31,z+.15-.075*j,.017,.143,.064,paper)

func _register() -> void:
	b(-3.72,1.20,9.49,.66,.21,.53,"dark")
	b(-3.72,1.38,9.58,.55,.22,.30,"cream")
	b(-3.72,1.53,9.68,.35,.17,.08,"black")
	label(Vector3(-3.72,1.53,9.63),"0.00",.11,PI,Color("#b5d6aa"))
	for i in 4:
		for j in 3:
			b(-3.92+i*.085,1.32,9.26+j*.069,.06,.035,.048,"cream")
	# Mai's pencil tally lies beside the rolled register tape.
	b(-4.23,1.111,9.40,.21,.013,.43,"white")
	for j in 2:
		for i in 4:
			b(-4.28+i*.031,1.121,9.33+j*.11,.008,.006,.064,"black")
		draw.box(p(-4.232,1.125,9.33+j*.11),Vector3(.14,.006,.009),"black",false,Vector3(0,.26,0))

func _cooler() -> void:
	# The cold case and its milk cartons close the wall behind the till.
	b(-2.83,1.29,11.30,2.15,2.51,.56,"dark")
	for x: float in [-3.33,-2.33]:
		b(x,1.24,10.98,.88,1.94,.08,"glass")
		for level: float in [.58,1.09,1.60]:
			b(x,level,10.90,.86,.035,.10,"cream")
			for n in 3:
				b(x-.24+n*.24,level+.14,10.93,.13,.23,.08,"white")
				b(x-.24+n*.24,level+.21,10.88,.14,.05,.018,"green")
		b(x+.36,1.24,10.89,.035,.32,.06,"silver")
	placard(Vector3(-2.83,2.39,10.95),"DAIRY",1.88,.23,PI,"green")

func _pumps() -> void:
	b(0,4.20,-2,11,.47,6.8,"oxide")
	b(0,4.49,-2,11.19,.14,6.95,"snow")
	for x: float in [-2.02,2.02]:
		b(x,4.64,-4.63,.13,.60,.12,"post")
	enamel_board(Vector3(0,5.46,-4.64),5.45,PI,"esker_fuel_food")
	for xx: float in [-3.7,3.7]:
		b(xx,2.15,-2,.19,4.3,.2,"silver",true)
		b(xx,.12,-2,2.1,.24,1.02,"cream")
		b(xx,1.03,-2,1.07,1.85,.6,"oxide",true)
		b(xx,1.43,-2,1.12,.89,.68,"cream")
		b(xx,1.54,-2.36,.8,.34,.05,"glass")
		label(Vector3(xx,1.55,-2.39),"0.00",.18,PI,Color("#dbe2ca"))
		label(Vector3(xx,1.22,-2.36),"DIESEL",.125,PI,Color("#282b28"))
		beam(Vector3(xx+.48,1.54,-2.1),Vector3(xx+.80,1.17,-2.1),.050,.05,"black")
		beam(Vector3(xx+.80,1.17,-2.1),Vector3(xx+.85,.49,-2.1),.05,.05,"black")
		beam(Vector3(xx+.85,.49,-2.1),Vector3(xx+.75,.32,-2.1),.05,.05,"black")
		beam(Vector3(xx+.75,.32,-2.1),Vector3(xx+.63,.40,-2.1),.05,.05,"black")
		b(xx+.68,.91,-2.07,.09,1.1,.1,"black")
		b(xx,3.88,-2,1.3,.12,.3,"fluoro")
	beam(Vector3(2.4,1.40,-2),Vector3(2.4,.34,-2),.10,.10,"black")
	b(-12.8,2.0,-8.4,.29,4.0,.29,"silver",true)
	# The pole sign faces east and west along Highway 64.
	b(-12.8,5.18,-8.4,.32,2.64,4.72,"oxide")
	for side: float in [-1.0,1.0]:
		sign_face(Vector3(-12.8+side*.17,5.18,-8.4),"FUEL\nOPEN 24 HR",4.72,2.64,side*PI*.5)
	lamp(-6.5,-5,4.1)

# Someone waiting on a refill stands at the decaf end of the counter, off
# the line between the automatic door and Mai's till.
const CUSTOMER := FORECOURT + Vector3(-7.24,.042,8.03)
const THANKS := {
	"rural":"Found the fire number on the second pass. Package got there dry.",
	"student_pull":"I called home. Mom says I ought to send you gas money.",
	"dairy_hand":"Got to the barn before the first milker.",
	"shift_worker":"Made it home. Now they want me back on second.",
	"aide_pull":"My last stop kept the porch light on for me.",
	"baker_pull":"First batch is cooling. I left a bag for you with Mai.",
	"mechanic_pull":"Got that lift running before they opened up.",
	"boiler_pull":"School's got heat again. Just in time for nobody to show up.",
	"relief_pull":"Bought a pair of wipers. Thought I'd change them someplace level.",
	"custodian_pull":"Sidewalk's clear from the bus stop to the doors. Whole day's work."
}

static func returning_driver(parent: Node3D, variant: int) -> Node3D:
	var person := preload("res://scripts/rig_scene.gd").person(parent,false,variant)
	person.name = "ReturningDriver"
	person.position = CUSTOMER
	person.rotation.y = -2.65
	preload("res://scripts/rig_mesh.gd").soft_patch(person,Vector3(0,.012,0),Vector2(1.18,.89))
	var body := StaticBody3D.new()
	body.collision_mask = 0
	person.add_child(body)
	var shape := CollisionShape3D.new()
	var coat := CapsuleShape3D.new()
	coat.height = 1.72
	coat.radius = .34
	shape.shape = coat
	shape.position.y = .86
	body.add_child(shape)
	return person
