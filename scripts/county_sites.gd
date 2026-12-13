extends RefCounted
## County architecture is built in site-local coordinates, then baked in culling cells.
const SignMount = preload("res://scripts/sign_mount.gd")
const SignFaces = preload("res://scripts/county_sign_faces.gd")
const OFFICE_FLOOR := Rect2(-42.0,-42.2,10.0,7.7)
const OFFICE_DOOR := Vector3(-39.55,0,-42.2)
const OFFICE_TUBES := Vector3(-39.3,2.95,-36.4)
const FAX := Vector3(-40.2,1.07,-35.65)
const YARD_EAST_FENCE := -7.4
const FENCED_YARD := Rect2(-61,-86,YARD_EAST_FENCE+61,52)
const YardDrop = preload("res://scripts/yard_drop.gd")
var world
var draw
var origin := Vector3.ZERO
var rng := RandomNumberGenerator.new()

func _init(county, geometry) -> void:
	world = county
	draw = geometry
	rng.seed = 83193

func site(x: float,z: float, ground := 0.0) -> void:
	origin = world.resolve_point(Vector3(x,ground,z))

func p(x: float,y: float,z: float) -> Vector3:
	return origin+Vector3(x,y,z)

func b(x: float,y: float,z: float,w: float,h: float,d: float,mat: String,solid := false) -> void:
	draw.box(p(x,y,z),Vector3(w,h,d),mat,solid)

func footing(x: float, z: float, top: float, width: float, depth: float, mat := "wood", solid := false) -> void:
	var bottom: float = world.surface_point(p(x,0,z)).y-origin.y-.12
	var height := maxf(.12,top-bottom)
	b(x,top-height*.5,z,width,height,depth,mat,solid)

func cyl(x: float,y: float,z: float,w: float,h: float,mat: String,solid := false) -> void:
	draw.add("cylinder",p(x,y,z),Vector3(w,h,w),mat)
	if solid:
		draw.solid_box(p(x,y,z),Vector3(w*.83,h,w*.83))

func beam(a: Vector3,bb: Vector3,w: float,d: float,mat: String) -> void:
	draw.beam(origin+a,origin+bb,w,d,mat)

