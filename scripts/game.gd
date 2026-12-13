extends Node

const County := preload("res://scripts/county.gd")
const Rig := preload("res://scripts/rig.gd")
const Desk := preload("res://scripts/desk.gd")
const Audio := preload("res://scripts/radio_audio.gd")
const Rides := preload("res://scripts/passenger_call.gd")
const Dispatch := preload("res://scripts/dispatch.gd")
const TutorialTow := preload("res://scripts/tutorial_tow.gd")
const Ledger := preload("res://scripts/ledger.gd")
const ShopAccount := preload("res://scripts/shop_account.gd")
const RoadsideFuel := preload("res://scripts/roadside_fuel.gd")
const RoadsideMemory := preload("res://scripts/roadside_memory.gd")
const DieselNozzle := preload("res://scripts/diesel_nozzle.gd")
const PartsCounter := preload("res://scripts/parts_counter.gd")
const SaveUpgrade := preload("res://scripts/save_upgrade.gd")
const Campaign := preload("res://scripts/county_case.gd")
const Casework := preload("res://scripts/casework.gd")
const Route2Mail := preload("res://scripts/route2_mail.gd")
const SurveyCase := preload("res://scripts/survey_case.gd")
const YardDrop := preload("res://scripts/yard_drop.gd")
const CountyVisits := preload("res://scripts/county_visits.gd")
const Addresses := preload("res://scripts/fire_numbers.gd")
const RoadDirections := preload("res://scripts/road_directions.gd")
const ShiftClock := preload("res://scripts/shift_clock.gd")
const StoryDebug := preload("res://scripts/story_debug.gd")

const OPTIONS_FILE := "user://operator-settings.cfg"
const WORLD_RASTER_HEIGHT := 288
const SPAWN := Vector3(-27,0,-64)
const TITLE_CAMERA_OFFSET := Vector3(-10.5,2.65,-7.0)
const BAY: Vector3 = YardDrop.EVIDENCE.center
const FAX := County.Sites.FAX
const PUMP := Vector3(-71,0,18)
const PUMP_ISLANDS := [PUMP + Vector3(-3.7,0,-2), PUMP + Vector3(3.7,0,-2)]
const PARKING := [Vector3(-56,0,-80),Vector3(-49,0,-80),Vector3(-35,0,-80),Vector3(-27,0,-80),Vector3(-19,0,-80)]

var county
var rig
var desk
var audio
var ambience := preload("res://scripts/county_ambience.gd").new()
var world_view := SubViewport.new()
var title_camera := Camera3D.new()
var title_light := SpotLight3D.new()
var title_offset := TITLE_CAMERA_OFFSET
var title_time := 0.0
var picture := TextureRect.new()
var world := Node3D.new()
var active := false
var mode := "available"
var job := {}
var rotation_offer := {}
var fleet := preload("res://scripts/yard_fleet.gd").new()
const RollbackDeck := preload("res://scripts/rollback_deck.gd")
var waiting_hazard: Node3D
var case_offer := {}
var dispatch_seed := randi()
var survey := SurveyCase.new()
var campaign := Campaign.new()
@onready var casework := Casework.new(self,campaign)
var route2 := Route2Mail.new()
var sightings := preload("res://scripts/sighting_director.gd").new()
var finale := preload("res://scripts/finale_film.gd").new()
var mai_lot_heard := false
var heavy_job_filed := false
var completed := 0
var slips := []
var pending_slips := []
var calls := []
var roads_driven := []
var plat_pencil := preload("res://scripts/plat_pencil.gd").new()
var stored := []
var faxes := []
var filed_card := ""
var physical_cars := []
var west_orders := preload("res://scripts/west_hold_orders.gd").new()
var hold_door_open := false
var held_pickup: Node3D
var held_tape: Dictionary = Rig.Scene.Tape.LEGACY
var open_tape := {}
var yard_card := {}
var impound_book := preload("res://scripts/impound_book.gd").new()
var owners := preload("res://scripts/owner_pickups.gd").new()
var received_freight: Node3D
var received_pool_car: Node3D
var pool_receipt := {}
var held := false
var bay_locked := false
var book_read := false
var signed_card := false
var packed_tripod := false
var talked := false
var talked_twice := false
var shift_seconds := 0.0
var dispatch_odo := 0.0
var pickup_odo := 0.0
var drop_odo := 0.0
var pickup_time := ""
var drop_time := ""
var account := ShopAccount.new()
var fuel_can := RoadsideFuel.new()
var parts := PartsCounter.new()
var nozzle := DieselNozzle.new()
var seconds_worked := 0.0
var fax_text := "TAMARACK COUNTY HIGHWAY DEPARTMENT\nTOW BAN IN EFFECT UNTIL FURTHER NOTICE.\nSheriff-requested removals only. Record both odometer readings."
var caption := preload("res://scripts/county_speech.gd").new()
var subtitle := ""
var speaker := ""
var sub_time := 0.0
var speech_queue: Array[Dictionary] = []
var speech_gap := 0.0
var protected_sub := false
var current_speech_tag := ""
var work_note_time := 0.0
var mouse_motion := Vector2.ZERO
var save_timer := 0.0
var ui_timer := 0.0
var direction_timer := 0.0
var road_directions := RoadDirections.new()
var route_cue := ""
var route_maneuver := ""
var requested_stop := ""
var drive_marks := preload("res://scripts/tow_drive_marks.gd").new()
var work_mark := preload("res://scripts/tow_work_mark.gd").new()
var pickup_triangle: Node3D
var plow_heard := false
var grower_visits := 0
var visits := CountyVisits.new()
var visit_offer := {}
var declined_visit := -1
var scanner := preload("res://scripts/county_scanner.gd").new()
var saved_data := {}
var state := {}
var test_session := false
var shutting_down := false
var application_suspended := false
var action_prompts := "auto"
var tow_guidance := false
var story_debug := StoryDebug.new(self)

func _ready() -> void:
	# Scripted SceneTree entry points (tests and screenshot captures) use their
	# in-memory shift even when launched directly from Godot without flags.
	test_session = get_tree().get_script() != null or "--test-mode" in OS.get_cmdline_user_args()
	world_view.name = "Storm"
	world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_view.own_world_3d = true
	world_view.audio_listener_enable_3d = true
	add_child(world_view)
	world_view.add_child(world)
	county = County.new()
	world.add_child(county)
	world.add_child(fleet)
	world.add_child(visits)
	visits.setup(county)
	world.add_child(ambience)
	rig = Rig.new()
	rig.game_owner = self
	world.add_child(rig)
	rig.setup(county)
	county.case_models_changed.connect(casework.restore_tou_boarding)
	county.case_models_changed.connect(casework.place_angie_return)
	world.add_child(drive_marks)
	world.add_child(work_mark)
	rig.set_spawn(SPAWN,-PI/2)
	_stage_title()
	rig.recovered.connect(_recovered)
	rig.dropped.connect(_dropped)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture = world_view.get_texture()
	var film := ShaderMaterial.new()
	film.shader = preload("res://assets/weather/film.gdshader")
	picture.material = film
	add_child(picture)
	get_viewport().size_changed.connect(_resize)
	_resize()
	audio = Audio.new()
	add_child(audio)
	audio.mount_diesel(rig.truck)
	audio.mount_recovery(rig)
	rig.sound_event.connect(audio.rig_effect)
	saved_data = {} if test_session else Ledger.read()
	desk = Desk.new()
	add_child(desk)
	desk.action.connect(_action)
	desk.cab_input.connect(sightings.standstill.note_input)
	desk.term_notes.learned.connect(save,CONNECT_DEFERRED)
	add_child(finale)
	finale.finished.connect(_finish_finale)
	var preferences := ConfigFile.new()
	if not test_session and FileAccess.file_exists(OPTIONS_FILE):
		preferences.load(OPTIONS_FILE)
	Engine.max_fps = int(preferences.get_value("cab","fps",saved_data.get("fps",30)))
	desk.fps = Engine.max_fps
	rig.assist = preferences.get_value("rig","suggested_anchors",true)
	action_prompts = str(preferences.get_value("cab","action_prompts","auto"))
	tow_guidance = bool(preferences.get_value("cab","tow_guidance",false))
	_refresh()
	if StoryDebug.allowed():
		story_debug.opening = _snapshot().duplicate(true)
	if "--story-rehearsal" in OS.get_cmdline_user_args():
		_action.call_deferred("debug:open")
	print("24 HR Towing | dispatch ready")

func _stage_title() -> void:
	rig.truck.add_child(title_camera)
	title_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_frame_truck(TITLE_CAMERA_OFFSET)
	rig.truck.add_child(title_light)
	title_light.global_position = rig.truck.to_global(Vector3(-5.1,7.2,-4.6))
	title_light.look_at(rig.truck.to_global(Vector3(0,1.2,0)),Vector3.UP)
	title_light.light_color = Color("#ffd6a3")
	title_light.light_energy = 3.0
	title_light.spot_range = 23.0
	title_light.spot_angle = 54.0
	title_light.shadow_enabled = true
	title_camera.make_current()

func _frame_truck(offset: Vector3, field_of_view := 73.0) -> void:
	title_camera.fov = field_of_view
	title_camera.position = offset
	title_camera.look_at(rig.truck.to_global(Vector3(0,1.62,0)),Vector3.UP)
	title_camera.translate_object_local(Vector3(-4.35,0,0))

func _frame_parked_truck() -> void:
	if not title_camera.current:
		return
	title_time = 0.0
	var focus: Vector3 = rig.truck.to_global(Vector3(0,1.62,0))
	var space: PhysicsDirectSpaceState3D = rig.get_world_3d().direct_space_state
	for angle: float in [0.0, PI * 0.5, -PI * 0.5, PI]:
		title_offset = TITLE_CAMERA_OFFSET.rotated(Vector3.UP,angle)
		_frame_truck(title_offset,73.0 if angle == 0.0 else 78.0)
		var sightline := PhysicsRayQueryParameters3D.create(focus,title_camera.global_position,1)
		if space.intersect_ray(sightline).is_empty():
			return
	title_offset = Vector3(-5.0,11.0,-4.0)
	_frame_truck(title_offset)

func _animate_title(dt: float) -> void:
	title_time += dt
	var angle := 0.29 * sin(title_time * 0.19)
	var previous := title_camera.transform
	_frame_truck(title_offset.rotated(Vector3.UP,angle),title_camera.fov)
	# A resumed truck can be parked next to a wall or inside the hold bay.
	if active:
		var focus: Vector3 = rig.truck.to_global(Vector3(0,1.62,0))
		var ray := PhysicsRayQueryParameters3D.create(focus,title_camera.global_position,1)
		if not title_camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			title_camera.transform = previous
	rig.body.animate_weather(dt,true)

func _resize() -> void:
	var bounds := get_viewport().get_visible_rect().size
	if bounds.y > 0:
		world_view.size = Vector2i(maxi(2, roundi(WORLD_RASTER_HEIGHT * bounds.aspect())), WORLD_RASTER_HEIGHT)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and desk:
		if finale.active:
			finale.skip()
		else:
			desk.toggle_pause()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]:
		application_suspended = what == NOTIFICATION_APPLICATION_PAUSED
		if is_instance_valid(sightings.standstill.lights): sightings.standstill.lights.pause_sound(true)
		save()
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			shutting_down = true
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		application_suspended = false

func _physics_process(dt: float) -> void:
	if not rig or not desk or shutting_down or application_suspended:
		return
	var playing: bool = active and not desk.is_blocking() and not finale.active
	if is_instance_valid(sightings.standstill.lights):
		sightings.standstill.lights.pause_sound(not playing or fuel_can.en_route() or rig.fuel <= 0.0)
	if playing:
		if not sightings.credits_due:
			sightings.advance(dt,self)
		if sightings.credits_due:
			_start_finale()
			playing = false
	rig.horn_held = playing and rig.in_cab and (desk.is_down("horn") or Input.is_physical_key_pressed(KEY_B))
	rig.horn_tap = maxf(0.,rig.horn_tap-dt) if playing and rig.in_cab else 0.
	var at_heater: bool = active and desk.page == "cab_heat"
	var show_world: bool = playing or at_heater or desk.is_title() or finale.active
	world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show_world else SubViewport.UPDATE_DISABLED
	if playing:
		casework.advance_departure(dt)
		visits.advance(dt,self)
		owners.advance(dt,self)
	if show_world:
		county.advance_storm(dt)
	if finale.active:
		rig.body.animate_weather(dt,true)
		finale.advance(dt)
	if desk.is_title():
		_animate_title(dt)
	if playing:
		var move: Vector2 = desk.get_move()
		work_note_time = maxf(0.0, work_note_time - dt)
		move.x += _axis(KEY_A,KEY_D) + _axis(KEY_LEFT,KEY_RIGHT)
		move.y += _axis(KEY_W,KEY_S) + _axis(KEY_UP,KEY_DOWN)
		var look: Vector2 = mouse_motion*0.0023 + desk.take_look()*0.0039
		var working: bool = desk.work_held() or Input.is_physical_key_pressed(KEY_F) or Input.is_physical_key_pressed(KEY_SPACE)
		var brake: bool = desk.brake_held() or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SPACE)
		var on_ladder := casework.tower_height >= 0.0
		if on_ladder:
			casework.climb(move.y,dt)
			if casework.glasses:
				look *= casework.glasses_look_scale()
		# A clearance clock belongs to this ticket. Travel, paperwork, a fuel
		# delivery and time spent away from the scene leave it where it was.
		if job.has("clearance_seconds") and not rig.in_cab and rig.fuel > 0.0 and rig.phase in ["flared","cable","rigged"] and rig.near_casualty(42.0) and not rig.cot_at_line():
			job.clearance_seconds += dt
		rig.set_controls(move.clamp(Vector2(-1,-1),Vector2.ONE),look,working and not on_ladder,brake,dt,on_ladder)
		casework.advance_tou_boarding(dt)
		casework.advance_angie_return(dt)
		route2.advance(dt,self,true)
		if sightings.standstill.is_active():
			var using_controls: bool = desk.cab_input_held() or not move.is_zero_approx() or not look.is_zero_approx() or brake or working or rig.horn_held
			sightings.standstill.advance(dt,self,true,using_controls)
		elif sightings.standstill.phase == "complete":
			sightings.standstill.advance(dt,self,true)
		if sightings.credits_due:
			_start_finale()
			playing = false
		picture.material.set_shader_parameter("operator_frost",0.0 if rig.in_cab else smoothstep(.08,.72,1.0-rig.warmth))
		casework.apply_glasses()
		sightings.observations.sample(dt,self,sightings)
		if rig.get_status().get("working",false):
			seconds_worked += dt
		direction_timer += dt
		if direction_timer > 0.9:
			_survey()
			_check_lead_reminder(direction_timer)
			direction_timer = 0.0
	elif active and not finale.active and desk.page not in ["pause","guidance","glossary","story_debug"]:
		sightings.observations.age_reports(dt)
		route2.advance(dt,self,false)
		sightings.standstill.advance(dt,self,false)
	if at_heater:
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,true,dt)
	if playing or at_heater:
		save_timer += dt
		if save_timer > 7:
			save()
	if active and desk.page == "bulk_pump":
		if nozzle.pump(self,dt): _save_soon(dt)
	elif active and desk.page == "reserve_transfer":
		if DieselNozzle.transfer(self,dt): _save_soon(dt)
	if playing or at_heater or (active and desk.page == "radio" and fuel_can.en_route()):
		_advance_shift_clock(dt)
	mouse_motion = Vector2.ZERO
	if not finale.active:
		scanner.advance(dt,self)
	var player_at: Vector3 = rig.get_player_position()
	var indoors: bool = not rig.in_cab and county.indoors(player_at)
	var playing_shift: bool = active and not desk.is_title()
	if playing:
		county.fire_bay.advance(rig,dt)
	county.follow_camera(world_view.get_camera_3d().global_position,rig.in_cab and playing_shift,indoors)
	ambience.mix(player_at,rig.in_cab,indoors,audio.calm,playing_shift,dt,desk.is_blocking())
	if active and not desk.is_title() and desk.page not in ["pause", "guidance", "glossary", "story_debug"]:
		if sub_time > 0.0:
			sub_time = maxf(.05 if audio.cue_busy() else 0.0,sub_time-dt)
		if sub_time <= 0.0:
			protected_sub = false
			current_speech_tag = ""
			if not speech_queue.is_empty():
				if speech_gap > 0.0:
					speech_gap = maxf(0.0, speech_gap - dt)
				if speech_gap <= 0.0:
					var next_line: Dictionary = speech_queue.pop_front()
					speak(next_line.who, next_line.words, next_line.get("on_radio", false))
					protected_sub = next_line.get("protect", false)
					current_speech_tag = next_line.get("tag", "")
					speech_gap = float(next_line.get("gap", 0.35))
	ui_timer += dt
	# A pedal touch between HUD updates must see the latest physics step.
	if ui_timer >= 0.10 or rig.is_stopped() != state.truck_stopped:
		ui_timer = 0.0
		_refresh()
	audio.mix_truck(rig.get_status(),playing_shift,playing,dt,county.storm_gust,indoors,player_at.distance_to(rig.get_truck_position()))
	if not desk.is_touch_mode() and DisplayServer.get_name() != "headless":
		var capture := Input.MOUSE_MODE_CAPTURED if playing else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != capture:
			Input.mouse_mode = capture

