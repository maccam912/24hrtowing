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
	game.queue_free()
	await process_frame
	if failed:
		quit(1)
		return
	print("CHECKS PASSED — older saves upgrade before restore and current saves pass through")
	quit(0)
