extends RefCounted
## Developer-only story rehearsals. Every entry point checks the engine build,
## and an exported debug template also needs an explicit preset feature.
const Campaign := preload("res://scripts/county_case.gd")
const Dispatch := preload("res://scripts/dispatch.gd")
const Ledger := preload("res://scripts/ledger.gd")
const FILE := "user://story-rehearsal.json"
const LABELS := ["1 · Unit 38", "2 · Hoffmann place", "3 · Water tower",
	"4 · Flowage sedan", "5 · Route 2 wagon", "6 · Tou’s pencil",
	"7 · Bring Tou home", "8 · Angie’s porch", "9 · Standstill & credits"]

var game
var enabled := false
var seeding := false
var opening := {}
var operator_save := {}
var operator_active := false
var operator_newer := false
var operator_options := {}

func _init(owner_game: Node) -> void:
	game = owner_game

static func allowed() -> bool:
	return OS.is_debug_build() and (OS.has_feature("editor") or OS.has_feature("story_rehearsal"))

func action(id: String) -> void:
	if not allowed() or game.finale.active:
		return
	if id == "debug:open":
		if not enabled:
			_enter()
		game.desk._change_page("" if game.desk.page == "story_debug" else "story_debug")
		return
	if not enabled:
		return
	if id.begins_with("debug:chapter:"):
		var number := id.get_slice(":",2)
		if number.is_valid_int() and int(number) in range(LABELS.size()):
			jump(int(number))
		return
	match id:
		"debug:next": jump(mini(game.campaign.stage+1,Campaign.ORDER.size()))
		"debug:scene": travel(false)
		"debug:yard": travel(true)
		"debug:recover": skip_recovery()
		"debug:exit": _leave()

func _enter() -> void:
	operator_active = game.active
	if operator_active:
		game.save()
	operator_save = game.saved_data.duplicate(true)
	operator_newer = Ledger.newer_build
	operator_options = {"fps":Engine.max_fps,"assist":game.rig.assist,
		"prompts":game.action_prompts,"tow_guidance":game.tow_guidance}
	enabled = true
	game.desk.rehearsal_enabled = true
	var checkpoint := {} if game.test_session else Ledger.read(FILE)
	# A newer rehearsal file is protected in the same way as a newer real save.
	if game.test_session:
		Ledger.newer_build = false
	game.active = true
	if checkpoint.is_empty():
		jump(0)
	else:
		_restore(checkpoint)
		game._refresh()
	game.title_light.visible = false
	game.rig.get_camera().make_current()
	game.desk.start_play()

func _leave() -> void:
	game.save()
	_restore(operator_save if not operator_save.is_empty() else opening.duplicate(true))
	game.saved_data = operator_save.duplicate(true)
	Ledger.newer_build = operator_newer
	Engine.max_fps = operator_options.fps
	game.desk.fps = Engine.max_fps
	game.rig.assist = operator_options.assist
	game.action_prompts = operator_options.prompts
	game.tow_guidance = operator_options.tow_guidance
	enabled = false
	game.desk.rehearsal_enabled = false
	game.active = operator_active
	game.desk.started = operator_active
	game.desk._change_page("pause" if operator_active else "title")
	game.title_light.visible = not operator_active
	if operator_active:
		game.rig.get_camera().make_current()
	else:
		game.title_camera.make_current()
	game._refresh()

func _restore(snapshot: Dictionary) -> void:
	# A pickup already driving out of the hold is no longer in physical_cars.
	# Remove it before rewinding, otherwise it can drive through the new scene.
	if is_instance_valid(game.casework.released_pickup):
		game.casework.released_pickup.queue_free()
	game.casework.released_pickup = null
	game.casework.departure_speed = 0.0
	game.casework.departure_distance = 0.0
	game._restore(snapshot)