func _axis(negative: Key, positive: Key) -> int:
	return int(Input.is_physical_key_pressed(positive)) - int(Input.is_physical_key_pressed(negative))

func _start_finale() -> void:
	rig.stop_motion()
	mouse_motion = Vector2.ZERO
	desk.start_play()
	desk.hide()
	desk.set_process_input(false)
	var quiet_credits: bool = sightings.once.get("upgraded_departure",false) or sightings.standstill.restored_clearing
	var target: Vector3 = sightings.standstill.CARS_FOCUS if sightings.standstill.phase == "credits" else sightings.shoulder
	finale.start(self,target,quiet_credits)
	save()

func _finish_finale() -> void:
	sightings.credits_due = false
	sightings.standstill.finish_credits()
	scanner.wait_seconds = maxf(scanner.wait_seconds,8.0)
	desk.set_process_input(true)
	desk.show()
	_refresh()
	save()

func _input(event: InputEvent) -> void:
	if not desk or finale.active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event.device != InputEvent.DEVICE_ID_EMULATION:
		mouse_motion += event.relative
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE:
		desk.toggle_pause()
		return
	if not active:
		return
	if event.keycode == KEY_M and desk.page in ["","map"]:
		desk.show_document("map", state)
	elif event.keycode in [KEY_J,KEY_TAB] and desk.page in ["","slip"]:
		desk.show_document("slip",state)
	elif not desk.is_blocking():
		match event.physical_keycode:
			KEY_E: _action("interact")
			KEY_C: _action("camera")
			KEY_B: _action("horn")
			KEY_L: _action("spot")
			KEY_G: _action("read_fire_plate")
			KEY_V: _action("cab_heat")
			KEY_R: _action("radio")
			KEY_T: _action("talk_in")
			KEY_H: desk.show_document("help",state)

func _action(id: String) -> void:
	if finale.active:
		return
	if id.begins_with("debug:"):
		story_debug.action(id)
		return
	match id:
		"horn":
			if active and rig.in_cab and not desk.is_blocking(): rig.horn_tap = .18
		"confirm_yard_recovery":
			if active and desk.page == "yard_recovery":
				_recover_to_yard()
		"guidance":
			desk.road_note = _road_note()
			desk.show_document("guidance",state)
		"play":
			rig.get_camera().make_current()
			title_light.visible = false
			if not active:
				active = true
				if not saved_data.is_empty():
					var title_terms: Dictionary = desk.term_notes.seen.duplicate()
					_restore(saved_data)
					desk.term_notes.seen.merge(title_terms)
				else:
					sightings.restore({},county)
					_prepare_offers()
					say("hail")
					if _show_action_prompts():
						speaker += "  ·  " + ("TAP RADIO TO ANSWER" if desk.is_touch_mode() else "PRESS R TO ANSWER")
					save()
			desk.start_play()
		"title":
			picture.material.set_shader_parameter("operator_frost",0.0)
			save()
			title_camera.make_current()
			title_light.visible = true
			get_tree().physics_frame.connect(_frame_parked_truck,CONNECT_ONE_SHOT)
		"radio":
			if rig.get_status().in_cab:
				desk.show_document("radio",state)
			else:
				show_message("BRANDT","The county radio is in the cab.")
		"rotation": _take_rotation()
		"guided_rotation":
			if TutorialTow.awaiting_contract(self):
				_take_rotation(true)
		"take_side":
			var extra := _side_offer()
			if not extra.is_empty():
				accept(extra,true)
		"tutorial_tow":
			if TutorialTow.available(self):
				survey.tracked_lead = ""
				accept(TutorialTow.ticket(1001 + completed + pending_slips.size()))
		"toggle_lead":
			if _can_track_lead():
				if survey.tracked_lead.is_empty():
					survey.tracked_lead = campaign.chapter()
					if rig.in_cab and not fuel_can.needed(self) and not fuel_can.en_route():
						if casework.lead_site().is_empty() and case_lock().is_empty():
							speak("DISPATCH",casework.lead_instruction())
						else:
							_directions()
					else:
						show_message("BRANDT","Marked %s as my next stop. %s" % [casework.lead_label(),casework.lead_instruction()])
				else:
					survey.tracked_lead = ""
					show_message("BRANDT","I'll leave that lead on file." if job.is_empty() else "Back to slip %04d." % int(job.number))
				save()
		"report_unit","take_case","ask_farm","report_farm","report_detail","report_notes":
			_radio_case(id)
		"take_detail","talk_tou":
			if _radio_contact().get("id") == id:
				match id:
					"take_detail": accept(campaign.ticket(1001 + completed + pending_slips.size()))
					"talk_tou": desk.show_document("passenger",state)
		"tou_0","tou_1","tou_2","tou_3","tou_4","tou_5","tou_6","tou_7":
			if _radio_contact().get("id") == "talk_tou":
				var choice := int(id.right(1))
				if choice not in campaign.asked:
					campaign.asked.append(choice)
				speak("TOU",Campaign.QUESTIONS[choice][1])
				save()
		"mail_reply_menu":
			if Route2Mail.can_reply(job) and rig.in_cab:
				desk.show_document("mail_reply",state)
		"mail_reply_road","mail_reply_twice","mail_reply_mail":
			if rig.in_cab:
				route2.handle_reply(self,id)
		"standstill_accept":
			if rig.in_cab:
				sightings.standstill.accept_offer(self)
		"standstill_defer":
			if rig.in_cab and sightings.standstill.can_offer(self):
				_take_rotation()
		"pencil_mark":
			if desk.page == "map" and desk.pencil_open and not desk.glance and plat_pencil.write(desk.pencil_tool,desk.pencil_point,
					plat_pencil.TOWN_PICK_RADIUS if desk.town_sheet else plat_pencil.PICK_RADIUS):
				save()
		"mark_sketch":
			if book_read and desk.page == "field":
				survey.record("sketch",rig.odo)
				desk.show_document("map",state)
				save()
		"talk_in":
			if rig.get_status().in_cab:
				_directions()
			else:
				show_message("BRANDT","Use the radio in the cab.")
		"impound_prev","impound_next":
			if desk.page == "impound_register":
				impound_book.turn(1 if id == "impound_next" else -1)
		"impound_index":
			if desk.page == "register_card":
				desk.show_document("impound_register",state)
		"impound_0","impound_1","impound_2":
			var rows: Array = impound_book.visible_cards()
			var index := int(id.right(1))
			if desk.page == "impound_register" and index < rows.size():
				yard_card = rows[index]
				_refresh()
				desk.show_document("register_card",state)
		"west_accept","west_sign_pickup","west_sign_release","west_archive","west_archive_prev","west_archive_next","west_current":
			if west_orders.press(self,id):
				_refresh()
				save()
		"take_visit":
			if mode == "available" and rig.in_cab:
				_prepare_offers()
				if not visit_offer.is_empty():
					accept(visit_offer.duplicate())
		"pass_visit","report_visit":
			if _radio_contact().get("id") == id:
				_close_visit(id == "report_visit")
		"read_fire_plate": _read_fire_plate()
		"interact": _interact()
		"spot":
			if active and rig.in_cab and account.owns("lamps") and not desk.is_blocking():
				rig.spot_on = not rig.spot_on
				rig.show_note("Pillar spot · aim with your view." if rig.spot_on else "Pillar spot off.",3.0)
				save()
		"camera":
			if active and not desk.is_blocking() and rig.in_cab:
				rig.toggle_driving_view()
				save()
		"fax": _file_invoice()
		"read_field":
			if book_read or (held and not bay_locked and not rig.in_cab and _near(BAY,4.8)):
				_read_book()
		"return_deputy_call":
			if _deputy_callback() and desk.page == "custody" and rig.in_cab and rig.is_stopped():
				desk.show_document("deputy_call",state)
				speak("KOWALSKI","Brandt, one more thing about Thirty-eight. Did you go through the pickup?")
		"told_open","told_closed":
			if _deputy_callback() and desk.page == "deputy_call" and rig.in_cab:
				survey.custody_reply = id
				desk.dismiss()
				speak("KOWALSKI","All right. If there’s a thermos in there, leave it where he can reach it." if id == "told_open" else "All right. He always locked the passenger side first. Habit of his.")
				save()
		"cab_heat":
			if active and rig.in_cab and rig.is_stopped():
				desk.show_document("cab_heat",state)
		"blower_off","blower_low","blower_high","window_latch":
			if desk.page == "cab_heat" and rig.in_cab and rig.is_stopped():
				if id == "window_latch":
					rig.climate.cracked = not rig.climate.cracked
				else:
					rig.climate.blower = ["blower_off","blower_low","blower_high"].find(id)
				save()
		"settings_anchors":
			rig.assist = not rig.assist
			rig.update_highlight()
			_save_options()
		"settings_tow_guidance":
			job.erase("guided")
			tow_guidance = not tow_guidance
			_save_options()
		"settings_prompts":
			var order := ["auto","on","off"]
			action_prompts = order[(order.find(action_prompts) + 1) % order.size()]
			_save_options()
		"settings_30","settings_60":
			Engine.max_fps = 30 if id == "settings_30" else 60
			_save_options()
		"scanner_highway","scanner_garage","scanner_sheriff","scanner_off":
			if rig.in_cab and desk.scanner_open and scanner.tune(id.trim_prefix("scanner_"),account.owns("scanner")):
				audio.stop_scanner()
				if speaker.begins_with("SCANNER  /  "): sub_time = 0
				save()
		"tank_main","tank_reserve": nozzle.select_tank(self,id)
		"buy_rollback","buy_aux_tank","buy_reserve_fuel","buy_second_winch","buy_west_hold","buy_west_lot","buy_yard_pump","buy_mirrors","buy_lamps","buy_chains","buy_snatch_block","buy_scanner","service_winch","buy_fuel":
			if parts.purchase(self,id):
				if id in ["buy_fuel","buy_reserve_fuel"]:
					audio.rig_effect("lift")
				elif id == "service_winch":
					audio.rig_effect("ratchet")
				else:
					audio.effect("fax")
				save()
		"roadside_fuel":
			if fuel_can.request(self):
				save()
		"quit":
			save()
			get_tree().quit()
		_:
			if active and rig.in_cab and id.begins_with("sighting:"):
				var reply := sightings.report(id.trim_prefix("sighting:"),self)
				if not reply.is_empty():
					speak("DISPATCH",reply)
					save()
	_refresh()

func _save_options() -> void:
	if not test_session and not story_debug.enabled:
		var preferences := ConfigFile.new()
		preferences.set_value("rig","suggested_anchors",rig.assist)
		preferences.set_value("cab","fps",Engine.max_fps)
		preferences.set_value("cab","action_prompts",action_prompts)
		preferences.set_value("cab","tow_guidance",tow_guidance)
		if preferences.save(OPTIONS_FILE) != OK:
			push_warning("Could not save cab settings")
	save()

func _show_action_prompts() -> bool:
	if action_prompts == "on": return true
	if action_prompts == "off": return false
	return completed < 3 or job.get("first_ridge",false)

func _advance_shift_clock(dt: float) -> void:
	shift_seconds += dt
	fuel_can.advance(self,dt)

func at_office() -> bool:
	return not rig.in_cab and County.Sites.inside_office(rig.foot) and _near(FAX,2.9)

func at_pump() -> bool:
	return not rig.in_cab and (_near(PUMP_ISLANDS[0],4.5) or _near(PUMP_ISLANDS[1],4.5))

func _open_nozzle(at_esker: bool) -> void:
	nozzle.open(at_esker)
	_refresh()
	desk.show_document("bulk_pump",state)

# Diesel meters write the shift about once a second while fuel moves.
func _save_soon(dt: float) -> void:
	save_timer += dt
	if save_timer >= 1.0: save()

func truck_in_yard() -> bool:
	var at: Vector3 = rig.get_truck_position()
	return rig.is_stopped() and county.yard_contains(Vector2(at.x,at.z))

func can_refuel() -> bool:
	if at_office():
		return truck_in_yard()
	return at_pump() and rig.is_stopped() and rig.get_truck_position().distance_to(PUMP) < 15.0

func _switch_reason() -> String:
	if mode != "available" or not job.is_empty() or rig.loaded or rig.is_chocked():
		return "Finish the open ticket before changing trucks."
	if fuel_can.en_route():
		return "Wait for the plow with the fuel can."
	if not truck_in_yard(): return "Bring the other truck back to the yard first."
	return ""

func fit_equipment() -> void:
	rig.tire_chains = account.owns("chains")
	rig.snatch_block = account.owns("snatch_block") and not rig.rollback_active
	rig.second_winch = account.owns("second_winch") and not rig.rollback_active
	rig.fit_reserve(account.owns("aux_tank") and not rig.rollback_active)
	rig.body.heated_mirrors = account.owns("mirrors")
	rig.body.fit_lamps(account.owns("lamps"))
	var extend_lot: bool = account.owns("west_lot")
	var moved_fence: bool = county.west_lot_open != extend_lot
	county.fit_yard(account.owns("yard_pump"),extend_lot,account.owns("west_hold"))
	sync_west_bay()
	if moved_fence:
		_display_storage()
	if not account.owns("lamps"):
		rig.spot_on = false

func sync_west_bay() -> void:
	if is_instance_valid(county.west_bay): county.west_bay.sync(self)

func _prepare_offers() -> void:
	visit_offer = {}
	if mode == "available":
		var issued := completed + pending_slips.size()
		visit_offer = CountyVisits.offer(dispatch_seed,slips+pending_slips,issued,declined_visit)
		# A late report can match a tow already waiting on the radio.
		# Move that car to the separate sheriff's order, including on Continue.
		var waiting_key: String = rotation_offer.get("aftermath_key","")
		if sightings.aftermath.get(waiting_key,{}).get("reported",false):
			rotation_offer = {}
		if rotation_offer.is_empty() and campaign.stage >= 2:
			rotation_offer = sightings.recovery_offer(issued,county,account.owns("snatch_block"),campaign.stage == Campaign.ORDER.size(),account.owns("second_winch"),true)
		if rotation_offer.is_empty():
			rotation_offer = Dispatch.ordinary(issued,dispatch_seed,slips + pending_slips,account.owns("snatch_block"),account.owns("second_winch"),sightings.is_departed())
			stamp_ticket(rotation_offer)
		else:
			# A case may have used the next blank on the clipboard.
			rotation_offer.number = 1001 + issued
		if rig.rollback_active and not RollbackDeck.supports(rotation_offer):
			if fleet.alternate_offer.is_empty():
				fleet.alternate_offer = Dispatch.ordinary(issued,dispatch_seed,slips + pending_slips,false,false,sightings.is_departed())
				stamp_ticket(fleet.alternate_offer)
			fleet.alternate_offer.number = 1001 + issued
		else:
			fleet.alternate_offer = {}
		if case_offer.is_empty():
			match survey.pending_order():
				"hold":
					case_offer = Dispatch.hold_ticket(issued,audio.lines,true)
					case_offer.point = county.survey_point
					case_offer.angle = county.survey_yaw
					stamp_ticket(case_offer)
				"looksee": case_offer = Dispatch.looksee(issued)
		if not case_offer.is_empty():
			case_offer.number = 1001 + issued
	_sync_waiting_hazard()

