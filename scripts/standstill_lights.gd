extends Node3D
## Three lights pass from windshield to windshield. Their positions and the snow
## line are sampled from the saved inspection clock, including after Continue.

const SKY_LAMP := preload("res://assets/county/sky_lights.gdshader")
const AIR := preload("res://assets/county/standstill_air.gdshader")
const THAW := preload("res://assets/county/standstill_thaw.gdshader")
const VAPOR := preload("res://assets/county/ground_vapor.gdshader")
const COLORS := [Color("#bcffe1"), Color("#c9e5ff"), Color("#ffedbe")]
const ARRIVAL := Vector3(-120,16,-64)
const RENDEZVOUS := Vector3(-56,7,5)
const SUBJECT_WIDTH := [1.95,1.95,1.98,2.85,2.45]
const SUBJECT_LENGTH := [3.0,3.1,3.25,5.7,4.8]

var orbs: Array[Node3D] = []
var glows: Array[OmniLight3D] = []
var rays: Array[MeshInstance3D] = []
var trails: Array[MeshInstance3D] = []
var halos: Array[ShaderMaterial] = []
var wisps: Array[MeshInstance3D] = []
var thaw_material := ShaderMaterial.new()
var thaw_ground: MeshInstance3D
var pool_centers := PackedVector2Array()
var positions := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var vehicles: Array[Node3D] = []
var parked_wrecker := Vector3.ZERO
var resonance: AudioStreamPlayer3D
var sound_paused := false
var county

func stage(game, standstill) -> void:
	if not orbs.is_empty(): return
	county = game.county
	vehicles = [standstill.car_1,standstill.car_2,standstill.squad_car,standstill.plow_truck,game.rig.truck]
	for i in COLORS.size():
		var orb := MeshInstance3D.new()
		orb.name = "SearchLight%d" % (i+1)
		var halo := ShaderMaterial.new()
		halo.shader = SKY_LAMP
		halo.set_shader_parameter("tint",COLORS[i])
		var disc := QuadMesh.new()
		disc.size = Vector2.ONE * [3.8,3.2,2.8][i]
		disc.material = halo
		orb.mesh = disc
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(orb)
		orb.hide()
		orbs.append(orb)
		halos.append(halo)
		var glow := OmniLight3D.new()
		glow.light_color = COLORS[i]
		glow.light_energy = [3.2,1.8,1.35][i]
		glow.omni_range = 10.0
		glow.omni_attenuation = 1.45
		orb.add_child(glow)
		glows.append(glow)
		rays.append(_light_column(.08, .84, COLORS[i], .14))
		trails.append(_light_column(.14, .025, COLORS[i], .89))
	resonance = AudioStreamPlayer3D.new()
	resonance.name = "ForecourtResonance"
	resonance.stream = preload("res://assets/audio/standstill_resonance.wav")
	resonance.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	resonance.panning_strength = .70
	orbs[0].add_child(resonance)
	_build_ground()
	for i in vehicles.size():
		var vapor := QuadMesh.new()
		vapor.size = Vector2(3.8,1.5)
		var mist := ShaderMaterial.new()
		mist.shader = VAPOR
		mist.set_shader_parameter("seed",.18*i)
		vapor.material = mist
		var wisp := MeshInstance3D.new()
		wisp.mesh = vapor
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wisp)
		wisp.hide()
		wisps.append(wisp)
	_refresh_centers(standstill)

func _light_column(top: float, bottom: float, tint: Color, density: float) -> MeshInstance3D:
	var fog := ShaderMaterial.new()
	fog.shader = AIR
	fog.set_shader_parameter("tint",tint)
	fog.set_shader_parameter("density",density)
	var mesh := CylinderMesh.new()
	mesh.height = 1.0
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.radial_segments = 12
	mesh.rings = 0
	mesh.cap_top = false
	mesh.cap_bottom = false
	mesh.material = fog
	var result := MeshInstance3D.new()
	result.mesh = mesh
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(result)
	result.hide()
	return result

