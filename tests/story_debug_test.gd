extends SceneTree

var game
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("Story rehearsal: ",message)

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	check(game.StoryDebug.allowed(),"the editor can opt into rehearsals")
	game._action("debug:chapter:8")
	check(not game.story_debug.enabled and game.campaign.stage == 0,"chapter commands cannot silently enable cheats")
	# Exercise the hidden touch gesture through the same input entry points as
	# the title screen. Canceled taps and old sequences cannot finish the code.
	game.desk.surface.debug_unlock_area = Rect2(40,100,360,175)
	for i in 6:
		knock()
	check(not game.story_debug.enabled,"six title taps do not unlock rehearsal")
	game.desk._debug_first_tap -= 6000
	knock()
	check(not game.story_debug.enabled and game.desk._debug_taps == 1,"the secret sequence expires")
	game.desk._press(0,Vector2(100,150))
	game.desk._release(0,Vector2(100,150),true)
	check(game.desk._debug_taps == 0,"a canceled touch resets the secret sequence")
	for i in 7:
		knock()
	check(game.story_debug.enabled and game.desk.page == "story_debug","seven taps reveal the hidden panel")
	check(game.saved_data.get("story_rehearsal",false) and game.account.owns("chains") and game.account.owns("snatch_block"),"rehearsals are marked and equipped")
	check(game.campaign.due() and game.survey.tracked_lead == "unit","the first lead is immediately playable")
	game._action("debug:exit")
	check(not game.active and game.desk.is_title() and game.saved_data.is_empty(),"leaving a title-screen rehearsal restores an unsaved operator")

	game._action("play")
	game.rig.odo += 17
	game.save()
	var operator: Dictionary = game.saved_data.duplicate(true)
	var operator_prompts: String = game.action_prompts
	game._action("debug:open")
	game._action("settings_prompts")
	game._action("settings_60" if Engine.max_fps != 60 else "settings_30")
	for stage in 9:
		game._action("debug:chapter:%d" % stage)
		check(game.campaign.stage == stage,"checkpoint selects stage %d" % stage)
		check(game.campaign.due() or stage == 8,"checkpoint has no rotation wait at stage %d" % stage)
		check(game.held == (stage > 0 and stage <= 6),"Unit 38 custody agrees at stage %d" % stage)
		check(game.campaign.released == (stage >= 7),"Tou's release agrees at stage %d" % stage)
		check(not is_instance_valid(game.held_pickup) or stage <= 6,"the released pickup is gone at stage %d" % stage)
		check(game.pending_slips.is_empty() and game.completed == game.slips.size(),"checkpoint retains a consistent ledger at stage %d" % stage)
		game._action("debug:scene")
		check(game.rig.speed == 0 and game.rig.in_cab and game.rig.truck.position.is_finite(),"scene travel parks the truck at stage %d" % stage)
		if stage == 3:
			check(game.rig.flowage.supported(game.rig),"scene travel parks every wheel on the flowage landing, rear drum toward the ice")
			game.rig.loaded = true
			game.rig.phase = "loaded"
			game.rig.line_end = -1
			game._recovered("hazard")
			game._action("debug:yard")
			check(game.rig.at_dropoff(),"yard travel keeps the attached sedan inside its storage pad")
		if stage in [3,4,7]:
			game._action("debug:recover")
			check(game.mode == "invoice" and not game.rig.loaded,"recovery bypass reaches a yard invoice for stage %d" % stage)
		if stage == 6:
			await physics_frame
			await physics_frame
			var tou: Vector3 = game.county.story_point("tou")
			check(game.mode == "fieldwork" and game.county.case_models.has("tou") and game.county.case_models.has("tou_clearing"),
				"scene travel leaves Tou and his survey gear together in the clearing")
			var step: Vector3 = game.rig.passenger_step()
			check(game.rig.flat_distance(step,tou)<12. and step.x>game.rig.truck.position.x,
				"scene travel parks with the passenger door on Tou's side of Alder Cut")
			game.casework.inspect("tou")
			game._physics_process(.1)
			check(game.job.has("tou_boarding"),"Tou begins walking to the parked rehearsal truck")
		game._action("debug:yard")
		if stage == 6:
			check(game.job.has("tou_waiting") and not game.campaign.evidence.has("passenger"),
				"jumping to the yard before Tou boards leaves him at Alder Cut")
		var snapshot: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))
		game._restore(snapshot)
		check(game.campaign.stage == stage,"checkpoint resumes after JSON serialization at stage %d" % stage)
	check(game.completed == 56 and game.sightings.standstill.is_active(),"the finale retains all preceding slips and its normal standstill scene")
	game._action("debug:chapter:0")
	check(not game.held and not game.campaign.released and not game.sightings.standstill.is_active(),"rewinding clears finale and custody state")
	game.survey.notes.merge({"unit":19240,"rod":19240})
	game._action("report_unit")
	game._action("take_case")
	game._action("debug:recover")
	check(game.mode == "invoice" and game.held and game.bay_locked,"Unit 38 bypass secures the hold")
	game.rig.in_cab = false
	game.rig.foot = game.FAX+Vector3.FORWARD
	game._file_invoice()
	check(game.campaign.chapter() == "farm" and game.campaign.due() and game.Campaign.LEADS.farm in game.faxes.back(),"normal case filing immediately faxes the next rehearsal lead")
	game._action("debug:exit")
	check(not game.story_debug.enabled and game.active and game.desk.page == "pause","exiting returns to the paused operator")
	check(Engine.max_fps == int(operator.fps) and game.action_prompts == operator_prompts,"test settings do not leak into the operator's cab")
	# Entering writes a fresh report-age timestamp before isolating the shift.
	operator.sightings.observations.saved_at = game.saved_data.sightings.observations.saved_at
	check(game.saved_data == operator and game.rig.odo == float(operator.rig.odo),"rehearsal work leaves the operator ledger and odometer unchanged")
	game.save()
	check(not game.saved_data.has("story_rehearsal"),"normal saves never inherit the rehearsal marker")
	game.free()
	if failures == 0:
		print("CHECKS PASSED — hidden rehearsal unlock, nine checkpoints, travel, recovery bypass, immediate leads, save isolation and rewind")
	quit(int(failures > 0))

func knock() -> void:
	game.desk._press(0,Vector2(100,150))
	game.desk._release(0,Vector2(100,150))