func stamp_ticket(ticket: Dictionary) -> void:
	if ticket.get("kind") not in ["hazard","hold"] or ticket.get("untaped",false) or ticket.has("checked_tape") or ticket.has("recovery"):
		return
	var road := str(ticket.get("road",ticket.get("location",""))).get_slice(" · ",0)
	ticket.checked_tape = Rig.Scene.Tape.write(road,str(ticket.get("vin","")).hash(),shift_seconds,ticket.kind == "hold")
	if ticket.has("sheriff_order"):
		ticket.checked_tape.deputy = "Pelz"
		ticket.checked_tape.badge = "412"

func _offered_rotation() -> Dictionary:
	if rig.rollback_active and not fleet.alternate_offer.is_empty():
		return fleet.alternate_offer
	return rotation_offer

func _sync_waiting_hazard() -> void:
	var offer := _offered_rotation()
	if offer.get("site") == "fire_hall":
		county.fire_bay.apron_clear = false
	var waiting: bool = offer.get("kind") == "hazard" and not offer.has("aftermath_key") and offer.get("recovery") not in ["semi","milk"]
	var point: Vector3 = county.resolve_point(offer.point) if waiting else Vector3.ZERO
	if is_instance_valid(waiting_hazard):
		if waiting and waiting_hazard.get_meta("offer_pose") == [offer.vin, point, offer.angle]:
			return
		waiting_hazard.hide()
		waiting_hazard.queue_free()
		waiting_hazard = null
	if waiting:
		waiting_hazard = rig.store_vehicle(offer.route,point,offer.angle,offer)
		waiting_hazard.set_meta("offer_pose",[offer.vin, point, offer.angle])

func _side_offer() -> Dictionary:
	if not active or not rig.in_cab or mode != "available" or sightings.standstill.is_active() or fuel_can.needed(self) or fuel_can.en_route():
		return {}
	var issued := completed + pending_slips.size()
	var extra := sightings.reported_recovery(issued,account.owns("snatch_block"),account.owns("second_winch"),rotation_offer.get("aftermath_key",""))
	if not extra.is_empty():
		extra.choice_label = "Take reported tow"
		if rig.rollback_active and not RollbackDeck.supports(extra):
			extra.dispatch = "Wrecker required. " + str(extra.dispatch)
	elif issued in [2,3]:
		extra = Dispatch.early_ridge(issued,dispatch_seed,slips+pending_slips,_offered_rotation())
		if not extra.is_empty():
			stamp_ticket(extra)
	return extra

func _take_rotation(guided := false) -> void:
	if not rig.in_cab or mode != "available" or sightings.standstill.is_active():
		return
	_prepare_offers()
	if _can_track_lead() and survey.tracked_lead.is_empty():
		campaign.calls_past_lead += 1
	survey.defer_order()
	if guided:
		_offered_rotation()["guided"] = true
	accept(_offered_rotation())

func _favor_request() -> String:
	var chapter := campaign.chapter()
	if (chapter == "unit" and survey.notes.has("unit")) or (chapter == "farm" and survey.notes.has("house")):
		return casework.lead_instruction()
	return Campaign.FAVOR_REQUESTS[chapter]

func _dispatch_lead_briefing() -> String:
	if not _can_track_lead():
		return Campaign.LEADS.get(campaign.chapter(),"") if mode == "available" and case_due() else ""
	var unpaid := not casework.lead_site().is_empty()
	var label := "Optional unpaid favor" if unpaid else "Optional county case"
	var words := _favor_request() if unpaid else casework.lead_instruction()
	if not survey.tracked_lead.is_empty():
		return "Tracking %s. %s" % [casework.lead_label(),casework.lead_instruction()]
	match campaign.reminder_level():
		2: return "%s / %s Track the lead for directions to your next step." % [label,casework.lead_instruction()]
		1: return "%s / %s %s" % [label,words,"Track this stop to follow up on the survey case." if unpaid else "Track this call to pick up the case."]
	return "%s / %s" % [label,words]

func _check_lead_reminder(elapsed: float) -> void:
	if sightings.standstill.is_active() or not rig.in_cab or fuel_can.needed(self) or fuel_can.en_route() or not survey.tracked_lead.is_empty() or not _can_track_lead():
		return
	if not rig.is_stopped():
		campaign.lead_drive_seconds += elapsed
	if speech_busy() or not sightings.active.is_empty() or (campaign.calls_past_lead == 0 and campaign.lead_drive_seconds < 120):
		return
	var level := campaign.reminder_level()
	if level <= campaign.last_reminder:
		return
	campaign.last_reminder = level
	var words := casework.lead_instruction()
	if not casework.lead_site().is_empty():
		match level:
			0: words = "Small favor if you’re out that way. " + _favor_request()
			1: words = "Still have that unpaid stop at %s. Track it on the radio and I’ll talk you in." % casework.lead_label()
			2: words = "If you want to follow up on the county case, here’s your next step. " + words
	else:
		words = "County case is still open. " + words
	speak("DISPATCH",words)
	save()

func case_due() -> bool:
	return campaign.due() and not _case_slip_pending(campaign.chapter())

func _case_slip_pending(chapter: String) -> bool:
	return pending_slips.any(func(slip): return slip.get("case_id") == chapter)

func _story_next_step() -> String:
	var chapter := campaign.chapter()
	if chapter.is_empty():
		if sightings.finale_finished():
			return "Regular dispatch jobs are still available."
		if sightings.is_departed():
			return "Stay parked while dispatch clears county units."
		if sightings.standstill.is_active():
			return sightings.standstill.hint_instruction(self)
		return "Case slips filed. Answer Arlene on the cab radio to meet at Esker Fuel & Food, or stay on rotation."
	var on_case := _current_case_id() == chapter
	if _case_slip_pending(chapter) or (on_case and mode in ["return","invoice"] and _filing_blocker().is_empty()):
		return "File your completed case slip at the yard fax."
	if on_case or survey.tracked_lead == chapter:
		return "See Directions & next action to follow the case."
	var remaining := campaign.slips_until_lead()
	if remaining > 0:
		return "File %d more regular job %s at the yard fax for the next lead." % [remaining,"slip" if remaining == 1 else "slips"]
	return "A case lead is waiting. Check the cab radio."

func _can_track_lead() -> bool:
	if not case_due():
		return false
	if campaign.chapter() == "unit":
		return not held and job.get("kind") != "hold"
	if campaign.chapter() == "farm":
		return job.get("id") != "n5104"
	return job.get("case_id","") != campaign.chapter()

func finish_favor(chapter: String) -> void:
	# Resume the paying ticket, or keep an independent stop marked through the radio call.
	if mode != "available" and survey.tracked_lead == chapter and casework.lead_site().is_empty():
		survey.tracked_lead = ""

func _radio_contact() -> Dictionary:
	if not rig.in_cab:
		return {}
	# Finish the explicitly selected survey stop even if a paid visit has its own radio contact.
	if survey.tracked_lead == "unit" and case_due() and survey.can_report_unit():
		return {"id":"report_unit","label":"Report Unit 38 and rod case"}
	if Route2Mail.can_reply(job):
		return {"id":"mail_reply_menu","label":"Route 2 wagon"}
	if mode == "fieldwork" and job.get("kind") == "field_visit":
		if int(job.visit_step) >= 2:
			return {"id":"report_visit","label":CountyVisits.CHECKS[job.id].report}
		return {"id":"pass_visit","label":"Return visit to county"}
	if campaign.chapter() == "unit" and case_due() and survey.can_report_unit():
		return {"id":"report_unit","label":"Report Unit 38 and rod case"}
	if not case_lock().is_empty():
		return {}
	var report := casework.report_label(campaign.chapter())
	if case_due() and mode == "available" and not report.is_empty():
		return {"id":"report_notes","label":report}
	if not survey.pending_order().is_empty() and mode == "available":
		if survey.pending_order() == "hold":
			return {"id":"take_case","label":"Meet Kowalski at Unit 38"}
		return {"id":"take_case","label":"Take the N5104 look-see"}
	if campaign.chapter() == "farm" and case_due() and survey.can_request_farm() and report.is_empty():
		return {"id":"ask_farm","label":"Ask about N5104 Kolpack"}
	if mode == "fieldwork" and job.get("id") == "n5104" and survey.notes.has("house") and survey.notes.has("farm_ring"):
		return {"id":"report_farm","label":"Report the empty Hoffmann place"}
	return casework.contact()

func case_needs_wrecker() -> bool:
	if mode != "available" or not rig.rollback_active: return false
	var detail := case_offer
	if detail.is_empty() and case_due() and Campaign.DETAILS.has(campaign.chapter()):
		detail = campaign.ticket(1001 + completed + pending_slips.size())
	return not RollbackDeck.supports(detail)

func case_lock() -> String:
	if mode != "available":
		return ""
	if case_needs_wrecker():
		if campaign.chapter() == "mail":
			return Route2Mail.WRECKER_ONLY_LINE
		return "Collect the wrecker at Brandt’s yard for this call."
	if campaign.chapter() == "unit":
		if survey.pending_order() != "hold":
			return ""
		# Keep a custody order already issued on an older rig's original terms.
		if case_offer.get("kind") == "hold" and not case_offer.get("heavy_recovery",false):
			return ""
	elif not case_due():
		return ""
	var part := campaign.required_equipment()
	return campaign.equipment_note() if not part.is_empty() and not account.owns(part) else ""

func _radio_case(id: String) -> void:
	if _radio_contact().get("id") != id:
		return
	match id:
		"report_unit":
			survey.unit_reported = true
			survey.tracked_lead = ""
			survey.hold_order = "offered"
			speak("DISPATCH","Copy. Prints stop in open snow. Nothing from Tou on the county channel. Kowalski opened TC-96-031. Call for her hold when you’re clear.")
		"ask_farm":
			survey.farm_order = "offered"
			speak("DISPATCH","Hoffmann place. Milk hauler says every light is on. He knocked twice. I can give you the look-see when you’re free.")
		"take_case":
			_prepare_offers()
			if rig.rollback_active and not RollbackDeck.supports(case_offer):
				accept(case_offer)
				return
			if survey.pending_order() == "hold":
				survey.hold_order = "accepted"
			else:
				survey.farm_order = "accepted"
			accept(case_offer)
		"report_farm","report_detail","report_notes":
			if id == "report_notes":
				# Issue the usual field-service slip against the operator's observations.
				# The paid order and its fax are still recorded once, in order.
				var issued := completed + pending_slips.size()
				if campaign.chapter() == "farm":
					survey.farm_order = "accepted"
					case_offer = {}
					job = Dispatch.looksee(issued)
				else:
					job = campaign.ticket(1001 + issued)
				_start_fieldwork()
			record_visit()
			if job.get("id") == "n5104":
				survey.farm_reported = true
				speak("DISPATCH","Copy. Supper on the table and the car gone. I’ll let the milk hauler know. Fax it when you’re in.")
			else:
				speak("DISPATCH",job.report)
			_clear_field_job()
	_prepare_offers()
	save()

func accept(ticket: Dictionary, side_call := false) -> void:
	if rig.rollback_active and not RollbackDeck.supports(ticket):
		if ticket.get("case_id") == "mail":
			speak("DISPATCH",Route2Mail.WRECKER_ONLY_LINE)
		else:
			speak("DISPATCH","Bring the wrecker for that one. I’ll hold the order while you change trucks at the yard.")
		return
	if side_call:
		survey.defer_order()
	job = ticket
	if job.has("aftermath_key"):
		sightings.claim_recovery(job)
	if not fleet.alternate_offer.is_empty() and job == fleet.alternate_offer:
		fleet.alternate_offer = {}
		_sync_waiting_hazard()
	elif (not side_call and not job.has("case_id") and not job.has("sheriff_order") and not TutorialTow.matches(job) and job.kind in ["ditch","hazard","passenger"]) \
			or (job.get("case_id") == "angie" and rotation_offer.get("vin") == job.vin):
		rotation_offer = {}
		_sync_waiting_hazard()
	if job == case_offer:
		case_offer = {}
	_start_fieldwork()
	var call_text: String = job.dispatch
	if job.has("aftermath_key") and sightings.is_departed():
		call_text += " That one was on Jess’s sheet before we parked. Sheriff still wants it in storage."
	if not survey.tracked_lead.is_empty() and not casework.lead_site().is_empty():
		call_text += " I’ll hold that pickup for you. Your next stop is still %s." % casework.lead_label()
	speak("DISPATCH",call_text)
	speaker = "DISPATCH  ·  CONTRACT %d ACCEPTED" % job.number
	if _show_action_prompts():
		speaker += "  ·  " + ("TAP DIRECTIONS" if desk.is_touch_mode() else "T FOR DIRECTIONS")
	save()

func _close_visit(reported: bool) -> void:
	var row: Dictionary = CountyVisits.CHECKS[job.id]
	if reported:
		record_visit()
		_clear_field_job()
		speak("DISPATCH",row.ack)
	else:
		declined_visit = int(job.visit_round)
		job = {}
		mode = "available"
		speak("DISPATCH","Copy, I'll pass that check along. Your regular tow is still on the board.")
	visits.sync(job)
	_prepare_offers()
	_refresh()
	save()

func _start_fieldwork() -> void:
	mode = "fieldwork"
	if not _can_track_lead():
		survey.tracked_lead = ""
	if survey.tracked_lead.is_empty():
		_set_route_cue({})
		requested_stop = ""
	dispatch_odo = rig.get_status().odo
	pickup_odo = dispatch_odo
	drop_odo = dispatch_odo
	pickup_time = ""
	drop_time = ""
	talked = false
	talked_twice = false
	seconds_worked = 0.0
	if job.kind == "hold":
		signed_card = false
		packed_tripod = false
	if job.kind not in ["looksee","field_visit"]:
		rig.start_job(job.kind,county.resolve_point(job.point),job.angle,job)
	else:
		rig.end_job()
	_place_pickup_triangle()
	if Route2Mail.active(job):
		Route2Mail.state(job)
		route2.sync_visuals(self)
	else:
		route2.clear_visuals()
	sync_survey_scene()
	visits.sync(job)

func _restart_on_recovery() -> bool:
	return mode in ["fieldwork","haul"] or (job.get("case_id") == "ride" and not campaign.released)

func _can_recover_to_yard() -> bool:
	var truck: Vector3 = rig.get_truck_position()
	var operator: Vector3 = rig.get_player_position()
	return not county.inside_yard_gate(Vector2(truck.x,truck.z)) or not county.inside_yard_gate(Vector2(operator.x,operator.z))

func _recover_to_yard() -> void:
	if not _can_recover_to_yard():
		desk.dismiss()
		return
	casework.leave_tower()
	sightings.finish(self,true)
	if sightings.standstill.is_active():
		sightings.standstill.release_attempt(self)
	fuel_can.reset()
	var unpaid := account.pay_yard_recovery()
	if Route2Mail.active(job) and route2.on_yard_recovery(self):
		var fee_note := "You and the wrecker are back at Brandt’s yard. Yard tow $%.2f." % ShopAccount.YARD_RECOVERY_PRICE
		if unpaid > 0.0:
			fee_note += " $%.2f on account." % unpaid
		desk.start_play()
		if protected_sub or not speech_queue.is_empty():
			rig.show_note(fee_note, 6.0)
		else:
			show_message("COUNTY GARAGE",fee_note)
		save()
		return
	rig.recover_to_yard(SPAWN,-PI/2)
	var message := "You and the wrecker are back at Brandt’s yard."
	if _restart_on_recovery():
		if job.get("case_id") == "ride":
			campaign.evidence.erase("passenger")
			casework.reset_tou_boarding()
		job.erase("angie_return_time")
		_start_fieldwork()
		message += " Contract %04d restarts at the original call." % job.number
	message += " Yard tow $%.2f." % ShopAccount.YARD_RECOVERY_PRICE
	if unpaid > 0.0:
		message += " $%.2f on account." % unpaid
	desk.start_play()
	if protected_sub or not speech_queue.is_empty():
		rig.show_note(message, 6.0)
	else:
		show_message("COUNTY GARAGE",message)
	save()