func _build_ground() -> void:
	# Keep the meltwater on the very same triangles as the terrain, particularly
	# on the bank under the plow. The parking stripes stand above this surface.
	thaw_material.shader = THAW
	thaw_material.set_shader_parameter("asphalt",preload("res://assets/county/salt_asphalt.png"))
	thaw_material.set_shader_parameter("windpack",preload("res://assets/county/windpack.png"))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(thaw_material)
	var xs: Array = county.surface_x
	var zs: Array = county.surface_z
	for j in range(1,zs.size()):
		if zs[j] < -21. or zs[j-1] > 41.: continue
		for i in range(1,xs.size()):
			if xs[i] < -104. or xs[i-1] > -22.: continue
			var a := Vector3(xs[i-1],0,zs[j-1])
			var b := Vector3(xs[i],0,zs[j-1])
			var c := Vector3(xs[i],0,zs[j])
			var d := Vector3(xs[i-1],0,zs[j])
			for p: Vector3 in [a,b,c,a,c,d]:
				surface.set_normal(Vector3.UP)
				surface.add_vertex(county.surface_point(p)+Vector3.UP*.018)
	thaw_ground = MeshInstance3D.new()
	thaw_ground.name = "ExposedAsphalt"
	thaw_ground.mesh = surface.commit()
	thaw_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(thaw_ground)
	thaw_ground.hide()

func _refresh_centers(standstill) -> void:
	var centers := PackedVector2Array()
	for i in vehicles.size():
		var point := vehicles[i].global_position
		if i == 4:
			if standstill.thawed_truck_at.is_finite():
				point = standstill.thawed_truck_at
			elif standstill.anchor_pos.is_finite():
				point = standstill.anchor_pos
		centers.append(Vector2(point.x,point.z))
	if centers != pool_centers:
		pool_centers = centers
		thaw_material.set_shader_parameter("centers",centers)
		for i in wisps.size():
			_place_vapor(i)

func _place_vapor(i: int) -> void:
	var c := pool_centers[i]
	var offset := Vector3(2.8*cos(float(i)*2.37),0,2.8*sin(float(i)*2.37))
	wisps[i].position = county.surface_point(Vector3(c.x,0,c.y)+offset)+Vector3.UP*.68

func _scan_position(subject: int, lamp: int, t: float) -> Vector3:
	var phase := TAU*(t-.45)
	var angle := phase + float(lamp)*2.05
	if lamp == 1: angle = -phase + 2.2
	# The companions overshoot a window and turn back before catching the leader.
	if lamp != 0: angle += .92*sin(t*TAU*2.+lamp)*pow(sin(PI*t),2.)
	var height := 1.55 + .8*(1.0-cos(angle+.15)) + .27*sin(phase*2.0+lamp)
	height += float(lamp)*.54
	if subject >= 3: height += .68
	var local := Vector3(-cos(angle)*SUBJECT_WIDTH[subject],height,sin(angle)*SUBJECT_LENGTH[subject])
	return vehicles[subject].to_global(local)

func _approach(lamp: int, time: float) -> Vector3:
	var t := smoothstep(0.,7.,time)
	var spread := Vector3(lamp*.9,lamp*.3,-lamp*.65)
	var aim := _scan_position(0,lamp,0.)
	var p := (ARRIVAL+spread).lerp(aim,t)
	# The three initially look like one source. They peel apart above Main, then
	# check their descent at different heights before dropping over the cars.
	p += sin(PI*t)*Vector3(12.*sin(t*TAU+lamp*1.7),7.+4.*sin(t*PI+lamp),4.*cos(t*TAU+lamp))
	return p

func _patrol_point(index: int) -> Vector3:
	match posmod(index,6):
		1: return parked_wrecker + Vector3(1.6,5.6,.2)
		2: return vehicles[0].global_position + Vector3(2.2,3.8,1.)
		3: return vehicles[2].global_position + Vector3(1.8,4.4,2.5)
		4: return vehicles[3].global_position + Vector3(-2.6,4.5,2.)
		5: return Vector3(-51,11,0)
	return RENDEZVOUS