func jump(stage: int) -> void:
	if not allowed() or not enabled or stage not in range(LABELS.size()):
		return
	seeding = true
	var fresh := opening.duplicate(true)
	fresh.account.cash = 5000.0
	fresh.account.equipment = {"snatch_block":true,"chains":true}
	_restore(fresh)
	# Use real ticket/slip generation, retaining the earlier case faxes and all
	# 48 rotation slips when jumping to the finale. No physical work is simulated.
	for chapter in stage:
		for ordinary in Campaign.GAPS[chapter]:
			var ticket := Dispatch.ordinary(game.completed,game.dispatch_seed,game.slips)
			game._file_slip(Dispatch.issue_slip(ticket,19240,19241,19242,30,"03:20"))
		var ticket: Dictionary
		match Campaign.ORDER[chapter]:
			"unit": ticket = Dispatch.hold_ticket(game.completed,game.audio.lines,true)
			"farm": ticket = Dispatch.looksee(game.completed)
			_: ticket = game.campaign.ticket(1001+game.completed)
		var slip := Dispatch.issue_slip(ticket,19240,19241,19242,30,"03:20",chapter >= 6)
		slip.case_id = Campaign.ORDER[chapter]
		game._file_slip(slip)
	game.held = stage > 0 and stage <= 6
	game.bay_locked = game.held
	game.signed_card = stage > 0
	game.packed_tripod = stage > 0
	game.book_read = stage > 0
	game.survey.unit_reported = stage > 0
	game.survey.farm_reported = stage > 1
	if stage > 0:
		game.survey.notes = {"unit":19240,"rod":19240,"sketch":19240}
		game.filed_card = "TC-96-031 / Unit 38 · J. Kowalski / Brandt"
	if stage > 1:
		game.survey.notes.merge({"house":19241,"farm_ring":19241})
	if stage > 2:
		game.campaign.evidence.hoffmann_field = 19242
	if stage > 3:
		game.sightings.once.bridge_witness = true
	if stage > 4:
		game.campaign.evidence.carrier_prints = 19243
		game.sightings.once.erase("mail_after_pending")
		game.sightings.once.mail_after_heard = true
	if stage > 5:
		game.campaign.evidence.last_cap = 19244
	if stage > 6:
		game.campaign.evidence.merge({"passenger":19245,"release":19245,"unit_departed":19245})
		game.campaign.released = true
		game.filed_card += "\nRELEASE / J. Kowalski / T. Vang / Brandt"
	if stage > 7:
		game.campaign.evidence.angie_consent = 19246
	if stage < Campaign.ORDER.size():
		game.campaign.ordinary_since = Campaign.GAPS[stage]
		game.fax_text = Campaign.LEADS[Campaign.ORDER[stage]]
		game.faxes.append(game.fax_text)
		if Campaign.FAVOR_REQUESTS.has(Campaign.ORDER[stage]):
			game.survey.tracked_lead = Campaign.ORDER[stage]
	# Restore once so the hold, landmarks, passengers and waiting cars all agree
	# with the checkpoint, including when jumping backwards from the ending.
	_restore(game._snapshot().duplicate(true))
	seeding = false
	game.desk.start_play()
	game.rig.get_camera().make_current()
	if stage == Campaign.ORDER.size():
		game._action("standstill_accept")
	elif stage >= 2:
		game._action("take_detail")
	elif stage == 1:
		game._action("ask_farm")
		game._action("take_case")
	else:
		game.speak("DISPATCH",Campaign.FAVOR_REQUESTS.unit)
	game._refresh()
	game.save()