func _route_stop() -> String:
	if sightings.standstill.is_active(): return "forecourt"
	if not survey.tracked_lead.is_empty(): return "favor/" + survey.tracked_lead + "/" + casework.lead_site()
	if mode == "available": return "fax" if not pending_slips.is_empty() else ""
	var leg := "rider" if job.get("kind") == "passenger" and rig.phase == "passenger" else mode
	return "%d/%s" % [int(job.get("number",0)),leg]

func _set_route_cue(note: Dictionary) -> void:
	route_cue = note.get("next_instruction","")
	route_maneuver = note.get("maneuver","")

func _directions() -> void:
	_set_route_cue({})
	requested_stop = ""
	if fuel_can.en_route():
		speak("DISPATCH",fuel_can.eta_text())
		return
	if fuel_can.needed(self):
		speak("DISPATCH",rig.reserve_hint() if rig.reserve_fuel > .0001 else "Duane can bring diesel. Request a fuel can on the cab radio.")
		return
	var note := _road_note()
	if not note.is_empty():
		requested_stop = _route_stop()
		_set_route_cue(note)
		speak("DISPATCH",note.instruction)
	elif mode == "available":
		speak("DISPATCH","Standing by when you're ready to take the contract.")

func sync_survey_scene() -> void:
	var landmarks := campaign.landmarks()
	if job.has("angie_return_time"): landmarks.append("angie")
	county.set_case_landmarks(landmarks)
	county.release_card_out = casework.returning_tou()
	var summer: bool = job.get("kind") == "passenger" and rig.phase == "passenger"
	rig.set_survey_passenger(summer or (campaign.evidence.has("passenger") and not campaign.released),summer)
	county.set_survey_pickup_parked(not held and not campaign.released and job.get("kind") != "hold")
	county.set_tripod_collected(held or packed_tripod or campaign.released)
	county.set_rod_case_read(survey.notes.has("rod"))

func _place_pickup_triangle() -> void:
	if is_instance_valid(pickup_triangle):
		pickup_triangle.hide()
		pickup_triangle.queue_free()
	pickup_triangle = null
	if mode != "fieldwork" or rig.phase != "scene" or job.has("case_id") or job.get("kind") not in ["ditch","hazard","passenger"]:
		return
	var car := Vector2(rig.job_site.x,rig.job_site.z)
	var road := current_road_map().nearest_section(car)
	if road.is_empty(): return
	var outward: Vector2 = car-road.point
	if outward.length() < 7.7: return
	var edge: Vector2 = road.point+outward.normalized()*5.2
	var axis: Vector2 = road.section.b-road.section.a
	pickup_triangle = Rig.Scene.pickup_triangle(world,county.surface_point(Vector3(edge.x,0,edge.y)),atan2(axis.x,axis.y))

func _pickup_talk_in() -> String:
	if rig.phase != "scene" or not is_instance_valid(pickup_triangle): return ""
	var edge := pickup_triangle.global_position
	if rig.flat_distance(rig.get_player_position(),edge) > 65.: return ""
	var offset := Vector2(rig.job_site.x-edge.x,rig.job_site.z-edge.z)
	var direction := RoadDirections.cardinal(offset)
	var feet := maxi(5,roundi(offset.length()*3.28084/5.)*5)
	var where := str({"tree":" up in the trees","roof":" on the roof","ice":" out on the ice"}.get(job.get("recovery",""),""))
	return "Look for the red triangle on the %s shoulder. The car is about %d feet beyond it%s." % [direction,feet,where]

func _arrival_talk_in() -> void:
	if casework.returning_tou() and rig.in_cab and not speech_busy() and not job.get("tou_yard_arrival",false):
		var truck: Vector3 = rig.get_truck_position()
		if county.inside_yard_gate(Vector2(truck.x,truck.z)):
			job.tou_yard_arrival = true
			speak("TOU","There’s Thirty-eight in EVIDENCE HOLD, by the office. Park out front. My release is on the corner chain post.")
			return
	if mode != "fieldwork" or not rig.in_cab or speech_busy() or not survey.tracked_lead.is_empty(): return
	if rig.phase == "passenger" and not job.get("rider_called_turn",false):
		var words := Rides.local_approach(job,rig.get_truck_position())
		if not words.is_empty():
			job.rider_called_turn = true
			speak("DRIVER",words)
	elif rig.phase == "scene" and not job.get("called_shoulder",false):
		var words := _pickup_talk_in()
		if not words.is_empty():
			job.called_shoulder = true
			speak("DISPATCH",words)

func _survey() -> void:
	var pos: Vector3 = rig.get_truck_position()
	owners.survey(self)
	RoadsideMemory.survey(self)
	if rig.in_cab and ((not requested_stop.is_empty() and requested_stop == _route_stop()) or (TutorialTow.matches(job) and mode in ["fieldwork","haul","return"])):
		_set_route_cue(_road_note())
	_arrival_talk_in()
	if received_pool_car and pos.distance_to(received_pool_car.global_position)>190 and not _near(received_pool_car.global_position,190):
		_set_pool_receipt({})
	if received_freight and pos.distance_to(received_freight.global_position)>190 and not _near(received_freight.global_position,190):
		received_freight.queue_free()
		received_freight = null
	if campaign.released and not campaign.evidence.has("unit_departed") and pos.distance_to(BAY) > 140 and not _near(BAY,140):
		campaign.evidence["unit_departed"] = rig.odo
		_display_storage()
		save()
	var street := current_road_map().driven_road(Vector2(pos.x,pos.z))
	if not street.is_empty() and not street in roads_driven:
		roads_driven.append(street)
	if completed >= 2 and not plow_heard and pos.distance_to(SPAWN) > 110 and sightings.active.is_empty() and not sightings.standstill.is_active():
		plow_heard = scanner.plow_call(self)
	if mode == "return" and (pos.distance_to(SPAWN) < 27 or _near(FAX,4.4)):
		mode = "invoice"
		save()

func _near(point: Vector3, radius: float) -> bool:
	var diff: Vector3 = rig.get_player_position()-point
	return Vector2(diff.x,diff.z).length() < radius

func is_facing(point: Vector3, radius: float) -> bool:
	if not _near(point,radius):
		return false
	var cam := world_view.get_camera_3d()
	if not cam:
		return true
	var d := Vector2(point.x-cam.global_position.x,point.z-cam.global_position.z)
	var axis := -cam.global_basis.z
	return d.length() < 1.45 or d.normalized().dot(Vector2(axis.x,axis.z).normalized()) > 0.30

func _site_action() -> String:
	if mode == "fieldwork" and job.get("kind") == "passenger" and rig.phase == "passenger" and rig.is_stopped():
		if Rides.at_drop(job,rig.get_truck_position()) and (rig.in_cab or is_facing(rig.passenger_step(),2.3)):
			return "let_out"
	if casework.tower_height >= 0.0:
		return casework.tower_action()
	if rig.reserve_valve_in_reach(): return "reserve_valve"
	if rig.in_cab or rig.at_dry_rig_door():
		return ""
	if route2.at_intake(self):
		return "mail_intake"
	var west_site := west_orders.site_action(self)
	if not west_site.is_empty(): return west_site
	if is_instance_valid(fleet.model) and is_facing(fleet.door(),2.45):
		return "fleet_door"
	if rig.ems_partner and rig.phase != "scene" and is_facing(rig.ems_partner.position,3.3):
		return "cot_inside"
	if CountyVisits.step_in_reach(self):
		return "visit_stop"
	var detail_site := casework.site()
	if not detail_site.is_empty():
		return detail_site
	if not held and not campaign.released and job.get("kind") != "hold" and is_facing(county.survey_door_point(),3.3):
		return "unit"
	if is_facing(county.rod_case_point(),3.0):
		return "rod"
	for item: String in ["house","farm_ring"]:
		if is_facing(county.story_point(item),3.2):
			return item
	# A driver standing by the bumper can share the tow eye's interaction area.
	if rig.phase in ["cable","rigged"] and rig.action_id() in ["attach","unhook","winch"]:
		return ""
	if mode == "fieldwork" and job.get("kind") == "hold":
		if not packed_tripod and is_facing(county.hold_tripod_point(),3.9):
			return "tripod"
		if is_facing(rig.get_witness_position(),4.3):
			return "sign" if not signed_card else "deputy"
	elif mode == "fieldwork" and job.get("kind") == "passenger" and rig.phase == "scene" and is_facing(rig.get_witness_position(),3.9):
		return "offer_ride"
	elif mode == "fieldwork" and (job.get("kind") == "ditch" or rig.semi or rig.tanker) and not talked and is_facing(rig.get_witness_position(),3.9):
		return "driver"
	# The panel and doors can sit within reach of the fax, chain or field book.
	if rig.action_id() == "drop" or (held and _near(BAY,16.0) and rig.action_id() == "enter"):
		return ""
	if at_office() and is_facing(FAX,2.9):
		return "fax"
	if is_facing(County.Fittings.REGISTER,2.6):
		return "impound_register"
	if DieselNozzle.at_yard_nozzle(self):
		return "bulk_pump"
	if held and is_facing(county.bay_latch_point(),2.7):
		return "unlock" if bay_locked else "lock"
	if held and not bay_locked and is_instance_valid(held_pickup):
		var hinge := held_pickup.get_node("DriverDoor") as Node3D
		if hold_door_open and is_facing(hinge.to_global(Vector3(-.07,.46,1.16)),1.35):
			return "close_unit_door"
		if is_facing(held_pickup.to_global(Vector3(-.62,.85,-.18)),4.0):
			return "field"
	if is_facing(County.Dryhouse.grower_position(county),3.1):
		return "grower"
	if not owners.greeting(self).is_empty():
		return "old_customer"
	if county.inside_fuel_store(rig.foot) and is_facing(county.mai_counter_point(),2.5):
		return "mai"
	if is_facing(PUMP_ISLANDS[0],4.5) or is_facing(PUMP_ISLANDS[1],4.5):
		return "fuel"
	if rig.action_id() in ["","enter"] and rig.wipeable_mirror() >= 0:
		return "wipe_mirror"
	if rig.action_id().is_empty() and is_instance_valid(Rig.Scene.Tape.readable(rig)):
		return "checked_tape"
	if rig.action_id().is_empty() and _storage_row_in_reach() >= 0:
		return "storage_tag"
	if rig.action_id().is_empty() and not sightings.observations.inspectable(self,sightings).is_empty():
		return "inspect_sighting"
	return ""

func _chain_obstruction() -> String:
	var floor_area := County.Bay.FLOOR
	if rig.wrecker_overlaps(floor_area):
		return "Drive the wrecker clear of the chains before locking up."
	if not rig.in_cab and floor_area.has_point(Vector2(rig.foot.x, rig.foot.z)):
		return "Step outside the bay and lock the corner chain from the yard."
	return ""

func _chain_instruction() -> String:
	var obstruction := _chain_obstruction()
	return obstruction if not obstruction.is_empty() else "Lock the chain at the bay’s outside corner, then go to the office fax."

func _interact() -> void:
	var site := _site_action()
	if casework.tower_height >= 0.0 and site.is_empty():
		return
	if Casework.PROMPTS.has(site):
		casework.inspect(site)
		save()
		return
	match site:
		"mail_intake":
			route2.complete_intake(self)
			return
		"fleet_door":
			var reason := _switch_reason()
			if not reason.is_empty():
				show_message("BRANDT",reason)
			else:
				fleet.switch_trucks(self)
				_prepare_offers()
				show_message("BRANDT","Carrier keys." if rig.rollback_active else "Wrecker keys.")
		"visit_stop":
			var step := int(job.visit_step)
			if job.id == "dryhouse" and step == 0 and visits.flashes_seen < 2:
				show_message("BRANDT","Something on that wall is blinking. I'll watch for a second flash.")
				return
			var row: Dictionary = CountyVisits.CHECKS[job.id]
			speak(row.speaker if step == 1 else "BRANDT",row.observations[step])
			job.visit_step = step+1
			visits.sync(job)
			save()
		"grower":
			speak("ROMAN DUDA",County.Dryhouse.say(job,grower_visits))
			grower_visits += 1
		"inspect_sighting":
			var note := sightings.observations.inspectable(self,sightings)
			if not note.is_empty():
				sightings.observations.remember(note,true)
				show_message("BRANDT",sightings.Reports.inspection(note.kind))
				save()
		"unit","rod","house","farm_ring":
			survey.record(site,rig.odo)
			if site == "farm_ring":
				sightings.observations.remember({"key":site,"kind":site},true)
			if site in ["house","farm_ring"]:
				finish_favor("farm")
			if site == "rod":
				county.set_rod_case_read(true)
			var entry := {
				"unit":"Survey Unit 38. Engine’s running. Driver’s door wide open. Boot prints head north from the tripod.",
				"rod":"Left boot, then nothing. Open snow all around. Tou’s rod case is dry enough to write on.",
				"house":"N5104. All the lights on, the door open. Two places set for supper. Nobody answers.",
				"farm_ring":"Bare, wet ground in a circle where the Hoffmanns parked. No tire tracks across the snow."}
			show_message("BRANDT",entry[site])
		"west_order_book","west_pickup_card","west_release_card":
			west_orders.open_page(site)
			_refresh()
			desk.show_document("west_custody",state)
		"west_chain":
			west_orders.pull_chain(self)
		"tripod":
			packed_tripod = true
			county.set_tripod_collected(true)
			audio.rig_effect("ratchet")
			show_message("BRANDT","Tripod stowed. The instrument was still mounted.")
		"sign":
			signed_card = true
			pickup_time = clock()
			pickup_odo = rig.get_status().odo
			say("deputy")
			_refresh()
			desk.show_document("custody",state)
		"deputy":
			say("light" if talked_twice else "kowalski_swamp")
			talked_twice = true
		"offer_ride":
			if rig.get_truck_position().distance_to(rig.get_witness_position()) > Rides.BOARDING_RANGE:
				show_message("DRIVER","Can you bring the passenger door a little closer?")
				return
			if rig.offer_front_seat():
				pickup_time = clock()
				pickup_odo = rig.odo
				speak("DRIVER",Rides.rider(job).pickup)
		"let_out":
			if rig.let_rider_out(job):
				drop_odo = rig.odo
				drop_time = clock()
				speak("DRIVER",Rides.rider(job).arrival)
				_clear_field_job()
				rig.end_job()
				sync_survey_scene()
				_prepare_offers()
		"cot_inside":
			if rig.send_cot_inside():
				speak("EMT KIT","I’ve got the cot. I’ll take it in through the lit doors.")
		"driver":
			talked = true
			if job.has("driver_line"): speak(job.person,job.driver_line)
			else: say(job.reply)
		"fax":
			if _can_file_here() or mode in ["return","invoice"]:
				_file_invoice()
			else:
				_open_shop()
		"lock","unlock":
			if not bay_locked:
				var obstruction := _chain_obstruction()
				if not obstruction.is_empty():
					show_message("BRANDT",obstruction)
					return
			bay_locked = not bay_locked
			county.set_bay_locked(bay_locked)
			audio.rig_effect("ratchet")
			if casework.returning_tou() and not bay_locked:
				show_message("BRANDT","Chain’s open. Unit 38’s release is on the clipboard above the lock.")
			else:
				show_message("BRANDT","Bay secured. Key back on the ring." if bay_locked else "Hold bay open.")
		"close_unit_door":
			hold_door_open = false
			Rig.Scene.close_driver_door(held_pickup)
			audio.effect("door")
		"field": _read_book()
		"wipe_mirror":
			var side: int = rig.wipeable_mirror()
			if side >= 0:
				rig.body.set_mirror_ice(side,0)
				rig.show_note("Glass wiped clean.",3.0)
		"checked_tape":
			var strip := Rig.Scene.Tape.readable(rig)
			if strip:
				open_tape = strip.get_meta("imprint").duplicate()
				open_tape.plate = strip.get_meta("plate","")
				var note := sightings.observations.inspectable(self,sightings)
				if note.get("kind") in ["roadside_tape","turned_roadside"]:
					sightings.observations.remember(note,true)
				_refresh()
				desk.show_document("checked_tape",state)
				save()
		"impound_register":
			impound_book.open(stored,slips,PARKING.size(),County.Fittings.WEST_STALLS if county.west_lot_open else 0,owners.history)
			desk.show_document("impound_register",state)
		"storage_tag":
			yard_card = _storage_tag(_storage_row_in_reach())
			_refresh()
			desk.show_document("storage_tag",state)
		"bulk_pump": _open_nozzle(false)
		"reserve_valve":
			_refresh()
			desk.show_document("reserve_transfer",state)
		"old_customer": owners.greet(self)
		"mai":
			if sightings.seen.has("streetlights_out") and not mai_lot_heard and not sightings.is_departed():
				mai_lot_heard = true
				say("mai_lot")
			elif not owners.mai_story(self):
				var lines := ["Leave the truck out front. I'll hear the county radio from here.","Milk truck came through before the plow tonight. Took his coffee with him.","The pot with the orange handle is decaf. Nobody touches that one on nights."]
				speak("MAI",lines[completed % lines.size()])
		"fuel":
			if account.owns("aux_tank") and not rig.rollback_active: _open_nozzle(true)
			else: _open_shop()
		_:
			if mode == "fieldwork" and job.has("sheriff_order") and not job.has("pickup_signature") and rig.action_id()=="flare":
				show_message("DEPUTY PELZ","Check the plate and sign my transfer order first.")
				return
			if mode == "fieldwork" and job.get("case_id") == "angie" and not campaign.evidence.has("angie_consent") and rig.action_id() == "flare":
				show_message("BRANDT","The owner’s on the porch. I need her signature before I hook this car.")
				return
			if mode == "fieldwork" and job.kind == "hold" and rig.action_id() == "flare" and (not signed_card or not packed_tripod):
				show_message("KOWALSKI","Sign my custody card and take the survey tripod before we move this truck.")
				return
			var previous_phase: String = rig.phase
			var was_in_cab: bool = rig.in_cab
			rig.interact()
			if mode == "fieldwork" and job.get("kind") in ["ditch","hazard","hold"] and not rig.in_cab:
				if previous_phase != rig.phase or (was_in_cab and rig.near_casualty(Rig.CABLE_REACH)):
					work_note_time = 9.0
	save()