func _patrol(lamp: int, time: float) -> Vector3:
	# A driver who moves late still has something to watch during the new hold.
	# The lights spread out over the same vehicles and the open road again.
	var elapsed := maxf(0.,time-66.)
	var station := (elapsed - .65*(1.-exp(-elapsed/.65))) / 6.
	var segment := floori(station)
	var progress := station - segment
	var center := _patrol_point(segment).cubic_interpolate(_patrol_point(segment+1),
		_patrol_point(segment-1),_patrol_point(segment+2),progress)
	var angle := float(lamp)*TAU/3. + elapsed*.31
	var spread := 1. + .8*pow(sin(elapsed*.25),2.)
	return center + Vector3(2.15*cos(angle), .65*sin(angle+elapsed*.32),1.45*sin(angle))*spread

func _search_position(lamp: int, time: float) -> Vector3:
	if time < 7.: return _approach(lamp,time)
	if time < 57.:
		var subject := clampi(floori((time-7.)/10.),0,4)
		var local_time := time-7.-float(subject)*10.
		if subject > 0 and local_time < 2.1:
			var t := smoothstep(0.,2.1,local_time)
			var p := _scan_position(subject-1,lamp,1.).lerp(_scan_position(subject,lamp,0.),t)
			return p + sin(PI*t)*Vector3(1.5*cos(lamp*2.6), 3.2+lamp,.8*sin(lamp*2.6))
		var begin := 0. if subject == 0 else 2.1
		return _scan_position(subject,lamp,smoothstep(begin,10.,local_time))
	if time < 66.:
		var t := smoothstep(57.,66.,time)
		var p := _scan_position(4,lamp,1.).lerp(_patrol(lamp,66.),t)
		var arc := TAU*(t*1.2+lamp*.333)
		# Cross twice overhead, separate sharply, then gather into a tight group.
		return p + sin(PI*t)*Vector3(cos(arc)*8.1,4.6+sin(arc*1.6)*2.6,sin(arc)*5.6)
	return _patrol(lamp,time)

func launch_origin(time: float) -> Vector3:
	return _search_position(0,time)

func _flight_position(lamp: int, time: float, flight: float) -> Vector3:
	var start := _search_position(lamp,time)
	var t := maxf(0.0,flight-float(lamp)*.105)
	var travel := minf(620.,102.*pow(maxf(0.,t-.36),2.5))
	var dip := smoothstep(0.,.36,t)*(1.-smoothstep(.36,1.15,t))
	return start+Vector3(travel,travel*.116+dip*.75,-travel*.071)

func focus_point() -> Vector3:
	return positions[0]

func _recheck_position(start: Vector3, progress: float) -> Vector3:
	# Keep both ends of the detour on the suspended search path so the
	# light can peel off and rejoin the others at any point in the sweep.
	var weight := smoothstep(0.,.42,progress) * (1.-smoothstep(.58,1.,progress))
	var window := vehicles[4].to_global(Vector3(-2.45,3.2,-1.2 + 3.2*(progress-.5)))
	return start.lerp(window,weight) + Vector3.UP * (sin(PI*weight)*5.)