func travel(yard: bool) -> void:
	if not allowed() or not enabled:
		return
	var rig = game.rig
	var point: Vector3 = game.SPAWN
	var yaw := -PI*.5
	if not yard:
		match game.campaign.chapter():
			"unit": point = game.county.resolve_point(game.county.survey_point)+Vector3(-9,0,10)
			"farm": point = game.county.story_point("house")+Vector3(-8,0,9)
			"commission": point = game.county.story_point("tower_ladder")+Vector3(7,0,5)
			"bridge":
				point = Vector3(-429,0,-143)
				yaw = -PI*.5
			"mail": point = Vector3(400,0,335)
			"line": point = game.casework.lead_point("last_cap")
			"ride":
				# Park on Alder Cut with the passenger step toward the clearing.
				point = Vector3(game.County.CaseSites.ALDER_X,0,game.county.story_point("tou").z+8.)
				yaw = 0.0
			"angie": point = game.county.story_point("angie")+Vector3(-9,0,9)
			_:
				point = Vector3(-48,0,17.8)
				yaw = PI*.5
		# The Route 2 lift is reached by driving the loaded wagon onto this straight.
		if game.job.get("case_id") == "mail" and rig.loaded:
			point = Vector3(400,0,295)
			yaw = 0.0
	elif rig.loaded:
		point = rig.dropoff.center+Vector3(8,0,0)
		yaw = PI*.5
	game.casework.leave_tower()
	game.mouse_motion = Vector2.ZERO
	game.desk.start_play()
	rig.recover_to_yard(point,yaw)
	if game.job.has("tou_boarding"):
		game.casework.advance_tou_boarding(0.0)
	if rig.loaded and is_instance_valid(rig.car):
		rig.car.rotation.y = yaw+(PI if rig.line_end > 0 else 0.0)
		rig.car.global_position = rig.truck.to_global(Vector3(0,0,6.2))
		rig._track_underlift(Vector3.ZERO,true)
	rig.update_eyes()
	game._survey()
	game._refresh()
	game.save()

func skip_recovery() -> void:
	if not allowed() or not enabled or game.job.get("kind") not in ["hold","hazard"]:
		return
	# This intentionally bypasses recovery spectacle (including Route 2). Use
	# scene/yard travel instead when testing the winch, detachment or lift beats.
	if game.mode not in ["fieldwork","haul"]:
		return
	if game.job.kind == "hold":
		game.signed_card = true
		game.packed_tripod = true
	if game.mode == "fieldwork":
		game._recovered(game.job.kind)
	if game.Route2Mail.active(game.job):
		game.job.legacy_mail = true
		game.route2.clear_visuals()
	game._dropped()
	if game.held:
		game.bay_locked = true
		game.county.set_bay_locked(true)
	travel(true)
	game._refresh()
	game.save()

static func paint(c) -> void:
	if not allowed() or not c.desk.rehearsal_enabled:
		return
	c.draw_rect(Rect2(Vector2.ZERO,c.dim),Color("#0d1720",.93))
	var w: float = minf(1000,c.dim.x-48)
	var x: float = (c.dim.x-w)*.5
	var top: float = (c.dim.y-570)*.5
	c.text(Vector2(x,top+32),"STORY REHEARSAL",c.scaled,30,c.AMBER)
	c.text(Vector2(x,top+62),"Separate test save · required gear fitted · no rotation-job waits",c.subtle,20,c.CREAM)
	c.text(Vector2(x,top+91),"Selecting a beat resets the rehearsal to its opening. Earlier faxes stay on file.",c.subtle,18,c.CREAM)
	var col: float = (w-16)/3.0
	for i in LABELS.size():
		c.button("debug:chapter:%d" % i,Rect2(x+(i%3)*(col+8),top+113+(i/3)*72,col,64),LABELS[i])
	var labels := [["debug:next","Next beat"],["debug:scene","Go to scene"],["debug:yard","Go to yard"],
		["debug:recover","Skip recovery → yard"],["debug:open","Back to play"],["debug:exit","Exit rehearsal"]]
	for i in labels.size():
		c.button(labels[i][0],Rect2(x+(i%3)*(col+8),top+347+(i/3)*72,col,64),labels[i][1],i==5)
	c.fitted(Rect2(x,top+503,w,28),"Skip recovery bypasses the tow’s events. Next beat skips the rest of the current case.",c.subtle,18,c.CREAM)
	c.fitted(Rect2(x,top+536,w,28),"Play observations, radio reports and filing normally; scene / yard jumps only shorten travel.",c.subtle,18,c.CREAM)