func _open_shop() -> void:
	parts.open()
	_refresh()
	desk.show_document("parts",state)

func _recovered(kind: String) -> void:
	if mode != "fieldwork":
		return
	if (kind != "hold" and not job.has("sheriff_order")) or pickup_time.is_empty():
		pickup_odo = rig.get_status().odo
		pickup_time = clock()
	if kind == "ditch":
		if rig.redirect: job.pull = "Tree strap and snatch block" if rig.redirect.route_used else "Straight pull through the gate"
		drop_odo = pickup_odo
		drop_time = pickup_time
		if job.get("vin") == Dispatch.Ambulance.VIN:
			speak("EMT NOVAK","Four wheels on pavement. I’ll bring the unit back around for Kit. Thanks, Brandt.")
		elif talked:
			say("clear")
		else:
			say(job.reply)
		_clear_field_job()
		_prepare_offers()
	else:
		mode = "haul"
		if job.get("site") == "fire_hall":
			county.fire_bay.apron_clear = true
		if Route2Mail.active(job):
			route2.on_loaded(self)
		if rig.berm: job.handling = "Over the cribbing" if rig.berm.used_blocks else "Backed off the ridge"
		if rig.axle_fault:
			job.handling = rig.axle_fault.method(rig)
			job.diagnosis = rig.axle_fault.finding() if rig.axle_fault.checked else "Shop inspection requested."
		var haul_words: String = job.get("haul_line","Copy, Brandt. Bring this one to %s." % rig.dropoff.sign)
		if protected_sub or not speech_queue.is_empty():
			queue_speech("DISPATCH",haul_words,true,false)
		else:
			speak("DISPATCH",haul_words)
	_refresh()
	save()

func _set_pool_receipt(record: Dictionary) -> void:
	if received_pool_car:
		received_pool_car.hide()
		received_pool_car.queue_free()
		received_pool_car = null
	pool_receipt = record
	if record.is_empty(): return
	received_pool_car = Rig.Scene.car(world,"hazard",int(record.variant),record)
	received_pool_car.position = Vector3(record.x,0,record.z)
	received_pool_car.position.y = rig.ground_height(received_pool_car.position)
	received_pool_car.rotation.y = record.yaw

func _dropped() -> void:
	if mode != "haul":
		return
	drop_odo = rig.get_status().odo
	drop_time = clock()
	if rig.axle_fault:
		var receipt := {"x":rig.car.position.x,"z":rig.car.position.z,"yaw":rig.car.rotation.y}
		for key in ["number","variant","plate","vin","wheel_side","wheel_fault"]:
			receipt[key] = job[key]
		_set_pool_receipt(receipt)
		rig.end_job()
		_clear_field_job()
		_prepare_offers()
		show_message("COUNTY HIGHWAY SHOP","Keys received at door three. Your repair copy is ready to fax.")
		_refresh()
		save()
		return
	if rig.semi or rig.tanker:
		var milk: bool = rig.tanker != null
		if received_freight:
			received_freight.queue_free()
		received_freight = rig.car
		received_freight.reparent(world,true)
		received_freight.settle(rig.ground_height)
		rig.car_lamps.hide()
		rig.car_lamps.queue_free()
		rig.car = null
		rig.semi = null
		rig.tanker = null
		rig.end_job()
		_clear_field_job()
		_prepare_offers()
		if milk:
			show_message("MILK HOUSE","Seal matches. We'll take the milk from here. You've got your transfer copy.")
		else:
			show_message("RIVER LANES","We've got the tractor and the box. Keep your copy for the county.")
		_refresh()
		save()
		return
	mode = "invoice"
	if job.has("sheriff_order"):
		west_orders.receive(job,drop_time,drop_odo,rig.car)
		sync_west_bay()
	elif job.kind == "hold":
		held = true
		held_tape = Rig.Scene.Tape.imprint(job)
		filed_card = _custody_record()
		sync_survey_scene()
	else:
		job.county_overflow = stored.size() >= _yard_capacity()
		stored.append({"number":job.number,"route":job.route,"variant":job.get("variant",2),"plate":job.plate,"vin":job.vin,
			"heavy_recovery":job.get("heavy_recovery",false),"vehicle":job.get("vehicle",""),"location":job.get("location",""),"time":drop_time,
			"checked_tape":Rig.Scene.Tape.imprint(job),"untaped":job.get("untaped",false)})
		owners.admit(stored,job)
		var record := _storage_tag(stored.size()-1)
		if job.get("case_id") == "bridge":
			sightings.on_bridge_delivered(self)
		if job.county_overflow:
			rig.show_note("Yard full. County overflow takes this car and its $12 storage fee.",7.0)
		elif not TutorialTow.matches(job):
			rig.show_note("%s · %d of %d stalls occupied. File the slip at the office fax." % [record.stall,stored.size(),_yard_capacity()],6.0)
	rig.end_job()
	_display_storage()
	save()

func turn_storage_north() -> void:
	for i in stored.size():
		if not stored[i] is Dictionary:
			stored[i] = {"route":stored[i]}
		stored[i].turned_north = true
	_display_storage()

func _yard_capacity() -> int:
	return PARKING.size()+(County.Fittings.WEST_STALLS if county.west_lot_open else 0)

func _display_storage() -> void:
	owners.sync(self)
	held_pickup = null
	for node in physical_cars:
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	physical_cars.clear()
	if held or (campaign.released and not campaign.evidence.has("unit_departed")):
		held_pickup = rig.store_vehicle("hold",BAY,-PI/2,{"checked_tape":held_tape,"open_door":true})
		if not hold_door_open:
			Rig.Scene.close_driver_door(held_pickup)
		physical_cars.append(held_pickup)
	for i in mini(stored.size(),_yard_capacity()):
		var entry: Dictionary = stored[i] if stored[i] is Dictionary else {"route":stored[i]}
		var facing := 0.0 if entry.get("turned_north",false) or int(entry.get("number",i)) % 2 == 0 else PI
		var stall := owners.stall_point(self,int(entry.get("yard_slot",i)))
		var ticket := entry.duplicate()
		ticket["yard_tag"] = str(entry.get("number","YARD"))
		var car = rig.store_vehicle(entry.route,stall,facing,ticket)
		if car is Node3D:
			var size: Vector3 = car.get_meta("body_size")
			var shape = County.Batch.new(car,county.materials)
			shape.solid_box(Vector3(0,.80,0),Vector3(size.x*2,1.35,size.z*2))
			car.set_meta("storage_row",i)
			physical_cars.append(car)

func _storage_row_in_reach() -> int:
	if rig.in_cab or not county.yard_contains(Vector2(rig.foot.x,rig.foot.z)):
		return -1
	for car: Node3D in physical_cars:
		if car.has_meta("storage_row") and is_facing(car.global_position,3.1):
			return int(car.get_meta("storage_row"))
	return -1

func _storage_tag(index: int) -> Dictionary:
	if index < 0 or index >= stored.size():
		return {}
	var paper: Dictionary = impound_book.record(stored[index],index,PARKING.size(),County.Fittings.WEST_STALLS if county.west_lot_open else 0)
	# Early impounds stored the vehicle details on their carbon copy.
	if not paper.has("vehicle") or not paper.has("time"):
		var number := int(paper.get("number",-1))
		for slip in slips:
			if int(slip.get("number",0)) == number:
				paper.merge(slip)
				break
	return paper

func _read_fire_plate() -> void:
	if not active or desk.is_blocking() or casework.tower_height >= 0:
		return
	var id := Addresses.readable(rig,county)
	if not id.is_empty():
		desk.show_document("map",state)
		desk.open_fire_index(id)

func _deputy_callback() -> bool:
	return held and survey.hold_order == "filed" and survey.custody_reply.is_empty()

func _read_book() -> void:
	if held and not bay_locked and not rig.in_cab and _near(BAY,4.8) and is_instance_valid(held_pickup):
		if not hold_door_open:
			audio.effect("door")
		hold_door_open = true
		var hinge := held_pickup.get_node("DriverDoor") as Node3D
		hinge.rotation.y = -1.04
	book_read = true
	_refresh()
	desk.show_document("field",state)
	save()

func _current_case_id() -> String:
	if job.get("kind") == "hold":
		return "unit"
	if job.get("id") == "n5104":
		return "farm"
	return job.get("case_id","")

func _current_slip() -> Dictionary:
	var slip := Dispatch.issue_slip(job,dispatch_odo,pickup_odo,drop_odo,seconds_worked,drop_time if not drop_time.is_empty() else clock(),campaign.released)
	if job.get("kind") == "ditch":
		slip.driver_variant = int(job.get("driver_variant",0))
	if job.has("sheriff_order"):
		slip.sheriff_order = job.sheriff_order
		slip.destination = County.WestBay.DROP.sign
		slip.custody_fee = 20
		slip.pay += slip.custody_fee
		slip.receipt = "%s   /   WEST HOLD 2\n%s · %s\nReceived from %s by Brandt at %s.\nArrived %s  /  ODO %.1f. Chain secured %s." % [job.sheriff_order,job.vehicle,job.plate,job.pickup_signature,job.custody_start,drop_time,drop_odo,west_orders.current.secured]
	var case_id := _current_case_id()
	if not case_id.is_empty():
		slip.case_id = case_id
	if job.has("receipt"):
		slip.receipt = job.receipt
	if job.has("angie_note"):
		slip.angie_note = job.angie_note
	elif case_id == "angie" and campaign.evidence.has("angie_consent"):
		slip.angie_note = Casework.NOTES.angie_consent
	return slip

func record_visit() -> void:
	pickup_odo = rig.odo
	drop_odo = pickup_odo
	pickup_time = clock()
	drop_time = pickup_time

func _clear_field_job() -> void:
	pending_slips.append(_current_slip())
	job = {}
	mode = "available"
	if survey.tracked_lead.is_empty():
		_set_route_cue({})
		requested_stop = ""

func _filing_blocker() -> String:
	if Route2Mail.active(job) and Route2Mail.stage_of(job) != "intake_done":
		return "Check RUH 220 into storage at the amber posts before filing the Route 2 slip."
	if job.has("sheriff_order") and not west_orders.locked: return "Lock West Hold 2 before filing the signed order."
	if job.get("kind") == "hold" and not bay_locked:
		return "The hold bay needs locking before I file the custody card."
	if job.get("case_id") == "ride" and not campaign.released:
		return "Unlock the EVIDENCE HOLD chain, then sign Unit 38’s release on the clipboard above the lock." if bay_locked else "Sign Unit 38’s release on the clipboard at the EVIDENCE HOLD chain post."
	return ""

func _fax_count() -> int:
	return pending_slips.size() + int(mode in ["return","invoice"] and _filing_blocker().is_empty())

func _can_file_here() -> bool:
	return at_office() and _fax_count() > 0

func _filing_directions(site: String) -> String:
	if site == "fax":
		return "Tap USE to fax the finished paperwork." if desk.is_touch_mode() else "Press E to fax the finished paperwork."
	var at: Vector3 = rig.get_player_position()
	if not county.inside_yard_gate(Vector2(at.x,at.z)):
		var direction := "Return to Brandt’s yard. File the paperwork at the green desk inside OFFICE / FAX."
		if mode == "available":
			direction += " You can also take another call on the cab radio."
		return direction
	if rig.in_cab:
		return "Park by the OFFICE / FAX sign and step out."
	if County.Sites.inside_office(at):
		return "Walk up to the green dispatch desk and face the fax machine."
	return "Go through the OFFICE / FAX door to the fax on the green desk."

func _file_invoice() -> void:
	if not at_office():
		return
	var blocker := ""
	if mode in ["return","invoice"] or (Route2Mail.active(job) and Route2Mail.stage_of(job) == "intake_waiting"):
		blocker = _filing_blocker()
		if blocker.is_empty():
			pending_slips.append(_current_slip())
			rig.end_job()
			job = {}
			mode = "available"
	if pending_slips.is_empty():
		if not blocker.is_empty():
			show_message("BRANDT",blocker)
		return
	var tutorial_filed := TutorialTow.matches(pending_slips.back())
	for slip: Dictionary in pending_slips:
		_file_slip(slip)
	pending_slips.clear()
	audio.effect("fax")
	if not blocker.is_empty():
		show_message("BRANDT",blocker)
	elif mode == "available":
		if slips.back().get("case_id") == "angie":
			speak("DISPATCH","When you’re back in the cab, Brandt, give me a call. I’ve been talking to the plow drivers.")
		elif tutorial_filed:
			speak("DISPATCH","Co-op slip received. Back to the truck, Brandt. Radio me from the cab for your next contract.")
			speaker += "  ·  TUTORIAL COMPLETE"
		else:
			show_message("DISPATCH","Standing by, Brandt. Call when you're ready.")
	sync_survey_scene()
	_survey()
	_prepare_offers()
	_refresh()
	if not tutorial_filed:
		desk.show_document("fax",state)
	save()