func present(game, standstill, time: float, flight: float = -1.) -> void:
	parked_wrecker = standstill.anchor_pos if standstill.anchor_pos.is_finite() else vehicles[4].global_position
	if time >= 48.6 and not standstill.thawed_truck_at.is_finite():
		standstill.thawed_truck_at = vehicles[4].global_position
	_refresh_centers(standstill)
	var departing := flight >= 0.
	var subject := clampi(floori((time-7.)/10.),0,4)
	var inspecting := not departing and time >= 7. and time < 57.
	var subject_time := fposmod(time-7.,10.)
	var in_pass := inspecting and (subject == 0 or subject_time >= 2.1)
	for i in orbs.size():
		var point := _flight_position(i,time,flight) if departing else _search_position(i,time)
		var checking: bool = i == 0 and not departing and standstill.recheck_time >= 0.
		if checking:
			point = _recheck_position(point,standstill.recheck_time/standstill.RECHECK_DURATION)
		positions[i] = point
		var fade := 1. - smoothstep(2.35,2.83,flight-float(i)*.105) if departing else 1.
		orbs[i].visible = fade > .001
		orbs[i].global_position = point
		glows[i].visible = not departing or flight < .75
		# As their angular size falls off, retain a pin of light out to the horizon.
		var size := 1.+smoothstep(.5,2.45,flight)*4. if departing else 1.+1.7*(1.-smoothstep(0.,7.,time))
		orbs[i].scale = Vector3.ONE*size
		var tint: Color = COLORS[i]
		tint.a = fade
		halos[i].set_shader_parameter("tint",tint)
		rays[i].visible = (in_pass and i < 2) or checking
		if checking:
			_aim_column(rays[i],point,vehicles[4].to_global(Vector3(-1.1,2.35,-1.2)))
		elif rays[i].visible:
			var station: float = -cos(subject_time*.72+i)*SUBJECT_LENGTH[subject]*.69
			var target := vehicles[subject].to_global(Vector3(.36*sin(subject_time+i),1.06 if subject<3 else 1.58,station))
			_aim_column(rays[i],point,target)
		trails[i].visible = departing and flight > .52+i*.105 and fade > .01
		if trails[i].visible:
			_aim_column(trails[i],point,_flight_position(i,time,flight-.115))
	_sound(game,time,flight)
	thaw_ground.visible = time > 7.
	thaw_material.set_shader_parameter("exposure",time)
	thaw_material.set_shader_parameter("bulbs",positions)
	thaw_material.set_shader_parameter("shine",1.-smoothstep(.2,1.4,flight) if departing else 1.)
	for i in wisps.size():
		var age := time-7.-10.*i
		wisps[i].visible = age > 1.8
		if wisps[i].visible:
			wisps[i].transparency = lerpf(.22,.65,smoothstep(4.,25.,age))

func _sound(game, time: float, flight: float) -> void:
	if not game.audio.audible: return
	var distance: float = game.rig.get_player_position().distance_to(focus_point())
	# Keep distance relative to Brandt through the cuts. The actual source gives
	# each shot its stereo direction, even on the return to the driver's seat.
	var gain := (1.-smoothstep(100.,230.,distance)) / (1.+distance/19.)
	resonance.volume_db = -12.5 + linear_to_db(maxf(.0001,gain))
	var lift := smoothstep(58.,66.,time)
	resonance.pitch_scale = .9+.07*sin(time*.23)+.16*lift+.53*smoothstep(.05,.7,flight)-.67*smoothstep(.72,1.75,flight)
	if gain > .001 and not sound_paused and not resonance.playing:
		resonance.play(fposmod(time,8.0))

func pause_sound(paused: bool) -> void:
	if paused != sound_paused:
		sound_paused = paused
		if is_instance_valid(resonance):
			resonance.stream_paused = paused

func _aim_column(mesh: MeshInstance3D, start: Vector3, end: Vector3) -> void:
	var back := start-end
	if back.length_squared() < .0001:
		mesh.hide()
		return
	var orient := Basis(Quaternion(Vector3.UP, back.normalized()))
	mesh.global_transform = Transform3D(orient.scaled_local(Vector3(1.,back.length(),1.)),(start+end)*.5)

func aftermath() -> void:
	resonance.stop()
	for i in orbs.size():
		orbs[i].hide()
		rays[i].hide()
		trails[i].hide()
		wisps[i].show()
		wisps[i].transparency = .7
	thaw_ground.show()
	thaw_material.set_shader_parameter("exposure",66.)
	thaw_material.set_shader_parameter("shine",0.)

func _exit_tree() -> void:
	if is_instance_valid(resonance):
		resonance.stop()
