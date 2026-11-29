extends SceneTree

const SaveUpgrade := preload("res://scripts/save_upgrade.gd")
const Dispatch := preload("res://scripts/dispatch.gd")
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("CHECK FAILED: " + message)
		failed = true

func run() -> void:
	var game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._action("play")
	game._action("rotation")
	game.save()
	var lines: Dictionary = game.audio.lines

	# A save written by this build passes through untouched, and the caller's copy is never edited.
	var current: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))
	var before := JSON.stringify(current)
	var upgraded := SaveUpgrade.before_restore(current,lines)
	check(JSON.stringify(upgraded) == before, "a current save is unchanged by the upgrade")
	check(JSON.stringify(current) == before, "the upgrade works on a copy")

	var settled := current.duplicate(true)
	settled.version = 5
	settled.slips = [{"kind":"hazard","storage":12,"number":1001,"site":"coop","vin":"OLD-01","vehicle":"Brown sedan"},
		{"kind":"hold","storage":12,"number":1002},{"kind":"hazard","storage":0,"number":1003,"wheel_fault":"rear"}]
	settled.stored = [{"number":1004,"route":"bridge","vin":"OPEN-04"}]
	var rebuilt_yard := SaveUpgrade.before_restore(settled,lines)
	check(rebuilt_yard.stored.size() == 2 and rebuilt_yard.stored[0].vin == "OLD-01" and rebuilt_yard.stored[0].variant == 1 and rebuilt_yard.stored[1].number == 1004,
		"old paid intake returns to the front row ahead of an unfiled tow, with holds and shop deliveries excluded")
	check(SaveUpgrade.before_restore(rebuilt_yard,lines).stored.size() == 2,"reloading a paid batch cannot duplicate the old cars")

	var old_visit := {"version":5,"ticket":{"kind":"field_visit","id":"landing","visit_step":1,"point":[-443,0,-32]}}
	var moved_visit := Dispatch.unpack(SaveUpgrade.before_restore(old_visit,lines).ticket)
	check(moved_visit.point == SaveUpgrade.Visits.CHECKS.landing.point and moved_visit.visit_step == 1 and "River Road" in moved_visit.directions,
		"an open ice barrier ticket keeps its inspection and routes Brandt to the relocated public ramp")

	# An aftermath ticket from before the observation log gains its order key.
	var aftermath := current.duplicate(true)
	aftermath.ticket.aftermath_key = "roof_car"
	aftermath.ticket.erase("observation_key")
	var keyed := SaveUpgrade.before_restore(aftermath,lines)
	check(keyed.ticket.observation_key == "order/%d/roof_car" % int(aftermath.ticket.number), "an aftermath ticket names its order")
	check(not aftermath.ticket.has("observation_key"), "the original aftermath save is left alone")

	# A version 1 job kept only its call index; the upgrade writes the ticket it implied.
	var first := current.duplicate(true)
	first.version = 1
	first.mode = "fieldwork"
	first.completed = 3
	first.erase("ticket")
	var rebuilt := SaveUpgrade.before_restore(first,lines)
	var expected := Dispatch.legacy_ticket(3,lines)
	check(rebuilt.ticket.number == expected.number and rebuilt.ticket.vin == expected.vin and rebuilt.ticket.point is Array,
		"a version 1 call becomes its packed legacy ticket")
	check(SaveUpgrade.finished_roadside("invoice",{"kind":"ditch"}) and not SaveUpgrade.finished_roadside("invoice",{"kind":"ditch","case_id":"ride"}),
		"finished roadside work leaves the open ticket, but Tou's ride stays")

	# The upgraded version 1 shift loads with its legacy call open.
	game.free()
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.saved_data = first
	game._action("play")
	check(game.job.get("vin") == expected.vin and game.mode == "fieldwork", "the rebuilt legacy call resumes")

	# Version 6 -> 7 storyline migrations: set_down active, spent set_down with/without credits_due,
	# stage 8 without flag, angie_left, and legacy mail — all idempotent across a second reload.
	var v6_setdown_active := current.duplicate(true)
	v6_setdown_active.version = 6
	v6_setdown_active.campaign = {"next": "", "ordinary_since": 0, "evidence": {"car_ring": 1.0, "angie_left": 2.0}, "angie_walked": 35.0, "released": true}
	v6_setdown_active.sightings = {"active": "set_down", "once": {"story_set_down": true}}
	var up_active := SaveUpgrade.before_restore(v6_setdown_active, lines)
	check(up_active.sightings.get("active", "") == "" and not up_active.sightings.once.has("story_set_down") and not up_active.sightings.once.has("story_departed"),
		"v6 unfinished set_down clears live descent and reoffers standstill")
	check(up_active.campaign.evidence.has("angie_consent") and not up_active.campaign.evidence.has("angie_left") and is_zero_approx(float(up_active.campaign.angie_walked)),
		"v6 angie_left converts to angie_consent and retires the walk")

	var v6_spent_credits := current.duplicate(true)
	v6_spent_credits.version = 6
	v6_spent_credits.campaign = {"next": "", "ordinary_since": 0, "evidence": {}, "released": true}
	v6_spent_credits.sightings = {"active": "", "credits_due": true, "once": {"story_set_down": true}}
	var up_credits := SaveUpgrade.before_restore(v6_spent_credits, lines)
	check(up_credits.sightings.once.get("story_departed", false) and up_credits.sightings.get("credits_due", false) and up_credits.sightings.once.get("upgraded_departure", false),
		"v6 spent set_down with credits_due marks departed for quiet credits only")

	var v6_spent_done := current.duplicate(true)
	v6_spent_done.version = 6
	v6_spent_done.campaign = {"next": "", "ordinary_since": 0, "evidence": {}, "released": true}
	v6_spent_done.sightings = {"active": "", "once": {"story_set_down": true}}
	var up_done := SaveUpgrade.before_restore(v6_spent_done, lines)
	check(up_done.sightings.once.get("story_departed", false) and not up_done.sightings.get("credits_due", false),
		"v6 spent set_down without credits_due marks departed without replaying credits")
	var up_done_twice := SaveUpgrade.before_restore(up_done, lines)
	check(up_done_twice.sightings.once.get("story_departed", false) and not up_done_twice.sightings.get("credits_due", false),
		"v7 migration stays idempotent across a second reload")
	# Also verify full Continue path on the migrated departed save marks story complete cleanly.
	game._restore(v6_spent_done)
	game._refresh()
	check(game.sightings.is_departed() and game.sightings.finale_finished() and game.state.story_status == "Story complete",
		"upgraded spent set_down loads directly into completed post-departure county")

	var v6_mail := current.duplicate(true)
	v6_mail.version = 6
	v6_mail.mode = "fieldwork"
	v6_mail.ticket = {"case_id": "mail", "kind": "hazard", "number": 1030}
	var up_mail := SaveUpgrade.before_restore(v6_mail, lines)
	check(up_mail.ticket.get("legacy_mail", false), "v6 in-progress mail ticket keeps legacy_mail compatibility")

	game.queue_free()
	await process_frame
	if failed:
		quit(1)
		return
	print("CHECKS PASSED — older saves upgrade before restore and current saves pass through")
	quit(0)