func _file_slip(slip: Dictionary) -> void:
	var case_id: String = slip.get("case_id","")
	var lead := campaign.on_file(slip.kind,case_id)
	if story_debug.enabled and not story_debug.seeding and case_id != "" and campaign.chapter() != "":
		campaign.ordinary_since = Campaign.GAPS[campaign.stage]
		lead = Campaign.LEADS[campaign.chapter()]
	slips.append(slip)
	heavy_job_filed = heavy_job_filed or float(slip.get("heavy_fee",0.0)) > 0.0
	completed += 1
	if slip.has("sheriff_order") and west_orders.current.get("sheriff_order","")==slip.sheriff_order:
		west_orders.current.filed_at = completed
	sync_west_bay()
	var prior_fuel_due := account.fuel_due
	var prior_recovery_due := account.recovery_due
	var payment := account.file_invoice(slip.pay,completed)
	if case_id == "unit":
		survey.hold_order = "filed"
	elif case_id == "farm":
		survey.farm_order = "filed"
	elif case_id == "mail" and not slip.get("legacy_mail",false) and not sightings.once.has("mail_after_heard"):
		sightings.once["mail_after_pending"] = true
	fax_text = "TO  BRANDT TOWING & RECOVERY\nRE  SERVICE SLIP %04d\n\nReceived for county review.\nCall-out  $%d    Hookup  $%d\nWinch  $%d    Storage  $%d\nLoaded  %.1f mi @ $3.25" % [slip.number,slip.call_out,slip.hookup,slip.winch,slip.storage,slip.loaded]
	if slip.get("county_overflow",false):
		fax_text += "\nYard full at intake. Storage payable to county overflow."
	if slip.kind == "field_visit":
		fax_text += "\nFinding   "+str(slip.finding)
	if slip.has("sheriff_order"):
		fax_text += "\nSecured hold  $%.2f   /   %s" % [slip.custody_fee,slip.sheriff_order]
	elif west_orders.can_release(completed) and completed==int(west_orders.current.filed_at)+1:
		slip.receipt = (str(slip.receipt)+"\f" if slip.has("receipt") else "")+"SHERIFF RELEASE / %s\nPlate %s. Meet Deputy Pelz at West Hold 2. Unlock the chain and countersign for the vehicle." % [west_orders.current.sheriff_order,west_orders.current.plate]
	if slip.heavy_fee > 0:
		fax_text += "\nHeavy recovery  $%d" % slip.heavy_fee
	if slip.get("recovery") == "semi":
		fax_text += "\nReceived at River Lanes truck stop"
	elif slip.has("wheel_fault"):
		fax_text += "\nCounty shop   /   REPAIR 03\n%s\n%s" % [slip.get("diagnosis","Shop inspection requested."),slip.handling]
	elif slip.get("recovery") == "milk":
		fax_text += "\nBrzezinski transfer   %d gal   /   Seal %s" % [int(slip.gallons),slip.seal]
	if slip.has("field_berm"): fax_text += "\nHigh-centered   /   " + str(slip.handling)
	if slip.has("field_gate"):
		fax_text += "\nPasture gate   /   " + str(slip.pull)
	if slip.has("clearance_bonus"):
		var responder := "Ambulance" if slip.get("vin") == Dispatch.Ambulance.VIN else "Squad"
		fax_text += "\n%s clearance  %s    Bonus  $%.2f" % [responder,Dispatch.Squad.clock(slip.clearance_seconds),slip.clearance_bonus]
	if slip.get("rate_fee",0) > 0:
		fax_text += "\n%s  $%.2f" % [slip.rate_name,slip.rate_fee]
	fax_text += "\nNet invoice  $%.2f\n\nD. Pfaff  /  Accounts Payable" % slip.pay
	if payment > 0:
		fax_text += "\n\nBATCH PAYMENT ISSUED   $%.2f" % payment
		if prior_fuel_due > account.fuel_due:
			fax_text += "\nLess county fuel can   $%.2f" % (prior_fuel_due-account.fuel_due)
		if prior_recovery_due > account.recovery_due:
			fax_text += "\nLess yard recovery   $%.2f" % (prior_recovery_due-account.recovery_due)
	if slip.has("receipt"):
		fax_text += "\f" + str(slip.receipt)
	if not lead.is_empty():
		fax_text += "\f" + lead
		if campaign.chapter() == "unit":
			fax_text += "\n\nThis is an unpaid check. Your regular slip stays open. Radio the garage with what you find."
		elif not campaign.required_equipment().is_empty() and not account.owns(campaign.required_equipment()):
			fax_text += "\n\n" + campaign.equipment_note()
	faxes.append(fax_text)

func speech_busy() -> bool:
	return sub_time > 0.0 or not speech_queue.is_empty()

func clear_speech_queue() -> void:
	speech_queue.clear()
	speech_gap = 0.0
	protected_sub = false
	current_speech_tag = ""

func queue_speech(who: String, words: String, on_radio := false, protect := true, gap := 0.35, tag := "") -> void:
	if sub_time <= 0.0 and speech_queue.is_empty() and speech_gap <= 0.0:
		speak(who, words, on_radio)
		protected_sub = protect
		current_speech_tag = tag
		speech_gap = gap
	else:
		speech_queue.append({"who":who,"words":words,"on_radio":on_radio,"protect":protect,"gap":gap,"tag":tag})

func say(id: String) -> void:
	var line: Array = audio.lines[id]
	speak(line[0],line[1])

func speak(who: String, words: String, on_radio := false) -> void:
	show_message(who, words)
	audio.speak(who,words,false,on_radio)
	if on_radio or speaker in ["DISPATCH","COUNTY PLOW"]:
		calls.append(speaker + "   " + subtitle)
		if calls.size() > 3:
			calls.pop_front()

func show_message(who: String, words: String) -> void:
	if not who.begins_with("SCANNER  /  "):
		audio.stop_scanner()
		scanner.rx_left = 0
	speaker = who
	subtitle = words
	sub_time = caption.prepare(words)

func clock() -> String:
	return ShiftClock.label(shift_seconds)

func _procedure() -> String:
	if sightings.standstill.is_active():
		return sightings.standstill.hint_instruction(self)
	if Route2Mail.active(job):
		var mail_step := route2.procedure(self)
		if not mail_step.is_empty():
			return mail_step
	if job.get("kind") == "field_visit":
		return CountyVisits.instruction(job)
	if job.has("case_id") and (mode == "fieldwork" or job.case_id == "ride"):
		var instruction := casework.procedure()
		if not instruction.is_empty():
			return instruction
	if job.get("vin") == Dispatch.Ambulance.VIN and rig.cot_at_line():
		if rig.phase == "scene": return "Flare the scene at Memorial’s east drive. Kit is beside the empty cot at the back."
		return "Ask Kit to wheel the cot in." if rig.ems_partner else "The crew is walking clear. You can set up your line."
	match mode:
		"available":
			if not pending_slips.is_empty():
				return "File finished slips at Brandt’s OFFICE / FAX desk, or take another call on the cab radio."
			return "County dispatch is standing by. Answer on the cab radio."
		"fieldwork":
			if job.kind == "passenger":
				if rig.phase == "passenger":
					var approach := Rides.local_approach(job,rig.get_truck_position())
					if not approach.is_empty(): return approach
					return Rides.approach(job) + " At a full stop, use the door to let the passenger out."
				if rig.phase == "boarding":
					return "Keep the truck stopped while the driver walks to the passenger door."
				return "Pull up with the passenger door clear. Step out and offer the %s a ride." % Rides.rider(job).person.to_lower()
			if job.kind == "looksee":
				if not survey.notes.has("house"):
					return "Find the porch fire number beyond the Lindquist farm on Kolpack."
				if not survey.notes.has("farm_ring"):
					return "Look in the empty drive beside the Hoffmann house."
				return "Use the cab radio to tell Arlene what you found."
			if job.has("sheriff_order") and not job.has("pickup_signature"): return "Find Deputy Pelz beside the car and sign the order before hooking up."
			if job.kind == "hold" and (not signed_card or not packed_tripod):
				return "Meet Deputy Kowalski, sign the custody card and collect the tripod."
			return rig.get_status().get("hint","Drive to the scene. Ask dispatch for a landmark if needed.")
		"haul":
			if rig.rollback_active: return rig.rollback_deck.instruction(rig)
			return rig.dropoff.approach if job.has("sheriff_order") or rig.axle_fault else audio.lines[rig.dropoff.radio][1]
		"return": return "Return to the yard to file your slip."
		"invoice":
			if job.get("kind") == "hold" and not bay_locked:
				return _chain_instruction()
			return "Go inside the yard office and fax the tow slip."
	return ""

func _contract_hint(site: String, tutorial_step: String, tutorial_available: bool) -> Dictionary:
	var title := ""
	var instruction := ""
	if fuel_can.en_route():
		return {"hint_title":"Roadside fuel requested","hint_action":fuel_can.eta_text()}
	if fuel_can.needed(self) and rig.reserve_fuel > .0001:
		return {"hint_title":"Main tank empty","hint_action":rig.reserve_hint()}
	if fuel_can.needed(self):
		return {"hint_title":"Out of diesel","hint_action":"Tap RADIO for a county fuel can." if desk.is_touch_mode() else "Press R to call for a county fuel can."}
	if rig.is_chocked() and rig.fuel <= 0.0:
		return {"hint_title":"Out of diesel","hint_action":rig.reserve_hint()}
	if not survey.tracked_lead.is_empty():
		return {"hint_title":"Next stop · " + casework.lead_label(),"hint_action":casework.lead_instruction()}
	if not tutorial_step.is_empty():
		return {"hint_title":"Next contract" if TutorialTow.awaiting_contract(self) else TutorialTow.TITLE,"hint_action":tutorial_step}
	if sightings.standstill.is_active():
		return {"hint_title":"County standstill · Fuel & Food","hint_action":sightings.standstill.hint_instruction(self)}
	match mode:
		"available":
			title = "First contract available"
			if not pending_slips.is_empty():
				title = "Clear for dispatch · %d %s awaiting fax" % [pending_slips.size(),"slip" if pending_slips.size() == 1 else "slips"]
			elif not slips.is_empty():
				var number := int(slips.back().number)
				title = "Slip %d filed" % number
			if not pending_slips.is_empty() and not rig.in_cab:
				instruction = _filing_directions(site)
			elif not case_lock().is_empty():
				instruction = case_lock()
			elif case_due() and not rig.in_cab:
				instruction = "Case message on file. Check the cab radio when you’re ready."
			elif not rig.in_cab:
				instruction = "Get in the cab for the next contract on the radio."
			elif not _radio_contact().is_empty() or case_due():
				instruction = "Open RADIO for the next call or a case contact." if desk.is_touch_mode() else "Press R for the next call or a case contact."
			elif tutorial_available:
				instruction = "Tap RADIO, then choose Tutorial tow or Take contract." if desk.is_touch_mode() else "Press R, then choose Tutorial tow or Take contract."
			elif desk.is_touch_mode():
				instruction = "Tap RADIO, then Take contract."
			else:
				instruction = "Press R, then choose Take contract."
		"fieldwork":
			if job.has("sheriff_order") and not job.has("pickup_signature"):
				title = "Sheriff order   /   "+str(job.sheriff_order)
				instruction = _procedure()
			elif job.has("case_id"):
				instruction = casework.procedure()
				if not instruction.is_empty():
					title = job.title
			elif job.kind == "passenger":
				title = "Passenger · " + Rides.destination(job)
				instruction = _procedure()
			elif job.kind == "field_visit":
				title = job.title
				instruction = CountyVisits.instruction(job)
			elif job.kind == "looksee":
				title = "Look-see · N5104 Kolpack"
				instruction = _procedure()
		"haul":
			if Route2Mail.active(job):
				var mail_stage := Route2Mail.stage_of(job)
				if mail_stage == "waiting_approach":
					title = "Route 2 wagon · RUH 220"
					instruction = route2.procedure(self)
				elif mail_stage == "intake_waiting":
					title = "Check RUH 220 into storage"
					instruction = route2.procedure(self)
				elif mail_stage == "detaching_roll":
					title = "Route 2 wagon · RUH 220"
					instruction = Route2Mail.CAPTION_CLEAR
				elif mail_stage == "lifting":
					title = "Route 2 wagon · RUH 220"
					instruction = "Watch the wagon."
				elif mail_stage == "haul_attached" and bool(Route2Mail.state(job).get("missed_straight",false)):
					title = "Check hookup · Kolpack Rd"
					instruction = route2.procedure(self)
				else:
					title = "Deliver to %s" % rig.dropoff.sign
					instruction = route2.procedure(self)
			else:
				title = "Deliver to %s" % rig.dropoff.sign
				instruction = rig.dropoff.approach
				if rig.rollback_active:
					instruction = rig.rollback_deck.instruction(rig)
					if rig.at_dropoff() or rig.rollback_deck.unloading: title = "At %s" % rig.dropoff.sign
				elif rig.at_dropoff():
					title = "At %s" % rig.dropoff.sign
					if rig.tanker and not rig.tanker.is_settled() and rig.is_stopped():
						instruction = "Let the tank settle before lowering the lift. The load indicator returns to center."
					elif rig.in_cab:
						instruction = "Stop and get out. Walk to the wrecker’s left rear panel."
					else:
						var control := "Tap USE" if desk.is_touch_mode() else "Press E"
						instruction = "%s at the left rear panel to unhook the vehicle." % control
		"return","invoice":
			title = "Slip %d awaiting fax" % int(job.number)
			if job.get("case_id") == "ride" and not campaign.released:
				title = "Tou’s release · Unit 38"
				instruction = casework.procedure()
			elif job.has("sheriff_order") and not west_orders.locked:
				instruction = "Pull the wrecker clear of West Hold 2. Turn the key on the entrance chain from outside."
			elif job.kind == "hold" and not bay_locked:
				instruction = _chain_instruction()
			else:
				instruction = _filing_directions(site)
	return {"hint_title":title, "hint_action":instruction}

func _prompt(site: String = _site_action()) -> String:
	if fuel_can.needed(self):
		return ""
	if Casework.PROMPTS.has(site):
		return Casework.PROMPTS[site]
	match site:
		"mail_intake": return "Check RUH 220 into storage"
		"west_pickup_card": return "Read Deputy Pelz’s transfer order"
		"west_release_card": return "Meet Deputy Pelz for the release"
		"west_order_book": return "Read the west hold order book"
		"west_chain": return "Unlock the west hold chain" if west_orders.locked else "Lock the west hold chain"
	if site == "fleet_door":
		return "Take the carrier keys" if fleet.parked.rollback else "Take the wrecker keys"
	if site == "rod" and survey.notes.has("rod"):
		return "Read the survey rod tag"
	if site == "lock":
		var obstruction := _chain_obstruction()
		if not obstruction.is_empty():
			return obstruction
	if site == "cot_inside":
		return "Ask Kit to wheel the cot into Memorial"
	if site == "offer_ride":
		return "Offer a ride to " + Rides.destination(job)
	if site == "visit_stop":
		return CountyVisits.CHECKS[job.id].actions[int(job.visit_step)]
	if site == "reserve_valve": return "Open the reserve transfer pump"
	if site == "grower":
		return "Ask Roman Duda about County K"
	if site == "let_out":
		return "Let the passenger out at " + Rides.destination(job)
	if site == "old_customer":
		return owners.greeting(self)
	if site == "mai":
		return "Ask Mai about the lot lights" if sightings.seen.has("streetlights_out") and not mai_lot_heard and not sightings.is_departed() else "Talk to Mai"
	var words := {"checked_tape":"Read the deputy’s mirror tape","impound_register":"Open the impound register","storage_tag":"Read the yard tag","bulk_pump":"Lift the bulk-tank nozzle","wipe_mirror":"Wipe the mirror glass","inspect_sighting":"Take a closer look","unit":"Read the lettering on the pickup","rod":"Turn over the survey rod case","house":"Look through the open door","farm_ring":"Inspect the bare ring in the drive","lock":"Lock the evidence bay","unlock":"Unlock the evidence bay","tripod":"Collect the survey tripod","sign":"Sign Kowalski’s custody card","deputy":"Ask Kowalski about the lights","driver":"Speak to the driver","field":"Read Tou’s field book" if hold_door_open else "Open the pickup · field book","close_unit_door":"Shut Unit 38’s door","fuel":"Check the diesel pump","fax":"Fax finished paperwork" if _can_file_here() else "Open yard office · diesel, parts & fax"}
	if words.has(site):
		return words[site]
	return rig.context_text()

func _custody_record() -> String:
	return "TC-96-031  /  Survey Unit 38\nPickup  %s   ODO %.1f\nReceived by J. Kowalski / Brandt\nInstrument and tripod  %s\nHold bay  %s" % [pickup_time,pickup_odo,"in custody" if packed_tripod else "at scene",("%s   ODO %.1f" % [drop_time,drop_odo]) if held else "awaiting transfer"]

func current_road_map() -> RoadDirections:
	if road_directions.sections.is_empty():
		road_directions.build(county.map_roads())
	return road_directions