func label(at: Vector3, words: String, height: float, yaw: float, ink: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var type := Label3D.new()
	type.text = words
	if world.county_font:
		type.font = world.county_font
	type.font_size = 64
	type.pixel_size = height/74.
	type.modulate = ink
	type.outline_size = 0
	type.shaded = false
	type.double_sided = false
	type.horizontal_alignment = align
	type.position = origin+at
	type.rotation.y = yaw
	type.visibility_range_end = minf(155.,45.+height*65.)
	type.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.parent.add_child(type)
	return type

func placard(at: Vector3, words: String, width: float, height: float, yaw: float, panel := "green", both := false) -> void:
	var front := Basis(Vector3.UP,yaw)*Vector3.BACK
	draw.box(origin+at,Vector3(width,height,.095),panel,false,Vector3(0,yaw,0))
	if SignFaces.REGIONS.has(words):
		sign_face(at+front*.053,words,width,height,yaw)
		if both:
			sign_face(at-front*.054,words,width,height,yaw+PI)
		return
	var font_height := minf(height*.82,width/maxi(1,words.length())*1.75)
	label(at+front*.053,words,font_height,yaw,Color("#ece9d5"))
	if both:
		label(at-front*.054,words,font_height,yaw+PI,Color("#ece9d5"))

func sign_face(at: Vector3, words: String, width: float, height: float, yaw: float) -> void:
	var region: Rect2i = SignFaces.REGIONS[words]
	var atlas_size: Vector2 = draw.materials.utility_signs.albedo_texture.get_size()
	var top_left := Vector2(region.position)/atlas_size
	var bottom_right := Vector2(region.end)/atlas_size
	var uv := PackedVector2Array([
		Vector2(top_left.x,bottom_right.y),top_left,
		Vector2(bottom_right.x,top_left.y),bottom_right,
	])
	var center := origin+at
	var across := Vector3.RIGHT.rotated(Vector3.UP,yaw)*width*.5
	var up := Vector3.UP*height*.5
	draw.quad(center-across-up,center-across+up,center+across+up,center+across-up,"utility_signs",uv)

func enamel_board(at: Vector3, width: float, yaw: float, artwork: String, both := false) -> void:
	var angle := Vector3(0,yaw,0)
	var front := Vector3.BACK.rotated(Vector3.UP,yaw)
	var face := Vector3(width,width/3.,1)
	draw.box(origin+at,Vector3(width,face.y,.12),"dark",false,angle)
	draw.add("quad",origin+at+front*.066,face,artwork,angle)
	if both:
		draw.add("quad",origin+at-front*.066,face,artwork,Vector3(0,yaw+PI,0))

func lamp(x: float,z: float, height := 6.0, actual := true, street_fixture := false) -> void:
	var previous_origin := origin
	origin.y = world.surface_point(p(x,0,z)).y
	world.lamp_locations.sodium.append(p(x+.88,height-.07,z))
	cyl(x,height*.5,z,.18,height,"wood",true)
	beam(Vector3(x,height-.2,z),Vector3(x+.85,height+.08,z),.09,.09,"post")
	b(x+.88,height+.06,z,.9,.18,.46,"dark")
	var bulb_draw = draw
	var luminous: Node3D
	if street_fixture:
		luminous = Node3D.new()
		luminous.name = "MainStreetLight"
		draw.parent.add_child(luminous)
		luminous.position = p(x+.88,height-.07,z)
		luminous.add_to_group("esker_street_lamps")
		bulb_draw = world.Batch.new(luminous,world.materials)
	var center := Vector3.ZERO if street_fixture else p(x+.88,height-.07,z)
	bulb_draw.box(center,Vector3(.64,.13,.36),"lamp")
	for yaw: float in [0.,PI*.5]:
		bulb_draw.add("quad",center,Vector3(6.0,6.0,1),"sodium",Vector3(0,yaw,0))
	if street_fixture: bulb_draw.finish()
	if actual:
		var light := OmniLight3D.new()
		light.position=p(x+.88,height-.35,z)
		light.light_color=Color("#ffa65c")
		light.light_energy=3.6
		light.omni_range=height*2.6
		light.omni_attenuation=.88
		light.distance_fade_enabled=true
		light.distance_fade_begin=43
		light.distance_fade_length=18
		if street_fixture:
			light.position = Vector3.DOWN*.28
			luminous.add_child(light)
		else:
			draw.parent.add_child(light)
	origin = previous_origin

func street_sign(x: float,z: float, first: String, second: String) -> void:
	site(x,z,world.ground_height(x,world.resolve_point(Vector3(0,0,z)).z))
	cyl(0,1.8,0,.12,3.6,"post",true)
	var mount := SignMount.new()
	mount.county = world
	mount.position = origin + Vector3.UP * 3.10
	draw.parent.add_child(mount)
	# Bake each pair of blades and both faces of its lettering onto the mount.
	var plates = get_script().new(world, world.Batch.new(mount, world.materials))
	plates.placard(Vector3.UP * .27,first,3.4,.52,0.0,"green",true)
	plates.placard(Vector3.DOWN * .28,second,3.4,.52,PI*.5,"green",true)
	plates.draw.finish()

func address(x: float,z:float, text: String, yaw: float) -> void:
	site(x,z,world.ground_height(x,world.resolve_point(Vector3(0,0,z)).z))
	b(0,.69,0,.11,1.38,.13,"wood",true)
	placard(Vector3(0,1.3,0),text,1.24,.43,yaw,"green",true)

func roof(x: float,y: float,z: float,w: float,h: float,d: float,mat := "snow") -> void:
	# Close the underside of the eaves where the gable projects beyond its walls.
	b(x,y,z,w,.12,d,"wood")
	for s: float in [-1.,1.]:
		var angle := -s*atan2(h,w*.5)
		draw.box(p(x+s*w*.25,y+h*.5,z),Vector3(Vector2(w*.5,h).length()+.25,.22,d+.48),mat,false,Vector3(0,0,angle))
	# Gable end triangles are filled with siding behind the eaves.
	for s: float in [-1.,1.]:
		var face := z+s*d*.5
		draw.quad(p(x-w*.5,y,face),p(x,y+h,face),p(x+w*.5,y,face),p(x,y+.01,face),"silver")

func window(at: Vector3,w: float,h: float,yaw := 0.,lit := true) -> void:
	var basis := Basis(Vector3.UP,yaw)
	var front := basis*Vector3.BACK
	draw.box(origin+at,Vector3(w+.14,h+.15,.08),"cream",false,Vector3(0,yaw,0))
	draw.box(origin+at+front*.05,Vector3(w,h,.065),"window" if lit else "glass",false,Vector3(0,yaw,0))
	draw.box(origin+at+front*.095,Vector3(.055,h,.04),"dark",false,Vector3(0,yaw,0))
	draw.box(origin+at+front*.095,Vector3(w,.055,.04),"dark",false,Vector3(0,yaw,0))

## Set a level sill above the snow and run the exposed concrete down into the slope.
func building_site(x: float, z: float, width: float, depth: float) -> void:
	site(x,z)
	var high := -INF
	var low := INF
	for dx: float in [-.5,0,.5]:
		for dz: float in [-.5,0,.5]:
			var ground: float = world.surface_point(p(dx*width,0,dz*depth)).y
			high = maxf(ground,high)
			low = minf(ground,low)
	origin.y = high + .10
	var thickness := origin.y - low + .18
	b(0,-thickness*.5,0,width+.08,thickness,depth+.08,"slush",true)

func house(x: float,z: float) -> void:
	building_site(x,z,8.5,10)
	b(0,2.1,0,8.5,4.2,10,"cream",true)
	roof(0,4.2,0,9.3,2.7,10.7)
	b(-2.6,6.0,-2.0,.8,3.0,.78,"brick")
	b(1.0,1.2,5.1,1.14,2.4,.14,"green")
	b(1.4,1.06,5.20,.12,.09,.06,"brass")
	var porch_bottom: float = world.surface_point(p(.8,0,6.55)).y-origin.y-.15
	b(.8,(.22+porch_bottom)*.5,5.8,3.8,.22-porch_bottom,1.55,"wood")
	for xx: float in [-2.4,2.9]:
		window(Vector3(xx,2.0,5.05),1.5,1.45,0,xx<0)
	for zz: float in [-2.8,1.8]:
		window(Vector3(-4.28,2.05,zz),1.5,1.43,-PI*.5,true)
	lamp(-7,5,5.2)

func barn(x: float,z: float, large: bool) -> void:
	var w := 15. if large else 10.
	var d := 36. if large else 18.
	building_site(x,z,w,d)
	b(0,3.35,0,w,6.7,d,"siding",true)
	# Two pitches per side give the old dairy barn its gambrel silhouette.
	var break_x := w*.33
	var bottom := 6.65
	var break_h := 9.5
	var ridge := 10.85
	for s: float in [-1.,1.]:
		for shape: Array in [[w*.5,bottom,break_x,break_h],[break_x,break_h,0.,ridge]]:
			var a := Vector3(float(shape[0])*s,shape[1],0)
			var bb := Vector3(float(shape[2])*s,shape[3],0)
			draw.box(origin+(a+bb)*.5,Vector3((bb-a).length()+.27,.24,d+.62),"snow",false,Vector3(0,0,atan2(bb.y-a.y,bb.x-a.x)))
	for side: float in [-1.,1.]:
		var zz := side*d*.5
		draw.quad(p(-w*.5,bottom,zz),p(-break_x,break_h,zz),p(break_x,break_h,zz),p(w*.5,bottom,zz),"siding")
		draw.quad(p(-break_x,break_h,zz),p(0,ridge,zz),p(break_x,break_h,zz),p(0,break_h,zz),"siding")
		b(0,2.4,zz+side*.07,4.4,4.8,.16,"cream")
		b(0,2.3,zz+side*.17,4.15,4.6,.15,"oxide")
		for flip: float in [-1.,1.]:
			beam(Vector3(-2,2.3+flip*2.15,zz+side*.28),Vector3(2,2.3-flip*2.15,zz+side*.28),.12,.12,"cream")
	for i in range(-2,3):
		window(Vector3(-w*.5-.04,3.4,d*.15*i),1.7,1.,-PI*.5,large)
	lamp(-w*.5-1,-d*.5-2,6.6)
	origin = world.surface_point(p(w*.5+4.,0,d*.2))
	# The round footing extends beneath the lowest edge of the tank.
	cyl(0,-.43,0,5.66,1.06,"slush",true)
	cyl(0,6.88,0,5.4,13.6,"silver",true)
	draw.add("cone",p(0,14.53,0),Vector3(5.7,1.9,5.7),"snow")
	for i in 7:
		cyl(0,i*1.84+.68,0,5.48,.10,"dark")
	b(-2.7,7.08,0,.22,14,.25,"silver")

func fence(a: Vector3, end: Vector3, height: float, mesh_fence := true, solid := false, timber_rails := false) -> void:
	# Keep each uninterrupted run with the scenery that owns it, so changing
	# the west lot swaps both the visible fence and the driving-guide geometry.
	var runs: Array = draw.parent.get_meta(&"guide_fences", [])
	runs.append(Vector4(origin.x+a.x, origin.z+a.z, origin.x+end.x, origin.z+end.z))
	draw.parent.set_meta(&"guide_fences", runs)
	var length := a.distance_to(end)
	var bays := ceili(length/(4.3 if mesh_fence else 7.9))
	var previous := Vector3.ZERO
	var up := Vector3.UP*height
	var post_width := .18 if timber_rails else .11
	for i in bays+1:
		var foot: Vector3 = world.surface_point(origin + a.lerp(end,float(i)/bays))
		draw.box(foot+up*.49,Vector3(post_width,height*1.10,post_width),"post" if mesh_fence else "wood")
		if i > 0:
			if timber_rails:
				draw.beam(previous+up,foot+up,.18,.08,"wood")
				draw.beam(previous+up*.45,foot+up*.45,.15,.08,"wood")
			else:
				draw.beam(previous+up,foot+up,.06,.06,"post")
			if mesh_fence:
				var left := length*(i-1)/bays
				var right := length*i/bays
				draw.quad(previous,previous+up,foot+up,foot,"wire",PackedVector2Array([Vector2(left,0),Vector2(left,height),Vector2(right,height),Vector2(right,0)]))
			elif not timber_rails:
				draw.beam(previous+Vector3.UP*.5,foot+Vector3.UP*.5,.035,.035,"post")
			if solid:
				var span := foot-previous
				var tilt := atan2(span.y,Vector2(span.x,span.z).length())
				draw.solid_box((previous+foot+up)*.5,Vector3(span.length(),height,.14),Vector3(0,-atan2(span.z,span.x),tilt))
		previous = foot

func yard() -> void:
	site(0,0)
	for edge: Array in [
		[Vector3(-61,0,-86),Vector3(YARD_EAST_FENCE,0,-86)], [Vector3(-61,0,-86),Vector3(-61,0,-72)],
		[Vector3(-61,0,-57),Vector3(-61,0,-34)],
		[Vector3(-61,0,-34),Vector3(YARD_EAST_FENCE,0,-34)], [Vector3(YARD_EAST_FENCE,0,-86),Vector3(YARD_EAST_FENCE,0,-74)],
		[Vector3(YARD_EAST_FENCE,0,-52),Vector3(YARD_EAST_FENCE,0,-34)]
	]:
		fence(edge[0],edge[1],2.3,true,true)
	for xx: float in [-58.,-21.]:
		lamp(xx,-84,6.)
	lamp(YARD_EAST_FENCE-1.3,-52.5,5.7)
	# Plow windrows stack against the fence, leaving the gate and storage stalls clear.
	for i in 18:
		var xx := -59.+i*2.86
		var span := rng.randf_range(4.1,7.)
		draw.add("mound",p(xx,.06,-85.4+rng.randf_range(-.2,.3)),Vector3(span,rng.randf_range(.8,1.8),2.9),"snow",Vector3(0,rng.randf_range(-.1,.1),0))
	for i in [0,1,5]:
		draw.add("mound",p(-60.2,.04,-78.+i*5.4),Vector3(2.2,rng.randf_range(.7,1.48),7.8),"snow")
	for zz: float in [-77.,-82.,-50.4,-42.5]:
		draw.add("mound",p(YARD_EAST_FENCE-.9,.07,zz),Vector3(2.1,1.38,6.5),"snow")
	# Heated shop and evidence bay. The north and east sides of the bay are open.
	b(-51.0,4.9,-44.8,18,.42,13,"silver")
	b(-51.0,5.19,-44.8,18.4,.22,13.4,"snow")
	b(-59.6,2.4,-45.1,.45,4.8,12.8,"silver",true)
	b(-51.0,2.4,-38.6,17.7,4.8,.44,"silver",true)
	for xx: float in [-59.4,-42.4]:
		for zz: float in [-50.8,-38.8]:
			b(xx,2.47,zz,.23,4.94,.23,"oxide",true)
	b(-50.8,4.7,-50.9,17.55,.52,.24,"oxide")
	b(-50.6,4.44,-46.8,7.0,.13,.32,"fluoro")
	placard(Vector3(-50.7,5.42,-51.5),YardDrop.EVIDENCE.sign,7.4,.92,PI,"black")
	placard(Vector3(-41.75,5.42,-44.8),YardDrop.EVIDENCE.sign,6.8,.92,PI*.5,"black")
	for x: float in [-57.15,-54.05]:
		footing(x,-85,2.02,.13,.16,"post")
	placard(Vector3(-55.6,1.83,-84.9),"STORAGE",4.2,.67,0,"dark")
	yard_office()
	# Shop equipment sits just inside the fence outside the drop and parking lanes.
	for i in 5:
		var cx := -11.3-i*.77
		b(cx,.28,-36.4,.42,.55,.42,"wood")
		draw.add("cylinder",p(cx,.83,-36.4),Vector3(1.12,.43,1.12),"black",Vector3(0,0,PI*.5))
		draw.add("cylinder",p(cx,.83,-36.4),Vector3(.66,.46,.66),"post",Vector3(0,0,PI*.5))
		draw.add("cylinder",p(cx,.83,-36.4),Vector3(.27,.48,.27),"dark",Vector3(0,0,PI*.5))
	b(-13.5,.49,-81.5,.36,.85,.60,"wood")
	b(-11.8,.49,-81.5,.36,.85,.60,"wood")
	draw.add("cylinder",p(-12.7,1.04,-81.5),Vector3(1.28,2.64,1.28),"cream",Vector3(0,0,PI*.5))
	draw.solid_box(p(-12.7,1.02,-81.5),Vector3(3.06,1.28,1.20))
	for xx:float in [-14.02,-11.38]:
		draw.add("mound",p(xx,1.04,-81.5),Vector3(.52,1.27,1.27),"cream")
	b(-12.0,1.73,-81.5,.38,.18,.33,"oxide")
	# Weathered porcelain yard sign, backs visible from either approach.
	for zz: float in [-52.,-47.0]:
		b(YARD_EAST_FENCE-.35,2.12,zz,.18,4.24,.18,"wood",true)
	var sign_at := p(YARD_EAST_FENCE-.35,3.8,-49.5)
	draw.box(sign_at,Vector3(6.5,2.17,.17),"oxide",true,Vector3(0,PI*.5,0))
	for direction: float in [-1.,1.]:
		draw.add("quad",sign_at+Vector3.RIGHT*.093*direction,Vector3(6.5,2.17,1),"sign",Vector3(0,PI*.5*direction,0))
	# Yard air compressor and a stack of salt-stained tires near the office.
	cyl(-31.1,.82,-37,.97,1.64,"oxide",true)
	for j in 3:
		cyl(-30,.22+j*.31,-36.6,.89,.29,"black")

static func inside_office(point: Vector3) -> bool:
	return point.y >= -.3 and point.y < 3.16 and OFFICE_FLOOR.has_point(Vector2(point.x,point.z))

func yard_office() -> void:
	# The level floor and open personnel door face the path from the bay latch.
	var floor_center := OFFICE_FLOOR.get_center()
	b(floor_center.x,.025,floor_center.y,OFFICE_FLOOR.size.x,.05,OFFICE_FLOOR.size.y,"wood")
	b(floor_center.x,3.26,floor_center.y,10.45,.19,8.16,"cream",true)
	b(floor_center.x,3.43,floor_center.y,10.55,.20,8.25,"snow")
	for x: float in [OFFICE_FLOOR.position.x, OFFICE_FLOOR.end.x]:
		b(x,1.58,floor_center.y,.19,3.16,7.7,"silver",true)
	b(floor_center.x,1.58,OFFICE_FLOOR.end.y,10.0,3.16,.18,"cream",true)
	b(floor_center.x,1.18,OFFICE_FLOOR.end.y-.10,9.85,.14,.04,"green")
	b(-41.38,1.58,OFFICE_DOOR.z,1.24,3.16,.20,"silver",true)
	b(-35.18,.52,OFFICE_DOOR.z,6.36,1.04,.20,"green",true)
	b(-35.18,2.76,OFFICE_DOOR.z,6.36,.80,.20,"silver",true)
	b(-35.18,1.70,OFFICE_DOOR.z,6.36,1.32,.08,"shop_glass",true)
	for x: float in [-38.36,-36.25,-34.13,-32.0]:
		b(x,1.70,OFFICE_DOOR.z,.10,1.37,.22,"cream")
	b(OFFICE_DOOR.x,2.89,OFFICE_DOOR.z,2.42,.58,.22,"silver",true)
	# The door is clipped open against the left jamb during the shift.
	b(-40.77,1.28,-41.58,.10,2.54,1.20,"green",true)
	b(-40.68,1.02,-41.10,.10,.07,.22,"brass")
	b(OFFICE_DOOR.x,.057,-41.38,2.14,.05,1.49,"dark")
	placard(Vector3(-39.4,2.91,-42.34),"OFFICE  /  FAX",3.70,.52,PI,"black")
	placard(Vector3(-35.16,2.84,-42.34),"PARTS  •  DIESEL",4.12,.51,PI,"green")
	# Throw light across the sign and threshold facing the storage row.
	b(-39.4,3.27,-42.64,1.15,.12,.38,"dark")
	b(-39.4,3.19,-42.73,1.08,.08,.22,"fluoro")
	var entry_light := OmniLight3D.new()
	entry_light.position = p(-39.4,3.04,-43.0)
	entry_light.light_color = Color("#ffedd2")
	entry_light.light_energy = 2.1
	entry_light.omni_range = 7.5
	entry_light.distance_fade_enabled = true
	entry_light.distance_fade_begin = 43.0
	entry_light.distance_fade_length = 10.0
	draw.parent.add_child(entry_light)
	b(OFFICE_TUBES.x,OFFICE_TUBES.y+.10,OFFICE_TUBES.z,1.85,.13,.35,"silver")
	for z: float in [-.083,.083]:
		b(OFFICE_TUBES.x,OFFICE_TUBES.y,OFFICE_TUBES.z+z,1.73,.052,.054,"fluoro")
	var light := OmniLight3D.new()
	light.position = OFFICE_TUBES+Vector3.DOWN*.36
	light.light_color = Color("#ffedd2")
	light.light_energy = 1.7
	light.omni_attenuation = .94
	light.omni_range = 8.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26
	light.distance_fade_length = 12
	draw.parent.add_child(light)
	b(-40.23,.47,-35.48,2.01,.92,1.03,"green",true)
	b(-40.23,.96,-35.52,2.17,.11,1.13,"wood")
	b(FAX.x,1.13,FAX.z,.83,.24,.53,"cream")
	b(FAX.x,1.31,FAX.z+.18,.59,.28,.06,"white")
	b(FAX.x,1.25,FAX.z-.04,.53,.025,.06,"black")
	b(FAX.x+.04,1.045,FAX.z-.36,.36,.02,.30,"white")
	b(FAX.x-.29,1.28,FAX.z,.10,.07,.36,"dark")
	for z: float in [-.16,.16]:
		b(FAX.x-.29,1.29,FAX.z+z,.15,.10,.12,"black")
	b(FAX.x+.13,1.264,FAX.z+.055,.20,.032,.08,"green")
	for row in 3:
		for col in 3:
			b(FAX.x-.08+col*.07,1.26,FAX.z-.09-row*.044,.05,.021,.029,"dark")
	placard(Vector3(-40.2,1.85,-34.65),"DISPATCH FAX",1.61,.30,PI,"green")
	# Labeled drawers and the parts catalog share the wall with the fax.
	b(-37.96,.80,-35.02,.84,1.6,.71,"green",true)
	for i in 3:
		var y := .33+i*.46
		b(-37.96,y,-35.40,.73,.41,.06,"post")
		b(-37.96,y+.05,-35.445,.20,.045,.045,"dark")
	b(-39.48,1.04,-35.73,.31,.045,.43,"oxide")
	b(-39.48,1.07,-35.70,.23,.006,.21,"cream")
	# A separate hose cabinet stays outside the office.
	b(-32.73,.70,-42.53,.82,1.40,.42,"oxide",true)
	b(-32.73,1.11,-42.76,.63,.33,.05,"cream")
	beam(Vector3(-32.27,.96,-42.58),Vector3(-32.11,.31,-42.80),.08,.08,"black")
	beam(Vector3(-32.11,.31,-42.80),Vector3(-32.45,.98,-42.79),.08,.08,"black")

func storage_pad() -> void:
	site(YardDrop.STORAGE.center.x, YardDrop.STORAGE.center.z)
	var sign_at := Vector3(0, 2.35, -7.8)
	var yaw := 1.08 # Face the open gate on County K.
	var basis := Basis(Vector3.UP, yaw)
	for side: float in [-1.0, 1.0]:
		var leg := sign_at + basis.x * side * 1.75
		b(leg.x, 1.15, leg.z, .14, 2.3, .14, "post", true)
	enamel_board(sign_at,5.4,yaw,"brandt_impound",true)

func drop_guide() -> void:
	# Light the assigned bay and leave both ends open for the wrecker.
	for z: float in [-YardDrop.HALF_SIZE.y, YardDrop.HALF_SIZE.y]:
		for x: float in [-7.2, -3.6, 0.0, 3.6, 7.2]:
			b(x, .035, z, 2.85, .04, .30, "safety_yellow")
		for x: float in [-YardDrop.HALF_SIZE.x, YardDrop.HALF_SIZE.x]:
			b(x, .075, z, .74, .15, .74, "black")
			cyl(x, .81, z, .29, 1.52, "safety_yellow")
			for h: float in [.54, 1.06]:
				cyl(x, h, z, .31, .24, "black")
			cyl(x, 1.61, z, .48, .15, "dark")
			cyl(x, 1.85, z, .43, .38, "amber_lens")
			for yaw: float in [0.0, PI * .5]:
				draw.add("quad", p(x, 1.86, z), Vector3(3.5, 3.5, 1), "sodium", Vector3(0, yaw, 0))
	# Two broad pavement chevrons lead inward from the gate.
	for x: float in [13.3, 9.5]:
		for z: float in [-1.0, 1.0]:
			beam(Vector3(x + 1.0, .065, z * 1.5), Vector3(x - .6, .065, 0), .045, .38, "safety_yellow")

func esker() -> void:
	# Paired bell towers of St. Hedwig's read before its sign.
	site(22,80)
	b(0,3.8,4.,12.6,7.6,18,"cream",true)
	roof(0,7.6,4,13.2,4.8,18.4)
	for xx: float in [-5.0,5.0]:
		b(xx,5.40,-5,3.45,10.8,3.45,"brick",true)
		b(xx,10.52,-5,3.79,.34,3.79,"cream")
		b(xx,11.9,-5,2.85,2.8,2.85,"cream")
		b(xx,11.94,-6.46,1.66,1.86,.1,"dark")
		draw.add("cone",p(xx,16.8,-5),Vector3(4.1,7.4,4.1),"dark")
		b(xx,20.8,-5,.09,1.4,.09,"post")
		b(xx,21.1,-5,.82,.095,.09,"post")
	b(0,1.6,-5.1,2.55,3.2,.18,"oxide")
	for zz: float in [-2,2,6,10]:
		window(Vector3(-6.36,4.36,zz),1.1,2.85,-PI*.5,true)
	lamp(-6,-10,4.4)
	for z: float in [-9.25,-6.75]:
		footing(-8,z,1.82,.13,.13)
	placard(Vector3(-8,1.7,-8),"ST. HEDWIG",3.55,.61,-PI*.5,"dark",true)
	site(37,-23)
	b(0,3.2,0,15,6.4,13,"siding",true)
	roof(0,6.4,0,15.2,3,13.2)
	# Low delivery canopy on the Main Street side of the gable. Its flat,
	# snow-topped roof can actually support the car seen here after a landing.
	b(0,4.50,9.40,11.0,.34,6.2,"silver",true)
	b(0,4.71,9.40,11.12,.08,6.26,"snow")
	for xx: float in [-4.96,4.96]:
		b(xx,2.18,12.04,.20,4.36,.21,"oxide",true)
		beam(Vector3(xx,3.2,12.04),Vector3(xx,4.33,10.70),.12,.14,"post")
	preload("res://scripts/coop_roof.gd").furnish(self)
	placard(Vector3(-7.56,4.5,0),"ESKER CO-OP",9.2,1.28,-PI*.5,"oxide")
	for xx:float in [11.5,17.4]:
		cyl(xx,6.4,-1,5.5,12.8,"silver",true)
		draw.add("cone",p(xx,13.9,-1),Vector3(5.8,2.3,5.8),"silver")
	lamp(-8,6,5.1)
	# Esker water tower on crossed legs.
	site(44,-68)
	for x:float in [-3.1,3.1]:
		for z:float in [-3.1,3.1]:
			beam(Vector3(x,0,z),Vector3(x*.69,37,z*.69),.27,.28,"post")
			draw.solid_box(p(x*.980,2.25,z*.980),Vector3(.29,4.50,.30))
		beam(Vector3(x,2,-3.1),Vector3(x*.83,10,2.65),.12,.12,"post")
		beam(Vector3(x,2,3.1),Vector3(x*.83,10,-2.65),.12,.12,"post")
	cyl(0,38.1,0,8.7,5.0,"silver")
	draw.add("cone",p(0,41.15,0),Vector3(9.5,1.9,9.5),"snow")
	label(Vector3(-4.4,38.3,0),"ESKER",1.07,-PI*.5,Color("#eadac7"))
	# The ladder stands outside the legs so a person can reach it from the yard.
	for side: float in [-.39,.39]:
		beam(Vector3(4.7,0,2.1+side),Vector3(4.7,36.6,2.1+side),.10,.10,"post")
	for rung in 91:
		beam(Vector3(4.7,.32+rung*.39,1.68),Vector3(4.7,.32+rung*.39,2.52),.065,.08,"silver")
	for level: float in [12.,23.,34.]:
		for side: float in [-1.,1.]:
			beam(Vector3(2.55*side,level,-2.55),Vector3(-2.55*side,level+8,-2.55),.14,.14,"post")
			beam(Vector3(2.55,level,-2.55*side),Vector3(2.55,level+8,2.55*side),.14,.14,"post")
	# The east service landing clears the tank and has a ladder opening.
	b(4.45,35.4,2.10,2.45,.16,2.52,"silver")
	for z: float in [.89,3.31]:
		for x: float in [3.34,5.56]:
			b(x,36.04,z,.063,1.12,.063,"post")
		for y: float in [35.96,36.58]:
			beam(Vector3(3.31,y,z),Vector3(5.60,y,z),.058,.060,"post")
	for z: float in [1.34,2.85]:
		b(5.56,36.04,z,.063,1.12,.063,"post")
		var end := .89 if z < 2.0 else 3.31
		beam(Vector3(5.56,36.58,z),Vector3(5.56,36.58,end),.058,.060,"post")
	# Glasses and a pencilled bearing sit together on a shelf by the tank.
	b(4.40,36.66,1.60,.62,.07,.49,"wood")
	for z: float in [1.53,1.65]:
		draw.add("cylinder",p(4.40,36.75,z),Vector3(.109,.22,.109),"black",Vector3(0,0,PI*.5))
	b(4.42,36.75,1.59,.075,.06,.13,"dark")
	placard(Vector3(4.44,36.96,1.59),"LINDQUIST   SE",.79,.20,PI*.5,"green")
	footing(4.47,.92,2.32,.08,.08,"post")
	placard(Vector3(4.53,2.18,.92),"TANK LADDER",1.3,.38,PI*.5,"green")
	site(-30,14)
	b(0,2.35,7,11.5,4.7,9,"oxide",true)
	b(0,4.85,7,12,.30,9.5,"snow")
	enamel_board(Vector3(0,3.74,2.36),5.50,PI,"esker_tap")
	for xx:float in [-3.4,3.4]:
		window(Vector3(xx,2.0,2.44),2.1,1.3,PI,false)
	b(0,1.35,2.42,1.5,2.70,.16,"dark")
	for xx:float in [-134.,-98.,62.,105.]:
		house(xx, 32 if xx<0 else -50)
	site(0,0)
	# The co-op lamp stands behind the westbound delivery pocket.
	for at: Vector2 in [Vector2(-118,7.4),Vector2(-38,7.4),Vector2(22,-14.2),Vector2(94,-7.4)]:
		lamp(at.x,at.y,6.3,true,true)

func river_and_seat() -> void:
	site(0,0)
	for side: float in [-1.,1.]:
		b(-475,1.15,side*6.15,61,.26,.28,"post")
		b(-475,.67,side*6.15,61,.12,.20,"post")
		for xx in range(-504,-442,5):
			b(xx,.66,side*6.15,.19,1.34,.24,"post",true)
		b(-475,.29,side*6.15,61,.58,.4,"slush",true)
	site(-539,-13)
	for zz:float in [-5.5,5.5]:
		footing(0,zz,5.7,.28,.28,"wood",true)
	placard(Vector3(0,4.8,0),"TAMARACK RIVER",12.3,1.68,PI*.5,"green",true)
	site(-580,27)
	b(0,2.7,0,17,5.4,10,"silver",true)
	roof(0,5.4,0,17.4,2.3,10.3)
	placard(Vector3(0,3.7,-5.1),"RIVER LANES  /  TRUCK STOP",14.9,1.1,PI,"black")
	lamp(-6,-7,7.1)
	site(-472,-99)
	b(0,-.44,0,51,5.48,6.4,"slush",true)
	for i in range(-18,20,6):
		b(i,.02,0,1.05,6.36,7.8,"silver")
	b(-17,4.59,0,8,4.62,5.8,"brick")
	roof(-17,6.9,0,8.3,1.7,6.1)
	window(Vector3(-18.7,4.65,-2.94),1.45,1.12,PI,false)
	window(Vector3(-15.5,4.65,-2.94),1.45,1.12,PI)
	b(-12.96,3.52,.6,.12,2.42,1.16,"dark")
	# The winch works off the east landing above the dam.
	site(-445,-134)
	placard(Vector3(1.7,1.68,0),"FLOWAGE LANDING",3.25,.51,PI*.5,"green",true)
	b(1.7,.77,0,.14,1.54,.14,"wood")
	for zz: float in [-5.3,6.2]:
		b(-1.1,.70,zz,.13,1.40,.13,"oxide")
		b(-1.1,1.25,zz,.145,.21,.145,"white")
	site(-443,-6)
	placard(Vector3(0,2.18,0),"RIVER RD",2.85,.43,0,"green",true)
	placard(Vector3(0,1.6,0),"DAM LANDING ↑",3.1,.53,0,"green",true)
	footing(0,0,2.30,.15,.15)
	site(889,-25)
	b(0,4.7,0,30,9.4,13,"brick",true)
	for x:float in [-11.,-7.,-3.,1.,5.,9.]:
		window(Vector3(x,3.4,6.6),1.65,1.9)
		window(Vector3(x,7.05,6.6),1.65,1.9)
	for x:float in [-9.,-3.,3.,9.]:
		window(Vector3(x,3.4,-6.6),1.65,1.9,PI,false)
		window(Vector3(x,7.05,-6.6),1.65,1.9,PI,x == -3.)
	for z:float in [-3.,3.]:
		window(Vector3(-15.1,3.4,z),1.65,1.9,-PI*.5,false)
		window(Vector3(-15.1,7.05,z),1.65,1.9,-PI*.5,z > 0.)
		window(Vector3(15.1,3.4,z),1.65,1.9,PI*.5,false)
	b(-11.5,1.35,-6.58,1.6,2.7,.16,"dark")
	b(0,.35,-6.9,30.6,.7,.9,"snow")
	b(-15.4,.35,0,.9,.7,13.6,"snow")
	b(0,9.7,0,30.5,.55,13.6,"snow")
	placard(Vector3(0,5.5,6.7),"TAMARACK COUNTY",15,1.15,0,"black")
	lamp(-12,9,6.3)
	# The county seal faces drivers coming east from Esker.
	site(901,-12,world.ground_height(901,-12))
	var yaw := -.82
	for side: float in [-1.,1.]:
		var leg := Vector3(side*1.72,0,0).rotated(Vector3.UP,yaw)
		footing(leg.x,leg.z,2.22,.17,.17,"post",true)
	enamel_board(Vector3(0,2.07,0),4.85,yaw,"tamarack_offices",true)
	site(905,44)
	for i in 3:
		var a := Vector3(cos(i*TAU/3.)*3.5,0,sin(i*TAU/3.)*3.5)
		beam(a,Vector3.UP*61,.23,.23,"oxide")
		beam(a*3.8,Vector3.UP*39,.045,.045,"post")
	for y in range(5,57,4):
		var width := 5.8*(1.-float(y)/61.)
		for i in 3:
			var ray := Vector3(cos(i*TAU/3.),0,sin(i*TAU/3.))
			var other := Vector3(cos((i+1)*TAU/3.),0,sin((i+1)*TAU/3.))
			beam(ray*width*.5+Vector3.UP*y,other*width*.47+Vector3.UP*(y+3.3),.09,.09,"post")
	cyl(0,61,0,1.2,.9,"red")

func spruce_at(x: float, z: float) -> void:
	# Leave the surveyor's foot trail, the driveway and the new road passable.
	if z >= -489 and z <= -408 and absf(x-lerpf(318.5,331.0,clampf((-413.0-z)/70.0,0,1))) < 2.6:
		return
	if Rect2(405,286,120,104).has_point(Vector2(x,z)):
		# Leave the milk lane, farmhouse doorway and south stubble field clear.
		if Rect2(420,314,37,25).has_point(Vector2(x,z)) or Rect2(406,336,62,48).has_point(Vector2(x,z)) or world.road_distance(x,world.resolve_point(Vector3(0,0,z)).z)<9.5:
			return
	var real_z: float = world.resolve_point(Vector3(0,0,z)).z
	# Keep the water-tower sightline open onto the Lindquist fence and Hoffmann lane.
	if Geometry2D.get_closest_point_to_segment(Vector2(x,real_z),Vector2(290,195),Vector2(436,354)).distance_to(Vector2(x,real_z)) < 18.0:
		return
	origin = world.surface_point(Vector3(x,0,real_z))
	var height := rng.randf_range(5.3,15.3)
	var yaw := rng.randf_range(-PI,PI)
	if z < -395 and z > (world.CaseSites.ALDER_END-8 if world.alder_open else -484.0):
		if absf(x-world.CaseSites.ALDER_X) < 10 or world.CaseSites.HOUSE_YARD.grow(2).has_point(Vector2(x,z)):
			return
	if world.Town.APRON.grow(10).has_point(Vector2(x,z)) or world.Town.CHEESE_YARD.grow(3).has_point(Vector2(x,z)) or world.Town.ZION_YARD.grow(1).has_point(Vector2(x,z)):
		return
	draw.spruce(origin, height, yaw)
	var trunk := clampf(height*.038,.25,.55)
	draw.solid_box(p(0,1.5,0),Vector3(trunk,3.,trunk))

func grove_at(x: float,z: float,number: int,radius: float) -> void:
	for i in number:
		var xx := x+rng.randf_range(-radius,radius)
		var zz := z+rng.randf_range(-radius,radius)
		var real_z: float = world.resolve_point(Vector3(0,0,zz)).z
		# Draw from the original forest first so opening the new spur only clears its corridor.
		var road_distance: float = world.road_distance(xx,real_z,false)
		if road_distance < 15 or Rect2(-142,-98,200,199).has_point(Vector2(xx,zz)):
			continue
		spruce_at(xx,zz)

func shelterbelts() -> void:
	# Loose rows along the backs of the yard and fields give the gusts a
	# silhouette near the driver, with gaps at the gates, turnouts and job sites.
	for run: Array in [
		[-110,-98,-107,-35],[-59,-102,-10,-102],[19,-124,19,-64],
		[-32,116,-35,174],[23,135,30,202],[-29,216,-20,286],
		[50,378,114,371],[151,420,202,422],[422,167,431,218],
		[378,246,373,304],[418,506,427,552],[23,526,21,609],
		[-408,-24,-348,-17],[-407,25,-366,34],[-273,-22,-194,-17],
		[-588,154,-588,222],[124,18,188,24],[514,-22,588,-19],
		[-20,-350,-25,-293],[75,-382,139,-375],[270,-431,338,-436],
		[308,-378,365,-383],[768,706,777,767],[154,779,227,777]
	]:
		var start := Vector2(run[0],run[1])
		var end := Vector2(run[2],run[3])
		var steps := ceili(start.distance_to(end)/5.5)
		for i in steps:
			var at := start.lerp(end, float(i)/steps)
			at += Vector2(rng.randf_range(-3.7,3.7),rng.randf_range(-3.7,3.7))
			spruce_at(at.x,at.y)

func rural_grid() -> void:
	house(431,246)
	barn(465,262,false)
	house(132,431)
	barn(93,435,true)
	barn(74,462,false)
	site(98,420)
	placard(Vector3(0,2.5,0),"BRZEZINSKI DAIRY",7,.94,PI,"oxide",true)
	for xx:float in [-2.9,2.9]:
		b(xx,1.37,0,.15,2.74,.15,"wood")
	house(771,339)
	barn(753,344,true)
	# Keep the silo and gambrel roof behind the Kolpack utility line.
	barn(367,650,false)
	house(366,620)
	house(43,734)
	site(0,0)
	for row:Array in [[13,185,152],[13,490,230],[414,267,108],[789,438,155],[-13,-378,189],[413,490,117]]:
		site(row[0],row[1])
		if row[0]==414 and row[1]==267:
			fence(Vector3.ZERO,Vector3(0,0,63),1.17,false,true)
			fence(Vector3(0,0,75),Vector3(0,0,row[2]),1.17,false,true)
			# Timber rails mark the intact fence between the sedan and the Hoffmann lane.
			fence(Vector3(0,0,75),Vector3(48,0,75),1.17,false,true,true)
			fence(Vector3(48,0,75),Vector3(48,0,row[2]),1.17,false,true)
			# Distinct timber lane posts frame the gap onto the Hoffmann drive from above.
			for post_z: float in [63.0, 75.0]:
				var post_foot: Vector3 = world.surface_point(origin + Vector3(0,0,post_z))
				draw.box(post_foot+Vector3.UP*.88,Vector3(.26,1.76,.26),"wood",true)
				draw.box(post_foot+Vector3.UP*1.58,Vector3(.29,.26,.29),"white")
		else:
			fence(Vector3.ZERO,Vector3(0,0,row[2]),1.17,false,true)
	for row in 15:
		var z := -251. + row*5.
		for column in 6:
			var x := 36. + column*6.
			var foot: Vector3 = world.surface_point(Vector3(x,0,z))
			draw.box(foot+Vector3.UP*1.50,Vector3(.13,3.2,.13),"wood")
			var tie := foot+Vector3.UP*2.95
			if row > 0:
				var up_row: Vector3 = world.surface_point(Vector3(x,0,z-5.))
				draw.beam(up_row+Vector3.UP*2.95,tie,.045,.045,"post")
			if column > 0 and row%2 == 0:
				var across: Vector3 = world.surface_point(Vector3(x-6.,0,z))
				draw.beam(across+Vector3.UP*2.95,tie,.052,.052,"post")
	for spec:Array in [[-62,152,21,33],[82,180,27,44],[-100,334,55,70],[270,122,42,56],[243,360,24,31],[473,85,27,43],[452,345,31,39],[865,450,32,71],[241,480,55,53],[310,720,34,62],[-54,-268,34,44],[63,-337,44,37],[45,-456,95,55],[225,-454,84,48],[408,-475,65,50],[-210,-416,36,44],[-350,42,40,34],[-215,-71,49,41],[180,57,34,29],[610,-42,38,41],[676,751,43,53]]:
		grove_at(spec[0],spec[1],spec[2],spec[3])
	shelterbelts()

func power_span(a: Vector3, b_end: Vector3, across: Vector3) -> void:
	var sections := ceili(a.distance_to(b_end)/6.0)
	var sag := minf(a.distance_to(b_end)*.022,1.65)
	var orientation := absf(across.x)
	var previous := a
	for segment in range(1,sections+1):
		var t := float(segment)/sections
		var next := a.lerp(b_end,t) - Vector3.UP * (4.0*t*(1.0-t)*sag)
		var uv_a := Vector2(float(segment-1)/sections,orientation)
		var uv_b := Vector2(t,orientation)
		var uv := PackedVector2Array([uv_a,uv_a,uv_b,uv_b])
		for width: Vector3 in [Vector3.UP*.032,across*.032]:
			draw.quad(previous-width,previous+width,next+width,next-width,"conductor",uv)
		previous = next

func _clear_farm_drives(at: Vector3, along: Vector3) -> Vector3:
	# Leave enough room to bring the rear of a wrecker up to either axle.
	# In particular, the 96 m stake used to stand over the milk-lane ridge.
	for drive: Rect2 in world.FARM_DRIVES:
		if drive.grow(2.4).has_point(Vector2(at.x,at.z)):
			var center := Vector3(drive.get_center().x,0,drive.get_center().y)
			return at-along*((at-center).dot(along)+4.6)
	return at

func road_furniture() -> void:
	for r:Array in world.ROADS:
		var start: Vector3 = world.resolve_point(Vector3(r[1],0,r[2]))
		var end: Vector3 = world.resolve_point(Vector3(r[3],0,r[4]))
		var dir := start.direction_to(end)
		var side := dir.cross(Vector3.UP)
		var length := start.distance_to(end)
		var highway: bool = r[0] == "Highway 64" or r[0] == "US 59"
		var has_poles: bool = highway or r[0] in ["County K","Kolpack Rd","Hendricks Rd","Swamp Rd"]
		var previous := Vector3.ZERO
		for i in range(0,int(length+1),48):
			var point := start+dir*i
			# Utility poles are sited on the field side of the roadside ditch.
			var here := _clear_farm_drives(point+side*12.9,dir)
			var skip: bool = world.East.LOT.has_point(Vector2(here.x,here.z)) or (here.x > -507 and here.x < -442) or (Rect2(-102,-96,208,140).has_point(Vector2(here.x,here.z))) or here.distance_to(Vector3(318,0,-412)) < 20
			if skip:
				previous = Vector3.ZERO
				continue
			# Keep the wire continuous across a junction while clearing both shoulders.
			var milk_drive: bool = world.Dairy.APRON.grow(1.6).has_point(Vector2(here.x,here.z))
			if has_poles and not milk_drive and world.road_distance(here.x,here.z) >= 12.0:
				here = world.surface_point(here)
				origin=here
				cyl(0,3.55,0,.22,7.65,"wood",true)
				draw.beam(here-side*1.34+Vector3.UP*7.1,here+side*1.34+Vector3.UP*7.1,.11,.11,"wood")
				for arm:float in [-1.,1.]:
					var ins := here+side*arm+Vector3.UP*7.27
					draw.box(ins,Vector3(.12,.27,.12),"glass")
					if previous != Vector3.ZERO:
						var start_line := previous + side*arm+Vector3.UP*7.4
						var end_line := ins+Vector3.UP*.13
						power_span(start_line,end_line,side)
				previous = here
			# Low reflective snow stakes parallel the road without covering the lane.
			if i%96==0:
				for s:float in [-1.,1.]:
					var foot := _clear_farm_drives(point+side*6.5*s,dir)
					if world.East.LOT.has_point(Vector2(foot.x,foot.z)) or world.road_distance(foot.x,foot.z) < 6.5:
						continue
					foot = world.surface_point(foot)
					draw.box(foot+Vector3.UP*.49,Vector3(.07,.98,.08),"wood")
					draw.box(foot+Vector3.UP*.91,Vector3(.084,.14,.095),"white")
		for i in range(6,int(length-4),12 if highway else 18):
			var pt := start+dir*i
			if (absf(pt.x) < 9 or absf(pt.x-400)<9 or absf(pt.x-800)<9) and (absf(pt.z)<9 or absf(pt.z+400)<9 or absf(pt.z-400)<9 or absf(pt.z-800)<9):
				continue
			var stripe_size := Vector3(3.5,.02,.105) if absf(dir.x)>.5 else Vector3(.105,.02,3.5)
			draw.box(pt+Vector3.UP*.022,stripe_size,"stripe")
	for sign:Array in [[-6.7,-7.3,"HWY 64","COUNTY K"],[6.8,-393.2,"SWAMP RD","COUNTY K"],[393.,7.2,"HWY 64","KOLPACK RD"],[7.2,393.,"HENDRICKS RD","COUNTY K"],[393.,393.,"HENDRICKS RD","KOLPACK RD"],[793.,7.3,"HWY 64","COUNTY FF"],[7.,793.,"ZIELINSKI RD","COUNTY K"],[393.,793.,"ZIELINSKI RD","KOLPACK RD"],[793.,393.,"HENDRICKS RD","COUNTY FF"]]:
		street_sign(sign[0],sign[1],sign[2],sign[3])
	site(0,0)
	lamp(-8.5,-8.5,6.3,true)
	lamp(7.5,-393.5,6.3,true)
	address(304,-406.8,"SEC. 3",PI*.5)
	site(11,-49)
	placard(Vector3(0,1.8,0),"ESKER  •  POP 402",4.6,.76,0.0,"green",true)
	for x:float in [-1.68,1.68]:
		footing(x,0,1.82,.14,.14)
	# County closures at the outer survey roads. The yard gate always stays open.
	for end_point:Array in [[-635,0,PI*.5],[world.East.CLOSURE_X,0,PI*.5],[455,-400,PI*.5],[-180,-400,PI*.5],[0,-420,0.],[-608,-280,0.],[-608,350,0.]]:
		site(end_point[0],end_point[1])
		placard(Vector3(0,1.4,0),"ROAD CLOSED",5.6,.7,end_point[2],"oxide",true)
		draw.solid_box(origin+Vector3.UP*1.4,Vector3(5.6,.7,.10),Vector3(0,end_point[2],0))
		for s:float in [-1.,1.]:
			var offset := Basis(Vector3.UP,end_point[2])*Vector3(2.15*s,0,0)
			b(offset.x,.74,offset.z,.19,1.49,.19,"wood",true)
	site(0,0)

func bare_ring(center: Vector3, radius: float) -> void:
	# Follow the terrain around the rim, including the ditch beside the turnout.
	# The dark wet earth and its narrow meltwater edge have no tracks leading in.
	var segments := 36
	var mid := Vector3(center.x,world.ground_height(center.x,center.z)+.065,center.z)
	for n in segments:
		var a := float(n)*TAU/segments
		var b_end := float(n+1)*TAU/segments
		var corners: Array[Vector3] = []
		for dims: Vector2 in [Vector2(a,radius),Vector2(b_end,radius),Vector2(b_end,radius*.86),Vector2(a,radius*.86),Vector2(b_end,radius*.52),Vector2(a,radius*.52)]:
			var radial := dims.y * (1.0+.024*sin(dims.x*5)+.014*cos(dims.x*9))
			var x := center.x+cos(dims.x)*radial
			var z := center.z+sin(dims.x)*radial
			corners.append(Vector3(x,world.ground_height(x,z)+.073,z))
		draw.quad(corners[0],corners[1],corners[2],corners[3],"glass")
		draw.quad(corners[3],corners[2],corners[4],corners[5],"slush")
		draw.quad(corners[5],corners[4],mid,mid,"dark")
	for i in 4:
		var vapor := MeshInstance3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2(radius*.82,1.65)
		var steam := ShaderMaterial.new()
		steam.shader = preload("res://assets/county/ground_vapor.gdshader")
		steam.set_shader_parameter("seed",i*.27+center.x*.03)
		sheet.material = steam
		vapor.mesh = sheet
		draw.parent.add_child(vapor)
		var offset := Vector3(cos(i*2.4),0,sin(i*2.4))*radius*.48
		vapor.position = Vector3(center.x+offset.x,world.ground_height(center.x+offset.x,center.z+offset.z)+.72,center.z+offset.z)
		vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func footprints(start: Vector3, finish: Vector3, steps: int) -> void:
	var forward := start.direction_to(finish)
	forward.y = 0
	forward = forward.normalized()
	var sideways := forward.cross(Vector3.UP)
	for i in range(1,steps+1):
		var t := float(i)/steps
		var at := start.lerp(finish,t) + sideways*(sin(t*TAU)*.37+(.13 if i%2==0 else -.13))
		at.y = world.ground_height(at.x,at.z)+.055
		var yaw := .10 if i%2 else -.10
		var side := sideways.rotated(Vector3.UP,yaw)*.109
		var step := forward.rotated(Vector3.UP,yaw)*.193
		draw.quad(at-side-step,at-side+step,at+side+step,at+side-step,"bootprint")

func hold_site() -> void:
	var corner: Vector3 = world.hold_tripod_point()
	var rod: Vector3 = world.rod_case_point()
	bare_ring(corner,2.65)
	origin = corner
	cyl(0,.123,0,.19,.06,"brass")
	footprints(corner+Vector3.FORWARD*2.7,rod+Vector3.BACK*.85,68)

func survey_rod_case() -> void:
	# A riveted field case. Turning it over in the snow exposes the underside tag.
	b(0,0,0,1.87,.30,.38,"green",true)
	b(0,.16,0,1.90,.035,.40,"silver")
	for xx: float in [-.85,.85]:
		b(xx,0,0,.064,.318,.392,"post")
		b(xx,.173,0,.068,.025,.403,"post")
	for xx: float in [-.59,.59]:
		b(xx,.075,.203,.10,.12,.032,"brass")
		b(xx,.08,.224,.055,.058,.016,"black")
	for xx: float in [-.17,.17]:
		b(xx,-.014,.228,.034,.043,.090,"wood")
	b(0,-.014,.284,.371,.046,.037,"black")
	b(0,-.155,0,1.36,.018,.32,"cream")
	var stencil := label(Vector3(0,-.167,-.061),"TAMARACK COUNTY SURVEY",.077,0,Color("#273b2d"))
	stencil.rotation.x=PI*.5
	var number := label(Vector3(0,-.167,.066),"UNIT 38",.105,0,Color("#273b2d"))
	number.rotation.x=PI*.5

func kolpack_farm() -> void:
	# The Hoffmanns’ milk lane is printed on the county plat.
	site(445,326)
	b(0,.11,0,8.55,.22,10.35,"wood")
	b(0,1.96,-5,8.45,3.92,.24,"siding",true)
	for x:float in [-4.17,4.17]:
		b(x,1.96,0,.24,3.92,10.2,"siding",true)
	b(-2.03,1.96,5,4.28,3.92,.24,"siding",true)
	b(3.09,1.96,5,2.17,3.92,.24,"siding",true)
	b(1.04,3.08,5,1.93,1.68,.24,"siding",true)
	roof(0,3.92,0,9.0,2.3,10.7)
	b(-2.65,5.0,-.9,.8,2.75,.77,"brick")
	b(.15,1.11,4.18,.12,2.22,1.66,"green",true)
	b(1,.08,5.72,3.2,.14,1.32,"wood")
	for xx: float in [-.53,2.53]:
		b(xx,1.30,6.31,.14,2.48,.14,"wood",true)
		b(xx,.29,6.31,.24,.31,.24,"cream")
	draw.box(p(1,2.65,5.90),Vector3(3.64,.15,2.08),"snow",false,Vector3(.13,0,0))
	b(1,2.46,6.78,3.67,.16,.10,"wood")
	window(Vector3(-2.03,2.00,5.14),1.62,1.24)
	window(Vector3(4.31,2.0,1.6),1.51,1.30,PI*.5)
	placard(Vector3(2.77,1.82,5.16),"N 5104",1.06,.32,0,"green")
	# Through the open door the kitchen table is still set for supper.
	b(1.14,.84,2.94,2.2,.12,1.0,"wood")
	for xx: float in [.22,2.06]:
		for zz: float in [2.57,3.31]:
			b(xx,.40,zz,.10,.80,.10,"wood")
	for xx: float in [.56,1.72]:
		cyl(xx,.922,3.10,.42,.045,"cream")
		cyl(xx,.956,3.10,.26,.042,"brick")
		cyl(xx+.25,.985,2.76,.15,.17,"white")
		b(xx-.28,.92,3.10,.025,.013,.23,"silver")
		b(xx,.48,2.15,.56,.11,.50,"wood")
		b(xx,.83,1.94,.55,.74,.09,"wood")
	cyl(1.15,1.00,2.78,.34,.20,"silver")
	b(1.15,1.123,2.78,.12,.05,.045,"dark")
	window(Vector3(-4.31,1.98,-2.35),1.39,1.32,-PI*.5)
	window(Vector3(-4.31,1.98,1.34),1.39,1.32,-PI*.5)
	var inside:=OmniLight3D.new()
	inside.position=p(1.0,2.8,2.0)
	inside.light_color=Color("#ffcd94")
	inside.light_energy=2.4
	inside.omni_range=6.7
	inside.distance_fade_enabled=true
	inside.distance_fade_begin=25
	inside.distance_fade_length=12
	draw.parent.add_child(inside)
	var ring: Vector3 = world.story_point("farm_ring")
	bare_ring(ring,3.18)

func survey_tripod() -> void:
	origin = world.hold_tripod_point()
	for leg in 3:
		var angle := leg*TAU/3.
		var foot := Vector3(cos(angle)*.74,0,sin(angle)*.74)
		beam(foot,Vector3(foot.x*.14,1.65,foot.z*.14),.088,.085,"wood")
		beam(foot*.6+Vector3.UP*.65,Vector3(foot.x*.1,1.65,foot.z*.1),.1,.1,"post")
	cyl(0,1.64,0,.43,.13,"post")
	b(0,1.89,0,.38,.44,.33,"green")
	b(0,2.08,0,.49,.12,.43,"snow")
	b(0,1.92,-.22,.22,.18,.28,"black")

func build() -> void:
	yard()
	storage_pad()
	esker()
	river_and_seat()
	rural_grid()
	road_furniture()
	kolpack_farm()
