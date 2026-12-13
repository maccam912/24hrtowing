extends "res://scripts/county_sites.gd"
## The office hose still serves walk-in orders. The bulk-tank nozzle lets
## Brandt meter a partial fill on the storage side of the yard.
const NOZZLE := Vector3(-10.6,1.23,-79.6)
const REGISTER := Vector3(-56.8,1.10,-73.6)

func assemble(dispenser: bool) -> void:
	_register_desk()
	if dispenser:
		_metered_hose()

func _metered_hose() -> void:
	origin = Vector3(NOZZLE.x,0,NOZZLE.z)
	b(0,.73,0,1.02,1.46,.54,"oxide",true)
	b(0,1.65,0,1.12,.49,.58,"cream")
	b(0,1.69,.31,.80,.22,.04,"dark")
	placard(Vector3(0,1.22,.29),"DIESEL",.90,.23,0,"green")
	label(Vector3(0,1.69,.34),"TOTAL SALE",.095,0,Color("#e4dabf"))
	beam(Vector3(.42,.94,.22),Vector3(.77,.24,.36),.093,.093,"black")
	beam(Vector3(.77,.24,.36),Vector3(1.01,.16,.51),.094,.094,"black")
	beam(Vector3(1.01,.16,.51),Vector3(1.17,.34,.59),.094,.094,"black")
	beam(Vector3(1.17,.34,.59),Vector3(.68,1.16,.32),.088,.088,"black")
	beam(Vector3(.67,1.15,.31),Vector3(.46,1.36,.30),.135,.115,"green")
	beam(Vector3(.46,1.36,.30),Vector3(.37,1.28,.11),.047,.047,"silver")
	beam(Vector3(0,.54,-.26),Vector3(.14,.51,-1.37),.09,.09,"post")
	for side: float in [-1.0,1.0]:
		cyl(side*1.48,.50,.05,.14,1.0,"oxide")
		cyl(side*1.48,.77,.05,.148,.12,"white")

const WEST_LOT := Rect2(-99,-86,38,52)
const WEST_STALLS := 12

static func west_stall(i: int) -> Vector3:
	return Vector3(-93+(i%6)*5.0,0,-80 if i < 6 else -44)

func west_fence(expanded: bool) -> void:
	origin = Vector3.ZERO
	if not expanded:
		fence(Vector3(-61,0,-72),Vector3(-61,0,-57),2.3,true,true)
		return
	var nw := Vector3(WEST_LOT.position.x,0,WEST_LOT.position.y)
	var sw := Vector3(nw.x,0,WEST_LOT.end.y)
	var ne := Vector3(WEST_LOT.end.x,0,nw.z)
	var se := Vector3(ne.x,0,sw.z)
	fence(nw,sw,2.3,true,true)
	fence(nw,ne,2.3,true,true)
	fence(sw,se,2.3,true,true)
	var pavement := Vector3.UP*.025
	draw.quad(nw+pavement,ne+pavement,se+pavement,sw+pavement,"pavement")
	for i in WEST_STALLS:
		var at := west_stall(i)
		var side := -1 if i < 6 else 1
		b(at.x,.12,at.z+side*3.6,2.1,.19,.33,"cream")
		b(at.x-2.45,.037,at.z,.11,.02,7.2,"stripe")
		b(at.x,.8,at.z+side*4.35,.11,1.6,.13,"wood")
		placard(at+Vector3(0,1.5,side*4.35),"W-%02d" % (i+1),1.35,.32,0 if side < 0 else PI,"green")
	for post_z: float in [-72.,-57.]:
		cyl(-61,1.18,post_z,.25,2.36,"oxide",true)
		cyl(-61,1.79,post_z,.26,.26,"white")
	placard(Vector3(-61,2.5,-55),"WEST STORAGE",3.7,.65,PI*.5,"black",true)

func _register_desk() -> void:
	origin = Vector3(REGISTER.x,0,REGISTER.z)
	b(0,.49,0,.84,.98,.53,"green",true)
	b(0,1.03,0,1.18,.12,.74,"wood")
	b(0,1.74,-.32,1.26,.13,.89,"silver")
	b(0,1.82,-.32,1.30,.07,.92,"snow")
	for side: float in [-.48,.48]:
		b(side,1.37,-.28,.055,.7,.055,"post")
	placard(Vector3(0,1.56,-.27),"IMPOUND REGISTER",1.19,.25,0,"green")
	b(0,1.105,.04,.62,.047,.38,"oxide")
	b(-.15,1.138,.04,.277,.035,.34,"cream")
	b(.15,1.138,.04,.277,.035,.34,"cream")
	for row in 4:
		b(.15,1.158,-.08+row*.063,.20,.006,.008,"black")

# Clip the most recent signed release beside the register. The complete
# carbon (including the old windshield tag) stays inside the book.
static func clip_release(parent: Node3D, card: Dictionary) -> Node3D:
	const Kit := preload("res://scripts/rig_mesh.gd")
	var slip := Kit.joint(parent,REGISTER+Vector3(.43,.133,.07),"OwnerRelease")
	slip.rotation = Vector3(-.64,0,-.04)
	var kit := Kit.new(slip)
	kit.box(Vector3.ZERO,Vector3(.26,.35,.012),Color("#edc783"))
	kit.box(Vector3(0,.145,.011),Vector3(.112,.037,.014),Color("#575857"))
	kit.beam(Vector3(0,.145,-.015),Vector3(0,-.052,-.17),.046,.023,Color("#575857"))
	for y: float in [.096,-.042,-.118]:
		kit.box(Vector3(0,y,.008),Vector3(.22,.004,.002),Color("#8b6455"))
	kit.finish()
	Kit.label(slip,"OUT\n%s" % card.plate,Vector3(0,.028,.011),.039,Color("#72281f"),Vector3.ZERO,"plex_mono")
	Kit.label(slip,card.owner,Vector3(0,-.082,.011),.027,Color("#263853"))
	return slip