func _road_note() -> Dictionary:
	if fuel_can.en_route():
		return {}
	if sightings.standstill.is_active():
		return sightings.standstill.directions_note(self)
	if not survey.tracked_lead.is_empty() and active and rig.in_cab and not fuel_can.needed(self):
		var stop := casework.lead_site()
		var lead_note := {"title":"Next stop   /   " + casework.lead_label(),"instruction":casework.lead_instruction()}
		if not stop.is_empty():
			var route := _route_note(stop)
			if not route.is_empty():
				return route
			return lead_note
		# An observed lead can be called in from wherever the operator parked.
		if mode == "available" or survey.can_report_unit():
			if not case_lock().is_empty():
				var yard_route := _route_note()
				if not yard_route.is_empty():
					lead_note.instruction += " " + str(yard_route.instruction)
			return lead_note
	var note := _route_note()
	if job.get("kind") == "field_visit" and rig.in_cab and (int(job.visit_step) >= 2 or note.is_empty()):
		return {"title":job.title,"instruction":CountyVisits.instruction(job)}
	if active and not rig.in_cab and mode == "fieldwork" and rig.phase == "scene" and job.get("kind") in ["ditch","hazard","hold","passenger"]:
		var identity := "%s, plate %s." % [job.vehicle,job.plate]
		if job.kind == "passenger":
			identity += " %s is waiting by the car." % Rides.rider(job).person
		return {"title":"Pickup   /   %s" % job.location,"instruction":identity}
	return note

func _pickup_landmark() -> String:
	var label := str(job.location).get_slice(" · ",1)
	if label.is_empty():
		label = job.location
	# Sighting slips can describe the vehicle in the location field.
	if job.id in ["field_car","nose_car","walker_car","shoulder_car"]:
		return "the pickup"
	return label.get_slice(" (",0)

func _local_directions(title: String, instruction: String) -> Dictionary:
	return {"title":title,"instruction":instruction,"next_instruction":instruction}

func _route_note(favor_site := "") -> Dictionary:
	if not active or not rig.in_cab or fuel_can.needed(self):
		return {}
	var at: Vector3 = rig.get_truck_position()
	var p := Vector2(at.x,at.z)
	if not favor_site.is_empty():
		if favor_site == "last_cap":
			return _logging_directions("last_cap",at)
		var stop := casework.lead_point(favor_site)
		var label := casework.lead_label()
		return _directions_to(Vector2(stop.x,stop.z),label,"Unpaid stop   /   " + label)
	if mode == "fieldwork" and not job.is_empty():
		if job.get("case_id") in ["line","ride"]:
			if job.case_id == "line" and casework.ready_to_report():
				return _local_directions(job.title,"Call in Tou’s pencil on the cab radio.")
			return _logging_directions("tou" if job.case_id == "ride" else "last_cap",at)
		if rig.flowage:
			var landing := County.Flowage.LANDING
			var approach := "Park on the bank with the rear drum toward the ice."
			if rig.flowage.west_salvage:
				return _local_directions("West bank","Park on the solid west bank with the rear drum toward the ice.")
			if landing.has_point(p):
				return _local_directions("Dam landing",approach)
			return _directions_to(landing.get_center(),"the marked landing","Dam landing",approach)
		if job.kind == "passenger" and rig.phase == "passenger":
			var drop := Rides.target(job)
			var place := Rides.destination(job)
			var title := "Passenger   /   " + place
			if Rides.at_drop(job,at):
				return _local_directions(title,Rides.local_approach(job,at))
			return _directions_to(Vector2(drop.x,drop.z),place,title,Rides.drop_directions(job))
		var site: Vector3 = county.resolve_point(job.point) if job.kind in ["looksee","field_visit"] else rig.job_site
		var target := Vector2(site.x,site.z)
		var marked: bool = is_instance_valid(pickup_triangle) and rig.phase == "scene"
		return _directions_to(target,_pickup_landmark(),"Route slip   /   %04d" % int(job.number),"",job.get("unmapped",false),marked)
	if mode == "haul":
		if Route2Mail.active(job):
			var mail_stage := Route2Mail.stage_of(job)
			var st := Route2Mail.state(job)
			if mail_stage == "haul_attached" and bool(st.get("missed_straight",false)):
				return _directions_to(Route2Mail.KOLPACK_CHECK_POINT,"Kolpack Rd straight","Check hookup   /   Kolpack Rd","Drive the straight stretch on Kolpack by the mailboxes to check the hookup.")
			if mail_stage == "waiting_approach" and is_instance_valid(rig.car):
				var car_at: Vector3 = rig.car.position
				if at.distance_to(car_at) < 35.0:
					return _local_directions("Route 2 wagon   /   RUH 220",Route2Mail.LOG_WALK_BACK if rig.is_stopped() else "Pull up near the loose wagon, stop, and step out with the line.")
				return _directions_to(Vector2(car_at.x,car_at.z),"the loose wagon","Route 2 wagon   /   RUH 220","Pull up within cable reach and walk back with the line.")
			if mail_stage == "intake_waiting":
				var witness_note := str(st.get("witness_words",Route2Mail.KOWALSKI_STORAGE))
				if county.inside_yard_gate(p):
					return _local_directions("Storage intake   /   RUH 220",witness_note + " Walk up to RUH 220 between the amber STORAGE posts and check it into storage.")
				return _directions_to(RoadDirections.DRIVEWAY,"Brandt’s yard","Storage intake   /   RUH 220",witness_note + " Drive back to Brandt’s yard and check RUH 220 into storage.")
		return _delivery_directions(p)
	var in_yard: bool = county.inside_yard_gate(p)
	if mode == "available" and pending_slips.is_empty() and (in_yard or p.distance_to(RoadDirections.DRIVEWAY) < 90):
		return {}
	var title := "Office fax   /   Optional return" if mode == "available" else "Return   /   Office fax"
	var approach := "Park by the OFFICE / FAX sign."
	if casework.returning_tou():
		title = "Tou’s release   /   EVIDENCE HOLD"
		approach = casework.tou_release_instruction() if in_yard else "Park outside EVIDENCE HOLD on the left by the office. Unit 38’s release is on the corner chain post."
	if in_yard:
		return _local_directions(title,approach)
	return _directions_to(RoadDirections.DRIVEWAY,"Brandt’s yard",title,approach)

func _delivery_directions(p: Vector2) -> Dictionary:
	var sign_text: String = rig.dropoff.sign
	var title := "Delivery   /   " + sign_text
	var approach: String
	if rig.semi or rig.tanker or rig.axle_fault:
		var center: Vector3 = rig.dropoff.center
		var apron := County.RiverLanes.LOT
		var place := "River Lanes"
		approach = "Pull through the amber receiving lane beside the diner."
		if rig.tanker:
			apron = County.Dairy.APRON
			place = "the Brzezinski milk house"
			approach = "Stop inside the white stripes on the transfer pad."
		elif rig.axle_fault:
			apron = County.East.LOT
			place = "the county highway garage"
			approach = "Back into the striped REPAIR 03 pad."
		title = "Delivery   /   %s · %s" % [place,sign_text]
		if apron.has_point(p):
			return _local_directions(title,approach)
		return _directions_to(Vector2(center.x,center.z),place,title,approach)
	match sign_text:
		"WEST HOLD 2": approach = "Go through the west gate to WEST HOLD 2."
		"EVIDENCE HOLD": approach = "Bear left by the office to EVIDENCE HOLD."
		_: approach = "Bear right inside the gate to STORAGE."
	if county.inside_yard_gate(p):
		return _local_directions(title,approach)
	return _directions_to(RoadDirections.DRIVEWAY,"Brandt’s yard",title,approach)

func _logging_directions(stop: String, at: Vector3) -> Dictionary:
	var title := "Tou’s ride   /   Alder Cut" if stop == "tou" else "Pencil note   /   Old logging road"
	if stop == "tou" and job.has("tou_boarding"):
		return _local_directions(title,casework.procedure())
	var entrance := casework.lead_point("last_cap")
	var approach := "Follow the striped stakes north along the old logging road."
	if stop == "tou":
		approach += " Stop at the clearing beyond the stakes."
	if absf(at.x-entrance.x) < 43.0 and at.z <= entrance.z:
		var destination: Vector3 = casework.tou_position() if stop == "tou" else county.story_point(stop)
		if rig.flat_distance(at,destination) < 23.0:
			approach = "Park at the striped stakes. Step out and check the corner cap for Tou’s pencil." if stop == "last_cap" else casework.procedure()
		elif at.z < destination.z:
			approach = "Follow the stakes south to the clearing."
		return _local_directions(title,approach)
	return _directions_to(Vector2(County.CaseSites.ALDER_X,entrance.z),"N5420 on Alder Cut",title,approach)

func _directions_to(target: Vector2, landmark: String, title: String, approach := "", unmapped := false, marked_pickup := false) -> Dictionary:
	var at: Vector3 = rig.get_truck_position()
	var p := Vector2(at.x,at.z)
	var heading := fposmod(-rad_to_deg(rig.heading),360.0)
	var rejoin := ""
	if county.alder_open and p.y < -478 and absf(p.x-County.CaseSites.ALDER_X) < 43:
		# The striped stakes connect to the printed road at N5420.
		rejoin = "Follow the stakes south to N5420."
		p = Vector2(County.CaseSites.ALDER_X,casework.lead_point("last_cap").z)
		heading = 180.0
	elif county.inside_yard_gate(p) and p.distance_to(target) > 10.0:
		# The mapped driveway starts inside the gate. Keep the truck's real heading on it.
		var driveway := Geometry2D.get_closest_point_to_segment(p,RoadDirections.DRIVEWAY,RoadDirections.JUNCTION)
		if p.distance_to(driveway) > 6.0:
			rejoin = "Pull up to the yard gate."
			p = RoadDirections.DRIVEWAY
			heading = 90.0
	var note := current_road_map().cue(p,heading,target,landmark,unmapped,marked_pickup)
	if not note.is_empty():
		note.title = title
		if not rejoin.is_empty():
			note.instruction = rejoin + " " + str(note.instruction)
			note.next_instruction = rejoin
		if not approach.is_empty():
			note.instruction += " " + approach
	return note

func _refresh() -> void:
	var guide_enabled := drive_marks.Parking.enabled(self)
	drive_marks.refresh(self,guide_enabled)
	work_mark.refresh(self,guide_enabled)
	# Stow a requested turn when stepping out. Recompute from the current
	# heading on return, but never show a pickup cue on the delivery leg.
	if not requested_stop.is_empty() and requested_stop != _route_stop():
		requested_stop = ""
		_set_route_cue({})
	if not rig.in_cab:
		_set_route_cue({})
	elif not requested_stop.is_empty() and not state.get("in_cab",false):
		_set_route_cue(_road_note())
	if is_instance_valid(pickup_triangle):
		pickup_triangle.visible = mode == "fieldwork" and rig.phase == "scene"
	var s: Dictionary = rig.get_status()
	var ticket := job.duplicate()
	if not job.is_empty() and (not pickup_time.is_empty() or mode in ["haul","return","invoice"]):
		ticket.pickup_odo = pickup_odo
		if mode == "invoice" or mode == "return" or job.has("attached_miles"):
			ticket.drop_odo = drop_odo
			ticket.loaded = 0.0 if job.kind == "ditch" else snappedf(maxf(0,float(job.attached_miles) if job.has("attached_miles") else (drop_odo-pickup_odo)),0.1)
	var bearing := posmod(roundi(float(s.heading)/45.0),8)
	var card := filed_card if held or campaign.released else (_custody_record() if signed_card else "")
	var favor_site := casework.lead_site() if not survey.tracked_lead.is_empty() else ""
	var favor_point := casework.lead_point(favor_site)
	if not favor_site.is_empty() and favor_point.is_finite():
		rig.beacon_target = favor_point
	elif mode == "fieldwork" and not job.is_empty():
		if job.get("case_id") == "ride":
			rig.beacon_target = casework.tou_position()
		elif job.kind in ["looksee","field_visit"]:
			rig.beacon_target = county.resolve_point(job.point)
		elif job.kind == "passenger" and rig.phase == "passenger":
			rig.beacon_target = Rides.target(job)
		else:
			rig.beacon_target = rig.job_site
	elif mode == "haul" and Route2Mail.active(job):
		var mail_stage := Route2Mail.stage_of(job)
		if mail_stage == "waiting_approach" and is_instance_valid(rig.car):
			rig.beacon_target = rig.car.position
		elif mail_stage == "intake_waiting":
			rig.beacon_target = YardDrop.STORAGE.center
		elif rig.loaded:
			rig.beacon_target = rig.dropoff.center
		else:
			rig.beacon_target = Vector3.INF
	elif mode == "haul" and rig.loaded:
		rig.beacon_target = rig.dropoff.center
	else:
		rig.beacon_target = Vector3.INF
	var guide_on: bool = mode == "haul" and rig.loaded and favor_site.is_empty()
	county.freight_guide.visible = guide_on and rig.semi != null
	county.milk_guide.visible = guide_on and rig.tanker != null
	var mail_intake_posts: bool = Route2Mail.active(job) and Route2Mail.stage_of(job) == "intake_waiting"
	county.drop_guide.visible = (guide_on and rig.semi == null and rig.tanker == null) or mail_intake_posts
	if county.drop_guide.visible:
		county.drop_guide.position = YardDrop.STORAGE.center if mail_intake_posts else rig.dropoff.center
	var site := _site_action()
	var rig_action: String = rig.action_id()
	var tutorial_available := TutorialTow.available(self)
	var tutorial_step := TutorialTow.instruction(self,site,rig_action,s.hint) if TutorialTow.matches(job) or TutorialTow.awaiting_contract(self) else ""
	state = {"prompt":_prompt(site),"subtitle":caption.current(sub_time),"speaker":speaker,"route_cue":route_cue,
		"feedback":fuel_can.eta_text() if fuel_can.en_route() else (rig.info if rig.info_timer > 0 else ""),
		"can_inspect_sighting":site == "inspect_sighting","can_wipe":site == "wipe_mirror",
		"suggested_anchors":rig.assist,"action_prompts":action_prompts,"tow_guidance":tow_guidance,"completed":completed,"heated_mirrors":account.owns("mirrors"),"aux_lamps":account.owns("lamps"),"spot_on":rig.spot_on,
		"has_save":not saved_data.is_empty(),"newer_save":Ledger.newer_build,"in_cab":s.in_cab,"speed_mph":s.speed_mph,
		"driving_view":rig.driving_view,"truck_stopped":rig.is_stopped(),"beacons_active":rig.beacons_active(),
		"can_enter_cab":rig_action == "enter" and (not rig.is_chocked() or rig.fuel <= 0.0) and site.is_empty(),
		"rig_action":rig_action if site.is_empty() else "",
		"miles":s.odo,"trip":float(s.odo)-dispatch_odo if not job.is_empty() else 0.0,
		"fuel":s.fuel,"tension":s.tension,"drum_slipped":rig.slip_cooldown > 0.0,"heading":["N","NE","E","SE","S","SW","W","NW"][bearing],
		"job":ticket,"slips":slips,"pending_slips":pending_slips,"fax_count":_fax_count(),"calls":calls,"can_radio":s.in_cab,"night_time":clock(),
		"offer":_offered_rotation(),"tutorial_available":tutorial_available,"radio_contact":_radio_contact(),"sighting_reports":sightings.report_options(),"pending_case":not survey.pending_order().is_empty() or (case_due() and Campaign.DETAILS.has(campaign.chapter())),
		"case_lead":_dispatch_lead_briefing(),
		"case_evidence":campaign.evidence,"tou_asked":campaign.asked,
		"pencil_notes":survey.notebook()+casework.notebook(),"observations":survey.notes,"can_mark_sketch":book_read and not survey.notes.has("sketch"),
		"faxes":faxes,"fax_text":fax_text,"field_available":book_read,"custody_text":card,"deputy_callback":_deputy_callback(),"can_fax":_can_file_here(),
		"plat_marks":plat_pencil.marks,"roads":county.map_roads(),"places":county.map_places(),"road_names":roads_driven,
		"west_hold":account.owns("west_hold"),"west_lot":county.west_lot_open,"storage_tag":yard_card,"checked_tape":open_tape,
		"yard_pump":county.yard_dispenser,
		"heavy_job_filed":heavy_job_filed,"second_winch":account.owns("second_winch"),
		"reserve_offered":campaign.stage >= 1 or account.owns("aux_tank"),"aux_tank":account.owns("aux_tank") and not rig.rollback_active,
		"reserve_pct":rig.reserve_fuel/Rig.Reserve.CAPACITY,"reserve_quote":account.fuel_quote(rig.reserve_fuel,INF,Rig.Reserve.CAPACITY),
		"at_office":at_office(),"at_pump":at_pump(),"can_order":at_office() and truck_in_yard(),
		"can_refuel":can_refuel(),"fuel_quote":account.fuel_quote(s.fuel),"fuel_help":fuel_can.needed(self),
		"fuel_eta":ceili(fuel_can.wait_left),
		"case_lock":case_lock(),"shop_receipt":parts.receipt,
		"chains":rig.tire_chains,"snatch_block":rig.snatch_block,"wear":s.wear,
		"paid":account.cash,"pending":account.pending,"earned":account.earned,"fuel_due":account.fuel_due,
		"progress":_procedure() if tutorial_step.is_empty() else tutorial_step,"phase":s.phase,"work_available":s.fuel > 0.0 and rig_action=="winch",
		"warmth":s.warmth,"mode":mode,"rig_hint":s.get("hint","")}
	state.merge(_contract_hint(site,tutorial_step,tutorial_available))
	state["tow_work_edge"] = work_mark.edge_direction(rig.eyes)
	state["working"] = s.working
	state["route_maneuver"] = route_maneuver
	state["guide_available"] = not tow_guidance and TutorialTow.awaiting_contract(self)
	state["side_offer"] = _side_offer()
	state["tow_work_bounds"] = work_mark.screen_bounds(rig.eyes)
	state["guided_cab"] = drive_marks.visible and rig.driving_view == "cab"
	var case_stop: String = casework.guided_stop() if guide_enabled and rig.in_cab else ""
	var visit_report: bool = job.get("kind") == "field_visit" and state.radio_contact.get("id") == "report_visit" and case_stop.is_empty()
	state["guide_radio"] = guide_enabled and rig.in_cab and (case_stop == "radio" or visit_report)
	if case_stop.is_empty() and rig.in_cab and mode == "fieldwork" and rig.phase == "passenger" and Rides.at_drop(job,rig.get_truck_position()) and not rig.is_stopped() and state.feedback.is_empty():
		state.feedback = "Passenger drop  ·  Stop anywhere here"
	if drive_marks.visible and state.feedback.is_empty() and tutorial_step.is_empty() and action_prompts != "off":
		var at_delivery: bool = case_stop.is_empty() and rig.at_dropoff()
		if rig.is_stopped() and (at_delivery or drive_marks.in_parking_spot(rig)):
			if sightings.standstill.is_active():
				state.feedback = sightings.standstill.LOG_PARK
			elif site != "let_out":
				state.feedback = "Tap EXIT CAB to step out." if desk.is_touch_mode() else "Press E to step out."
		elif not at_delivery:
			state.feedback = drive_marks.driving_instruction(rig)
	if not tutorial_step.is_empty() and action_prompts != "off" and state.feedback.is_empty():
		state.feedback = state.hint_action
	state.merge(nozzle.view(self))
	state["fleet_offered"] = PartsCounter.fleet_offered(self)
	state["rollback_owned"] = account.owns("rollback")
	state["rollback_active"] = rig.rollback_active
	state["standby"] = fleet.parked
	state["wrecker_waiting"] = rig.rollback_active and not fleet.alternate_offer.is_empty()
	var parcel := Addresses.readable(rig,county) if active and not desk.is_blocking() and casework.tower_height < 0.0 else ""
	state["readable_fire_plate"] = Addresses.number(parcel) if not parcel.is_empty() else ""
	state["license_plate"] = rig.readable_license_plate() if active and not desk.is_blocking() and not casework.glasses and casework.tower_height < 0.0 else ""
	if desk.page=="west_custody" or site.begins_with("west_"):
		state.merge(west_orders.view(self),true)
	state["visit_offer"] = visit_offer if mode == "available" else {}
	state["visit_action"] = CountyVisits.CHECKS[job.id].buttons[int(job.visit_step)] if site == "visit_stop" else ("MOVE COT" if site == "cot_inside" else "")
	if site == "visit_stop" and not desk.is_touch_mode():
		state.feedback = "E   "+_prompt(site)
	state["passenger_drop"] = site == "let_out"
	state["tou_button"] = {"tou":"OFFER RIDE","unlock":"UNLOCK","release":"SIGN OUT"}.get(site,"") if job.get("case_id") == "ride" else ""
	state["tower_height"] = casework.tower_height
	state.merge(rig.recovery_view(),true)
	state["tower_top"] = casework.tower_height == County.CaseSites.TANK_PLATFORM
	state["tower_action"] = site if site.begins_with("tower_") else ""
	state["tower_glasses"] = casework.glasses
	if casework.glasses:
		state["glass_bearing"] = fposmod(-rad_to_deg(rig.camera_yaw),360)
	if casework.tower_height >= 0.0:
		state.hint_title = "Esker water tower"
		state.hint_action = casework.tower_instruction()
		state.work_available = false
		state.can_enter_cab = false
	if desk.page == "impound_register" or site == "impound_register":
		state.merge(impound_book.view(),true)
	state.merge(rig.climate.view(),true)
	state["can_track_lead"] = _can_track_lead()
	state["tracked_lead"] = survey.tracked_lead
	state["lead_label"] = casework.lead_label()
	state["case_chapter"] = campaign.chapter()
	state["standstill_offer"] = sightings.standstill.can_offer(self)
	state["standstill_active"] = sightings.standstill.is_active()
	state["standstill_shot"] = sightings.standstill.filming
	var story_complete := campaign.chapter().is_empty() and sightings.finale_finished()
	state["story_status"] = "Story complete" if story_complete else ("County standstill" if sightings.standstill.is_active() else "Story in progress")
	state["story_next"] = "Regular dispatch jobs are still available." if story_complete else _story_next_step()
	state["favor_point"] = favor_point
	state["favor_available"] = state.can_track_lead and not casework.lead_site().is_empty()
	if site == "inspect_sighting" and not desk.is_touch_mode() and state.feedback.is_empty():
		state.feedback = "E  ·  Take a closer look"
	if _show_action_prompts() and state.feedback.is_empty() and casework.tower_height < 0.0 and not state.has("boom_instruction") and not state.has("drum_instruction"):
		var touch_ui: bool = desk.is_touch_mode()
		if not rig.in_cab:
			var nearby_prompt := str(state.prompt)
			if not site.is_empty() and not nearby_prompt.is_empty():
				var key_verb := ("WIPE" if site == "wipe_mirror" else ("INSPECT" if site == "inspect_sighting" else "USE")) if touch_ui else "E"
				if touch_ui and not state.tou_button.is_empty(): key_verb = state.tou_button
				state.feedback = "%s  ·  %s" % [key_verb, nearby_prompt]
			elif state.work_available:
				state.feedback = "Hold WINCH to pull. Release if the needle reaches red." if touch_ui else "Hold Space to pull. Release if the needle reaches red."
			elif work_note_time > 0.0 and mode == "fieldwork" and site.is_empty() and rig_action in ["","restow","unhook","enter"]:
				state.feedback = state.progress
			elif rig_action in ["turn_wrecker","other_bumper","stow_to_reposition"]:
				state.feedback = nearby_prompt
			elif not nearby_prompt.is_empty():
				var key_verb := ("ENTER CAB" if state.can_enter_cab else "USE") if touch_ui else "E"
				state.feedback = "%s  ·  %s" % [key_verb, nearby_prompt]
		elif mode == "fieldwork" and rig.phase in ["scene","flared"] and rig.is_stopped() and rig.near_casualty(Rig.CABLE_REACH) and rig.needs_winch_position():
			state.feedback = Rig.TURN_WRECKER
		elif not touch_ui and rig.is_stopped():
			if (mode == "fieldwork" and rig.phase == "scene" and rig.near_casualty(35.0)) or (mode == "haul" and rig.loaded and rig.truck.position.distance_to(rig.dropoff.center) < 12.0):
				state.feedback = "E  ·  Step out of cab"
	state["can_recover_to_yard"] = _can_recover_to_yard()
	state["recovery_restarts_job"] = _restart_on_recovery()
	state["scanner_available"] = PartsCounter.scanner_available(self)
	state["scanner_fitted"] = account.owns("scanner")
	state.merge(scanner.view(),true)
	state["recovery_due"] = account.recovery_due
	state["heading_degrees"] = s.heading
	desk.update_view(state)

func save() -> void:
	if not active or not rig:
		return
	save_timer = 0
	saved_data = _snapshot()
	if story_debug.enabled:
		saved_data.story_rehearsal = true
	# A shift from a later build stays untouched. This one plays without saving.
	if not test_session and not Ledger.newer_build and not Ledger.write(saved_data,StoryDebug.FILE if story_debug.enabled else Ledger.FILE):
		push_warning("Could not save current tow ticket")

func _snapshot() -> Dictionary:
	var snapshot := {"version":Ledger.VERSION,"completed":completed,"declined_visit":declined_visit,"mode":mode,"rig":rig.save_state(),"slips":slips,"pending_slips":pending_slips,
		"terms_read":desk.term_notes.seen.keys(),
		"owners":owners.save_state(),"requested_stop":requested_stop,
		"fire_bay":county.fire_bay.save_state(),
		"received_pool":pool_receipt,
		"received_freight":received_freight.delivery_record() if received_freight else {},
		"dispatch_seed":dispatch_seed,"ticket":Dispatch.pack(job),"offer":Dispatch.pack(rotation_offer),
		"parked_truck":fleet.parked.duplicate(true),"light_offer":Dispatch.pack(fleet.alternate_offer),
		"case_offer":Dispatch.pack(case_offer),"survey":survey.save_state(),"campaign":campaign.save_state(),
		"west_custody":west_orders.save_state(),
		"survey_anchor":Dispatch.pack({"point":county.survey_point,"angle":county.survey_yaw}),
		"sightings":sightings.save_state(),"scanner":scanner.save_state(),"mai_lot_heard":mai_lot_heard,
		"plat_marks":plat_pencil.marks.duplicate(true),"calls":calls,"roads":roads_driven,"stored":stored,"bay_locked":bay_locked,"held":held,"held_tape":held_tape,"hold_door_open":hold_door_open,"book_read":book_read,
		"signed":signed_card,"tripod":packed_tripod,"talked":talked,"asked":talked_twice,
		"seconds":shift_seconds,"start":dispatch_odo,"pickup":pickup_odo,"drop":drop_odo,
		"pickup_time":pickup_time,"drop_time":drop_time,"account":account.save_state(),"work":seconds_worked,"fuel_wait_left":fuel_can.wait_left,
		"fax":fax_text,"faxes":faxes,"filed_card":filed_card,"plow":plow_heard,"fps":Engine.max_fps}
	if casework.tower_height >= 0.0:
		snapshot.tower = {"height":casework.tower_height,"glasses":casework.glasses}
	return snapshot

func _restore(saved: Dictionary) -> void:
	clear_speech_queue()
	sub_time = 0.0
	var s := SaveUpgrade.before_restore(saved,audio.lines)
	desk.term_notes.restore(s.get("terms_read",[]))
	_set_pool_receipt(s.get("received_pool",{}))
	if received_freight:
		received_freight.queue_free()
		received_freight = null
	if not s.get("received_freight",{}).is_empty():
		received_freight = Rig.Tanker.new() if int(s.received_freight.get("variant",-1)) == Rig.Tanker.VARIANT else Rig.Semi.new()
		received_freight.restore_delivery(world,s.received_freight,rig.ground_height)
	casework.leave_tower()
	completed = int(s.completed)
	declined_visit = int(s.get("declined_visit",-1))
	mode = s.mode
	slips = s.slips
	heavy_job_filed = slips.any(func(slip: Dictionary) -> bool: return float(slip.get("heavy_fee",0.0)) > 0.0)
	pending_slips = s.get("pending_slips",[])
	calls = s.calls.duplicate()
	county.fire_bay.restore(s.get("fire_bay",{}))
	plat_pencil.restore(s.get("plat_marks",[]))
	roads_driven = s.roads
	stored = s.stored
	owners.restore(s.get("owners",{}))
	requested_stop = str(s.get("requested_stop",""))
	held = s.held
	held_tape = s.get("held_tape",Rig.Scene.Tape.LEGACY)
	hold_door_open = s.get("hold_door_open",false)
	bay_locked = s.get("bay_locked",held)
	book_read = s.book_read
	signed_card = s.signed
	packed_tripod = s.tripod
	talked = s.talked
	talked_twice = s.asked
	shift_seconds = s.seconds
	dispatch_odo = s.start
	pickup_odo = s.pickup
	drop_odo = s.drop
	pickup_time = s.pickup_time
	drop_time = s.drop_time
	account.restore(s)
	west_orders.restore(s.get("west_custody",{}))
	fleet.parked = s.get("parked_truck",{}).duplicate(true)
	fleet.alternate_offer = Dispatch.unpack(s.get("light_offer",{}))
	fleet.clear_model()
	audio.stop_scanner()
	scanner.restore(s.get("scanner",{}),account.owns("scanner"))
	fuel_can.restore(float(s.get("fuel_wait_left", 0.0)))
	parts.open()
	seconds_worked = s.work
	fax_text = s.fax
	faxes = s.get("faxes",[])
	filed_card = s.get("filed_card","")
	plow_heard = s.plow
	mai_lot_heard = s.get("mai_lot_heard",false)
	sightings.restore(s.get("sightings",{}),county)
	sightings.snow_over(completed)
	var anchor := Dispatch.unpack(s.get("survey_anchor",{}))
	county.set_survey_anchor(anchor.get("point",County.SURVEY_PICKUP),anchor.get("angle",County.SURVEY_YAW))
	dispatch_seed = int(s.get("dispatch_seed",dispatch_seed))
	rotation_offer = Dispatch.unpack(s.get("offer",{}))
	case_offer = Dispatch.unpack(s.get("case_offer",{}))
	job = Dispatch.unpack(s.get("ticket",{}))
	if mode in ["haul","invoice"] and job.get("site")=="fire_hall":
		county.fire_bay.apron_clear = true
	survey.restore(s.get("survey",{}),held,job.get("kind",""))
	if survey.notes.has("farm_ring") and not survey.farm_reported and not sightings.is_departed():
		sightings.observations.remember({"key":"farm_ring","kind":"farm_ring"})
	SaveUpgrade.hold_offer(self,s)
	campaign.restore(s.get("campaign",{}),survey,slips)
	if survey.tracked_lead != campaign.chapter() or not _can_track_lead():
		survey.tracked_lead = ""
	var rig_state: Dictionary = s.rig
	SaveUpgrade.case_ticket(self,s,rig_state)
	SaveUpgrade.rig_identity(rig_state,job)
	if SaveUpgrade.finished_roadside(mode,job):
		_clear_field_job()
	sync_survey_scene()
	visits.sync(job,true)
	rig.restore_state(rig_state)
	casework.restore_tou_boarding()
	casework.place_angie_return()
	route2.restore(self)
	sightings.restore_standstill(s.get("sightings",{}), self)
	_place_pickup_triangle()
	_prepare_offers()
	if account.owns("rollback"):
		if fleet.parked.is_empty(): fleet.receive(rig)
		else: fleet.show_parked()
	if s.get("tower") is Dictionary and not rig.in_cab and casework.tower_available():
		casework.mount_tower(s.tower.get("height",0.0),s.tower.get("glasses",false))
	fit_equipment()
	# Older saves could close the chain around the operator or a parked rig.
	if bay_locked and not _chain_obstruction().is_empty():
		bay_locked = false
	county.set_bay_locked(bay_locked)
	_display_storage()
	_set_route_cue(_road_note() if rig.in_cab and not requested_stop.is_empty() and requested_stop == _route_stop() else {})
