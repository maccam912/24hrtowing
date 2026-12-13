extends Control

const SIGN_FONT = preload("res://assets/ui/fonts/overpass.ttf")
const PRINT_SOURCE = preload("res://assets/ui/fonts/public_sans.ttf")
const MONO = preload("res://assets/ui/fonts/plex_mono.ttf")
const HAND = preload("res://assets/ui/fonts/caveat.ttf")
const FIELD = preload("res://assets/ui/fonts/architects_daughter.ttf")
const LCD = preload("res://assets/ui/fonts/dseg14.ttf")
const Documents = preload("res://scripts/desk_paper.gd")
const CabControls = preload("res://scripts/cab_controls.gd")
const ShopAccount = preload("res://scripts/shop_account.gd")

const WHITE := Color("#e8ebe0")
const INK := Color("#323e3d")
const BLUE := Color("#375067")
const LINES := Color("#84918a")
const DARK := Color("#1c292b")
const PAPER := Color("#e1dfcd")
const RUBBER := Color(0.075, 0.09, 0.09, 0.83)
const OXBLOOD := Color("#662c31")
const CREAM := Color("#ede0bb")
const AMBER := Color("#eabe76")
const STICK_RADIUS := 90.0
const THUMB_WIDTH := 130.0
const THUMB_GAP := 12.0
const HUD_MARGIN := 20.0
const TOP_ROW_Y := 16.0
const TOP_ROW_HEIGHT := 94.0
const COMPASS_WIDTH := 92.0
const COMPASS_GAP := 9.0
const PAUSE_STATUS_HEIGHT := 62
const RADIO_TAB_WIDTH := 118.0

var desk
var docs := Documents.new()
var hit_boxes: Array[Dictionary] = []
var hud_panels: Array[Rect2] = []
var hover := ""
var stick_center := Vector2.ZERO
var dim: Vector2
var unit := 1.0
var scaled: FontVariation
var subtle: FontVariation
var print_face: FontVariation
var drawn: Dictionary = {}
var collecting_terms := false
var paper_copy := PackedStringArray()
var paper_subject := ""
var debug_unlock_area := Rect2()
var debug_captions: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scaled = FontVariation.new()
	scaled.base_font = SIGN_FONT
	scaled.variation_opentype = { "weight": 735 }
	subtle = FontVariation.new()
	subtle.base_font = SIGN_FONT
	subtle.variation_opentype = { "weight": 570 }
	print_face = FontVariation.new()
	print_face.base_font = PRINT_SOURCE
	print_face.variation_opentype = { "weight": 440 }
	resized.connect(queue_redraw)

func to_page(point: Vector2) -> Vector2:
	return point / unit

func hit_at(point: Vector2) -> String:
	for i in range(hit_boxes.size() - 1, -1, -1):
		if (hit_boxes[i].rect as Rect2).has_point(point):
			return str(hit_boxes[i].id)
	return ""

# Compare a world-camera projection with the controls and gauges actually drawn
# at this aspect ratio. Captions, pedals and the clipboard can cover a sighting.
func covers_world_point(screen_fraction: Vector2) -> bool:
	var at := screen_fraction * dim
	for panel in hud_panels:
		if panel.has_point(at): return true
	return not hit_at(at).is_empty()

func key_choices() -> Array:
	var options := []
	for entry in hit_boxes:
		if not entry.id in options:
			options.append(entry.id)
	return options

func hit(id: String, r: Rect2) -> void:
	hit_boxes.append({"id":id, "rect":r})

func text(at: Vector2, value: String, font: Font, px: int, colour: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if collecting_terms:
		paper_copy.append(value)
	draw_string(font, at, value, align, width, px, colour, TextServer.JUSTIFICATION_NONE)

func multiline(at: Vector2, value: String, font: Font, px: int, colour: Color, width: float, lines: int = -1, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if collecting_terms:
		paper_copy.append(value)
	draw_multiline_string(font, at, value, align, width, px, lines, colour, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE, TextServer.JUSTIFICATION_NONE)

func fitted(r: Rect2, value: String, font: Font, px: int, colour: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	while px > 12 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
		px -= 1
	text(Vector2(r.position.x, r.get_center().y + font.get_ascent(px) * 0.38), value, font, px, colour, r.size.x, align)

func rule(x: float, y: float, width: float, colour: Color = LINES, weight: float = 1.0) -> void:
	draw_line(Vector2(x,y), Vector2(x+width,y), colour, weight, true)

# The clipped rim and two bevels catch light like the cab's molded switch caps.
func switch_face(r: Rect2, fill: Color, pressed: bool = false) -> void:
	var a := r.position
	var b := r.end
	var k := 5.0
	var rim := PackedVector2Array([a+Vector2(k,0),Vector2(b.x-k,a.y),
		Vector2(b.x,a.y+k),b-Vector2(0,k),b-Vector2(k,0),
		Vector2(a.x+k,b.y),Vector2(a.x,b.y-k),a+Vector2(0,k)])
	draw_colored_polygon(rim,fill)
	var light := Color(0.88,0.85,0.72,0.56)
	var shadow := Color(0.045,0.05,0.047,0.90)
	draw_polyline(PackedVector2Array([rim[6],rim[7],rim[0],rim[1],rim[2]]),shadow if pressed else light,1.5,true)
	draw_polyline(PackedVector2Array([rim[2],rim[3],rim[4],rim[5],rim[6]]),light if pressed else shadow,2.5,true)

func bolt(at: Vector2) -> void:
	draw_circle(at,3.2,Color("#282929"),true,-1,true)
	draw_circle(at-Vector2(0,0.6),2.4,Color("#978e78"),true,-1,true)
	draw_line(at-Vector2(1.5,-0.7),at+Vector2(1.5,-0.7),DARK,1.2,true)

func button(id: String, r: Rect2, caption: String, dark: bool = false) -> void:
	var down: bool = desk.is_down(id)
	var focus: bool = hover == id or down
	var type_size := 23 if desk.is_touch_mode() else 18
	if desk.page == "pause":
		# The truck log uses ruled entries with a protruding index tab.
		var ink := OXBLOOD if dark else INK
		draw_rect(r, Color("#d7cfb1") if focus else Color("#dedac7"))
		draw_rect(Rect2(r.position.x,r.position.y,5,r.size.y),ink)
		rule(r.position.x,r.end.y-1,r.size.x,ink)
		fitted(r.grow_individual(-23,0,-44,0),caption,scaled,type_size,ink,HORIZONTAL_ALIGNMENT_LEFT)
		arrow(Vector2(r.end.x-24,r.get_center().y),10,ink,true)
	elif desk.page == "radio" or id in ["settings_30","settings_60"]:
		# The radio's push keys and the settings selectors sit in recessed sockets.
		switch_face(r,Color("#313732"),true)
		var cap := r.grow(-4)
		if down:
			cap.position.y += 2
		switch_face(cap,Color("#525446") if focus else Color("#42473f"),down)
		var lamp := Rect2(cap.position+Vector2(8,7),Vector2(19,5))
		draw_rect(lamp,AMBER if (dark or focus) else Color("#808575"))
		var area := cap.grow_individual(-5,-10,-5,-3)
		if desk.page == "radio" and scaled.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,type_size).x > area.size.x:
			# Two lines keep long action names readable on a busy radio.
			var block := scaled.get_multiline_string_size(caption,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,type_size)
			while type_size > 12 and (block.y > area.size.y or block.x > area.size.x):
				type_size -= 1
				block = scaled.get_multiline_string_size(caption,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,type_size)
			var baseline := area.position.y+(area.size.y-block.y)*.5+scaled.get_ascent(type_size)
			multiline(Vector2(area.position.x,baseline),caption,scaled,type_size,CREAM,area.size.x,-1,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			fitted(cap.grow(-5),caption,scaled,type_size,CREAM)
	else:
		# A printed double rule gives the paper actions the edge of an ink stamp.
		var ink := OXBLOOD if dark else BLUE
		draw_rect(r,Color("#c9bda4") if focus else Color("#d6d0bc"))
		draw_rect(r.grow(-1),ink,false,2.0)
		draw_rect(r.grow(-4),ink,false,1.0)
		if desk.page == "story_debug":
			debug_captions.append({"rect":r.grow(-6),"text":caption,"px":type_size,"ink":ink})
		else:
			fitted(r.grow(-6),caption,scaled,type_size,ink)
	hit(id, r)

func _draw() -> void:
	if not desk or not scaled:
		return
	unit = maxf(0.01, minf(size.y / 600.0, size.x / 790.0))
	dim = size / unit
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * unit)
	debug_captions.clear()
	hit_boxes.clear()
	hud_panels.clear()
	drawn = desk.state
	paper_copy.clear()
	paper_subject = ""
	desk.term_notes.on_screen = false
	match desk.page:
		"story_debug":
			desk.StoryDebug.paint(self)
		"glossary":
			desk.Glossary.paint(self)
		"title":
			_title()
		"pause", "guidance", "help", "options", "yard_recovery":
			_menu()
		"":
			_hud()
			if not drawn.get("standstill_shot",false): _world_term_note()
			if desk.rehearsal_enabled and not drawn.get("standstill_shot",false):
				button("debug:open",Rect2(dim.x*.5-150,2,300,30),"STORY REHEARSAL · MENU",true)
		_:
			if desk.glance:
				_hud()
				_glance()
			else:
				_documents()
	# Submit panel captions after every opaque button face. This keeps their
	# draw order stable when Android reopens the panel after a scene rebuild.
	for caption: Dictionary in debug_captions:
		fitted(caption.rect,caption.text,scaled,caption.px,caption.ink)

# A first-use note sits in spare space beside a document. Compact sheets retain
# their full-size controls and open the same definition from their labeled tab.
func _paper_space() -> float:
	# Leave the paper and its buttons in the same place as notes come and go.
	return dim.x if dim.x < 1040.0 else dim.x-minf(dim.x-800.0,340.0)

func _paper_term_note(space: float, top: float) -> void:
	collecting_terms = false
	desk.term_notes.select(desk.page," ".join(paper_copy),paper_subject)
	if desk.term_notes.current_id.is_empty() or space == dim.x:
		return
	var width := dim.x-space-20
	var height := _term_card_height(width)
	_draw_term_card(Rect2(space,minf(top,dim.y-height-12),width,height),false)

func _inspecting_berm() -> bool:
	return not drawn.get("in_cab",true) and drawn.get("job",{}).has("field_berm") and not drawn.get("work_available",false)

func _world_term_note() -> void:
	var words := PackedStringArray()
	for key in ["drum_instruction","boom_instruction","ice_line","feedback","subtitle"]:
		words.append(drawn.get(key,""))
	if drawn.get("in_cab",true):
		words.append(drawn.get("route_cue",""))
	if drawn.get("work_available",false) and desk.is_touch_mode():
		words.append("Line load")
	var nearby := "" if drawn.get("in_cab",true) else str(drawn.get("prompt",""))
	desk.term_notes.select("","\n".join(words),nearby,drawn.get("job",{}).get("id",""))
	if desk.term_notes.current_id.is_empty() or not drawn.get("truck_stopped",true):
		return
	var collapsed := bool(drawn.get("working",false))
	var side_note := collapsed or _inspecting_berm()
	var width := 228.0 if collapsed else (330.0 if side_note else minf(494.0,dim.x-40.0))
	var height := (88. if desk.is_touch_mode() else 40.) if collapsed else _term_card_height(width,true)
	var top := TOP_ROW_Y + TOP_ROW_HEIGHT + 10.0 if desk.is_touch_mode() else 14.0
	var left := (dim.x-width)*0.5 if desk.is_touch_mode() and not side_note else 16.0
	var blockers := hud_panels.duplicate()
	for entry in hit_boxes:
		blockers.append(entry.rect)
	blockers.append(Rect2(dim*.5-Vector2(8,8),Vector2(16,16)))
	# Keep the note clear of subtitles, the sight line, and the current controls.
	var box := Rect2(left,top,width,height)
	for i in blockers.size()+1:
		var next_y := box.position.y
		for blocker: Rect2 in blockers:
			if blocker.intersects(box):
				next_y = maxf(next_y,blocker.end.y+8)
		if next_y == box.position.y:
			if collapsed:
				# Let the operator keep watching the load. The note's reading
				# time resumes once the drum stops and the sentence is back.
				var strip := Rect2(box.position,Vector2(width,40))
				var title: String = desk.term_notes.Terms.ENTRIES[desk.term_notes.current_id].title
				draw_rect(strip,RUBBER)
				draw_rect(Rect2(strip.position,Vector2(3,strip.size.y)),AMBER)
				fitted(strip.grow(-8),title + ("  ›" if desk.is_touch_mode() else "   [F1]"),scaled,19,CREAM)
				hit("term_lookup",box)
			else:
				_draw_term_card(box,true)
			return
		box.position.y = next_y
		if box.end.y > dim.y-12:
			return

func _term_card_height(width: float, on_hud := false) -> float:
	var body := print_face.get_multiline_string_size(desk.term_notes.description(on_hud),HORIZONTAL_ALIGNMENT_LEFT,width-32,19)
	return maxf(90,ceilf(body.y)+(80 if width < 320 else 57))

func _draw_term_card(box: Rect2, on_hud: bool) -> void:
	var entry: Dictionary = desk.term_notes.Terms.ENTRIES[desk.term_notes.current_id]
	sheet(box,PAPER)
	draw_rect(Rect2(box.position,Vector2(4,box.size.y)),OXBLOOD)
	var left := box.position+Vector2(15,8)
	var link := "Glossary  ›" if desk.is_touch_mode() else "F1   Glossary"
	var link_width := subtle.get_string_size(link,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+6
	var narrow := box.size.x < 320
	var title_width := box.size.x-30 if narrow else box.size.x-30-link_width
	fitted(Rect2(left,Vector2(title_width,27)),entry.title,scaled,23,INK,HORIZONTAL_ALIGNMENT_LEFT)
	var link_at := Vector2(box.end.x-15-link_width,box.end.y-29) if narrow else left+Vector2(title_width,0)
	fitted(Rect2(link_at,Vector2(link_width,27)),link,subtle,15,BLUE,HORIZONTAL_ALIGNMENT_RIGHT)
	rule(left.x,left.y+27,box.size.x-30,LINES)
	multiline(left+Vector2(0,36+print_face.get_ascent(19)),desk.term_notes.description(on_hud),print_face,19,INK,box.size.x-32)
	hit("term_lookup",box)
	if on_hud:
		hud_panels.append(box)
	desk.term_notes.on_screen = true
	desk.term_notes.mark_seen(desk.term_notes.current_id)

func _title_background() -> void:
	var shade := Color("#0d1720")
	var edge := Color(shade,0.67)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(dim.x*0.7,0),Vector2(dim.x*0.7,dim.y),Vector2(0,dim.y)]), PackedColorArray([edge, Color(shade,0), Color(shade,0), edge]))

func _title() -> void:
	_title_background()
	var w := clampf(dim.x * 0.42, 335.0, 458.0)
	var x := clampf(dim.x * 0.060, 28, 115)
	var y := dim.y * 0.25
	var r := Rect2(x, y, w, 175)
	debug_unlock_area = r
	switch_face(Rect2(r.position+Vector2(2,4),r.size),Color("#262828"))
	switch_face(r,OXBLOOD)
	draw_rect(r.grow(-7),CREAM,false,1.2)
	text(Vector2(x+24,y+35),"TAMARACK COUNTY",MONO,14,CREAM)
	text(Vector2(x+w-134,y+35),"WISCONSIN",MONO,14,CREAM,109,HORIZONTAL_ALIGNMENT_RIGHT)
	rule(x+22,y+48,w-44,CREAM)
	fitted(Rect2(x+21,y+49,w-42,78),"24 HR TOWING",scaled,73,CREAM)
	draw_rect(Rect2(x+8,y+124,w-16,36),CREAM)
	rule(x+8,y+164,w-16,CREAM,2)
	fitted(Rect2(x+20,y+124,w-40,36),"BRANDT TOWING & RECOVERY",scaled,20,OXBLOOD)
	for dx in [13.0,w-13.0]:
		bolt(Vector2(x+dx,y+14))
		bolt(Vector2(x+dx,y+153))
	var touch: bool = desk.is_touch_mode()
	var play := Rect2(x, y+198, maxf(246,w*0.65), 80 if touch else 49)
	var down: bool = desk.is_down("play")
	switch_face(play,Color("#272c29"),true)
	switch_face(play.grow(-3),CREAM if hover == "play" or down else AMBER,down)
	var key_at := Vector2(play.position.x+(35 if touch else 28),play.get_center().y)
	_ignition(key_at,1.17 if touch else 0.94,down)
	fitted(play.grow_individual(-65 if touch else -53,0,-9,0), "Continue route" if drawn.get("has_save", false) else "Start engine", scaled, 28 if touch else 22, DARK,HORIZONTAL_ALIGNMENT_LEFT)
	hit("play", play)
	_title_link("help", Vector2(x,play.end.y+16), "Operator guide")
	_title_link("options", Vector2(x+(188 if touch else 147),play.end.y+16), "Settings")
	if desk.rehearsal_enabled:
		button("debug:open",Rect2(dim.x-285,20,265,44),"STORY REHEARSAL",true)
	if drawn.get("newer_save", false):
		var note := Rect2(x, play.end.y+(110 if touch else 71), maxf(w,340), 46)
		draw_rect(note, Color("#0d1720",0.82))
		fitted(Rect2(note.position+Vector2(10,3),Vector2(note.size.x-20,20)), "A newer build saved this route. It stays on file.", subtle, 17, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		fitted(Rect2(note.position+Vector2(10,23),Vector2(note.size.x-20,20)), "This build won’t save. Update the game to continue it.", subtle, 17, AMBER, HORIZONTAL_ALIGNMENT_LEFT)

func _ignition(at: Vector2, scale_factor: float, down: bool) -> void:
	draw_set_transform(at*unit,0.40 if down else -0.28,Vector2.ONE*unit*scale_factor)
	draw_circle(Vector2.ZERO,17.0,Color("#423e33"),true,-1,true)
	draw_circle(Vector2.ZERO,14.5,Color("#c6c1ab"),true,-1,true)
	draw_arc(Vector2.ZERO,13.3,PI,TAU,28,Color("#f5ead1"),1.7,true)
	draw_circle(Vector2.ZERO,10.8,Color("#666858"),true,-1,true)
	draw_line(Vector2(-7,0),Vector2(7,0),DARK,4,true)
	draw_line(Vector2(-2,-1),Vector2(9,4),Color("#dbd4bd"),4.0,true)
	var bow := PackedVector2Array([Vector2(7,1),Vector2(15,0),Vector2(23,6),Vector2(20,13),Vector2(12,13),Vector2(5,7)])
	draw_colored_polygon(bow,Color("#29312f"))
	draw_line(bow[0],bow[1],Color("#788171"),1.5,true)
	draw_circle(Vector2(17,7),2.3,Color("#b7ad89"),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)

func _title_link(id: String, at: Vector2, label: String) -> void:
	var touch: bool = desk.is_touch_mode()
	var r := Rect2(at,Vector2(176,78) if touch else Vector2(134,39))
	switch_face(r,Color("#4a453a") if hover == id else RUBBER,desk.is_down(id))
	fitted(r.grow(-6), label, subtle, 23 if touch else 18, CREAM)
	hit(id,r)

func _menu() -> void:
	if not desk.started:
		_title_background()
	draw_rect(Rect2(Vector2.ZERO,dim), Color(0.035,0.05,0.06,0.67))
	var space := _paper_space() if desk.page == "guidance" else dim.x
	var width := minf(730, space-52)
	var touch: bool = desk.is_touch_mode()
	var height := 506 if touch else 452
	if desk.page == "pause":
		height += PAUSE_STATUS_HEIGHT
	elif desk.page == "guidance":
		height = mini(568,floori(dim.y-32))
	elif desk.page == "options":
		height = 552 if touch else 464
	var p := Rect2((space-width)*0.5,(dim.y-height)*0.5,width,height)
	switch_face(p.grow(9),Color("#533f32"))
	sheet(p,PAPER)
	draw_line(p.position+Vector2(16,0),Vector2(p.position.x+16,p.end.y),Color("#b99283"),1.3)
	var x := p.position.x+28
	var y := p.position.y+28
	text(Vector2(x,y), "BRANDT TOWING & RECOVERY   /   ESKER, WIS.", MONO, 12, BLUE)
	var heading: String = {"pause":"Truck log","guidance":"Directions & next action","options":"Cab settings","help":"Operator guide","yard_recovery":"Recover to yard?"}[desk.page]
	text(Vector2(x,y+47),heading,scaled,40,INK)
	rule(x,y+62,width-56,OXBLOOD,2.5)
	rule(x,y+67,width-56,OXBLOOD)
	match desk.page:
		"pause":
			var status_rect := Rect2(x,y+81,width-56,56)
			draw_rect(status_rect,Color("#d7cfb1"))
			text(status_rect.position+Vector2(13,21),str(drawn.get("story_status","")).to_upper(),MONO,16,OXBLOOD)
			fitted(Rect2(x+13,y+103,width-82,31),str(drawn.get("story_next","")),subtle,23,INK,HORIZONTAL_ALIGNMENT_LEFT)
			var first_row := y+91+PAUSE_STATUS_HEIGHT
			var row := 88 if touch else 68
			var button_height := 78 if touch else 52
			if drawn.get("in_cab",false) and drawn.get("truck_stopped",false):
				var resume_width := (width-68)*.58
				button("close",Rect2(x,first_row,resume_width,button_height),"Return to work",true)
				button("cab_heat",Rect2(x+resume_width+12,first_row,width-68-resume_width,button_height),"Heater & window")
			else:
				button("close",Rect2(x,first_row,width-56,button_height),"Return to work",true)
			var half := (width-56-12)*0.5
			button("guidance", Rect2(x,first_row+row,half,button_height),"Directions & next action")
			button("glossary", Rect2(x+half+12,first_row+row,half,button_height),"Glossary" if touch else "Glossary [F1]")
			var can_recover: bool = drawn.get("can_recover_to_yard",false)
			button("help", Rect2(x,first_row+row*2,half if can_recover else width-56,button_height),"Operator guide")
			if can_recover:
				button("yard_recovery", Rect2(x+half+12,first_row+row*2,half,button_height),"Stuck? Recover to yard")
			button("options", Rect2(x,first_row+row*3+18,half,button_height),"Cab settings")
			button("title", Rect2(x+half+12,first_row+row*3+18,half,button_height),"Title screen")
		"yard_recovery":
			var charge := ShopAccount.YARD_RECOVERY_PRICE
			text(Vector2(x,y+105),"COUNTY GARAGE   /   WRECKER CALL",MONO,15,BLUE)
			var trip := "The county will bring you and the wrecker back to Brandt’s yard."
			if drawn.get("recovery_restarts_job",false):
				trip += " Contract %04d restarts at the original scene." % drawn.job.number
			if drawn.get("fuel_eta",0) > 0:
				trip += " Dispatch will cancel the fuel delivery."
			multiline(Vector2(x,y+150),trip,print_face,23,INK,width-56)
			multiline(Vector2(x,y+239),"The tow costs $%.2f. Any unpaid balance comes out of your next county payments. Completed slips and notes stay in your log." % charge,print_face,21,INK,width-56)
			var half := (width-68)*0.5
			var h := 78 if touch else 52
			var top := p.end.y-28-h
			button("close",Rect2(x,top,half,h),"Cancel")
			button("confirm_yard_recovery",Rect2(x+half+12,top,half,h),"Recover   ·   $%.2f" % charge,true)
		"guidance":
			collecting_terms = true
			var footer_y := p.end.y-(100 if touch else 68)
			var pages := _guidance(Vector2(x,y+98),width-56,footer_y-y-106)
			_paper_term_note(space,p.position.y+12)
			var key_height := 82 if touch else 44
			button("close",Rect2(x,footer_y,148,key_height),"Back")
			if pages > 1:
				var label := "More" if desk.guidance_page+1 < pages else "First"
				button("next_guidance",Rect2(x+160,footer_y,180,key_height),"%s  %d/%d" % [label,desk.guidance_page+1,pages])
			_term_lookup(Rect2(p.end.x-250,footer_y,222,key_height))
		"options":
			text(Vector2(x,y+96), "FRAME RATE", MONO, 14, BLUE)
			var current: int = int(drawn.get("frame_rate",desk.fps))
			var height_key := 78 if touch else 52
			var row_gap := 10 if touch else 12
			button("settings_30",Rect2(x,y+106,166,height_key), "30 FPS", current==30)
			button("settings_60",Rect2(x+178,y+106,166,height_key), "60 FPS", current==60)
			var assists_y := y+106+height_key+28
			text(Vector2(x,assists_y),"ASSISTS",MONO,14,BLUE)
			var row2 := assists_y+10
			var half := (width-68)*0.5
			button("settings_anchors",Rect2(x,row2,half,height_key),"Tow eyes   /   %s" % ("On" if drawn.get("suggested_anchors",true) else "Off"))
			var prompt_mode := str(drawn.get("action_prompts","auto"))
			var prompt_label: String = str({"auto":"First 3 tows","on":"Always on","off":"Off"}.get(prompt_mode,"First 3 tows"))
			button("settings_prompts",Rect2(x+half+12,row2,half,height_key),"Prompts   /   %s" % prompt_label)
			var guide_y := row2+height_key+row_gap
			var guide_on := bool(drawn.get("tow_guidance",false))
			button("settings_tow_guidance",Rect2(x,guide_y,208,height_key),"Tow guide   /   %s" % ("On" if guide_on else "Off"),guide_on)
			multiline(Vector2(x+222,guide_y+(31 if touch else 19)),"Cream arrows mark parking and the next action on jobs and tracked favors. Always on for the tutorial.",print_face,18,INK,width-278)
			button("close",Rect2(x,p.end.y-(90 if touch else 67),155,height_key),"Back")
			button("privacy",Rect2(x+width-248,p.end.y-(90 if touch else 67),192,height_key),"Privacy policy")
		"help":
			var line_y := y+94
			var entries: Array
			if desk.is_touch_mode():
				entries = [["DRIVE","Hold either side of the wheel to steer. Hold GAS to accelerate. Pull the horn cord to sound the air horns."],["BRAKE / REV","Hold the brake to stop. Press it again from rest to back up."],["CAMERA","Tap CAB VIEW or CHASE VIEW to switch while driving."],["ON FOOT","Stop and tap EXIT CAB. Walk with the pad. Drag to look."],["SIDE PANEL","Hold WINCH to reel. Release it to let tension ease."],["DISPATCH","Tap DIRECTIONS for your route. Tap RADIO for calls and reports."],["PAPER","PLAT and SLIP open a lap view while moving."]]
			else:
				entries = [["W A S D","Drive or walk. Use the mouse to look around."],["E","Step out, climb aboard, or use the point you face."],["SPACE","Brake in the cab. Hold at the side panel to winch."],["R   /   T","R opens the cab radio. T asks Arlene for directions."],["M   /   J","Open the plat book or tow slip. Press again to stow."],["C","Switch between chase and cab view while driving."],["ESC","Put down a document or open the truck log."]]
			for entry in entries:
				text(Vector2(x,line_y),entry[0],MONO,15,BLUE)
				text(Vector2(x+132,line_y),entry[1],print_face,17,INK)
				rule(x,line_y+11,width-56,Color("#b4b7a9"))
				line_y += 34 if entries.size() > 6 else 39
			button("close",Rect2(x,y+344,148,78 if touch else 44),"Back")
			button("glossary",Rect2(p.end.x-250,y+344,222,78 if touch else 44),"Glossary" if touch else "Glossary [F1]")

func sheet(p: Rect2, colour: Color) -> void:
	draw_rect(Rect2(p.position+Vector2(5,8),p.size), Color(0,0,0,0.4))
	draw_rect(Rect2(p.position+Vector2(2,3),p.size), colour.darkened(.25))
	draw_rect(p,colour)
	rule(p.position.x+1,p.position.y+1,p.size.x-2,colour.lightened(0.2))
	rule(p.position.x+1,p.end.y-2,p.size.x-2,colour.darkened(0.17))

func _term_lookup(r: Rect2) -> void:
	var id: String = desk.term_notes.current_id
	var entry: Dictionary = desk.Glossary.Terms.ENTRIES.get(id,{})
	if entry.is_empty():
		button("term_lookup",r,"Glossary")
		return
	desk.term_notes.mark_seen(id)
	var title: String = entry.title
	if not desk.is_touch_mode():
		var label := "Define "+title
		if subtle.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x > r.size.x-12:
			label = "Define"
		button("term_lookup",r,label)
		return
	button("term_lookup",r,"")
	var label_ink := CREAM if desk.page == "radio" else BLUE
	var area := r.grow(-6)
	fitted(Rect2(area.position,Vector2(area.size.x,19)),"DEFINE",MONO,13,label_ink)
	var px := 18
	var text_size := subtle.get_multiline_string_size(title,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,px)
	while px > 12 and (text_size.y > area.size.y-23 or text_size.x > area.size.x):
		px -= 1
		text_size = subtle.get_multiline_string_size(title,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,px)
	var baseline := area.position.y+19+(area.size.y-19-text_size.y)*.5+subtle.get_ascent(px)
	multiline(Vector2(area.position.x,baseline),title,subtle,px,label_ink,area.size.x,-1,HORIZONTAL_ALIGNMENT_CENTER)

func _documents() -> void:
	draw_rect(Rect2(Vector2.ZERO,dim),Color(0.035,0.05,0.06,0.68))
	var space := _paper_space()
	var width := minf(846,space-58)
	var touch: bool = desk.is_touch_mode()
	var tab_height := 80 if touch else 36
	var top := (dim.y-486)*0.5-(tab_height*0.5 if touch else 9.0)
	var p := Rect2((space-width)*0.5,top,width,486)
	collecting_terms = true
	docs.paint(self,p,desk.page,drawn)
	_paper_term_note(space,top+14)
	if desk.page in ["cab_heat","deputy_call","mail_reply"]:
		button("close",Rect2(p.end.x-180,p.end.y,180,tab_height),"End call" if desk.page == "deputy_call" else "Back to cab",true)
		_term_lookup(Rect2(p.position.x,p.end.y,152,tab_height))
		return
	if desk.page in ["west_custody","bulk_pump","reserve_transfer","checked_tape","storage_tag","register_card","impound_register"]:
		button("close",Rect2(p.end.x-148,p.end.y,148,tab_height),"Hang up" if desk.page == "bulk_pump" else "Step away",true)
		_term_lookup(Rect2(p.position.x,p.end.y,152,tab_height))
		return
	# Labeled tabs project beyond the paper's bottom edge.
	var tabs := [["slip","Slip" if touch else "Slip [J]"],["map","Plat book" if touch else "Plat [M]"],["radio","Radio" if touch else "Radio [R]"],["fax","Fax"],["parts","Shop"]]
	if desk.page == "map":
		tabs[1] = ["turn_plat","‹ Esker sheet" if desk.east_sheet else "East sheet ›"]
	if not str(drawn.get("custody_text","")).is_empty():
		tabs.append(["custody","Custody"])
	if drawn.get("field_available",false):
		tabs.append(["field","Field book"])
	tabs.append(["term_lookup","Glossary"])
	var tab_gap := 4 if touch else 3
	var stow_width := 94 if touch else 108
	var strip_width := maxf(width,stow_width+tabs.size()*(80+tab_gap)) if touch else width
	var tab_x := (space-strip_width)*0.5
	var width_tab := (strip_width-stow_width)/tabs.size()-tab_gap
	for tab in tabs:
		var tab_box := Rect2(tab_x,p.end.y,width_tab,tab_height)
		if tab[0] == "term_lookup":
			_term_lookup(tab_box)
			tab_x+=width_tab+tab_gap
			continue
		var active: bool = desk.page == tab[0]
		draw_rect(tab_box,AMBER if hover == tab[0] else (CREAM if active else Color("#bcb79f")))
		rule(tab_x+3,tab_box.end.y-4,width_tab-6,OXBLOOD if active else Color("#8a876f"),4 if active else 1)
		fitted(tab_box.grow(-3),tab[1],subtle,22 if touch else 17,INK)
		hit(tab[0],tab_box)
		tab_x+=width_tab+tab_gap
	button("close",Rect2(tab_x,p.end.y,stow_width,tab_height),"Stow" if touch else "Stow [Esc]",true)

func _glance() -> void:
	var width := minf(353, dim.x*.38)
	if desk.is_touch_mode():
		var controls_width := HUD_MARGIN + 2*THUMB_WIDTH + THUMB_GAP
		width = minf(width, dim.x-2*(controls_width+12))
	var p := Rect2((dim.x-width)*0.5,dim.y-183,width,160)
	draw_set_transform(Vector2(p.position.x,p.position.y)*unit, -0.024, Vector2.ONE*unit)
	docs.glance(self,Rect2(0,0,p.size.x,p.size.y),desk.page,drawn)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE*unit)
	hit("close",p)

func _guidance(at: Vector2, width: float, height: float) -> int:
	var entries: Array[Dictionary] = []
	var route: Dictionary = desk.road_note
	if not route.is_empty():
		entries.append(route)
	var title := str(drawn.get("hint_title",""))
	var instruction := str(drawn.get("hint_action",""))
	if instruction.is_empty():
		title = str(drawn.get("job",{}).get("title","Recovery procedure"))
		instruction = str(drawn.get("progress",""))
	if not instruction.is_empty():
		entries.append({"title":title,"instruction":instruction})
	var prompt := str(drawn.get("prompt",""))
	if not prompt.is_empty() and prompt != instruction:
		var label := "Nearby action   /   USE" if desk.is_touch_mode() else "Nearby action   /   E"
		if drawn.get("work_available",false):
			label = "Winch control"
		entries.append({"title":label,"instruction":prompt})

	var pages: Array = [[]]
	var used := 0.0
	for entry in entries:
		var maneuver := str(entry.get("maneuver",""))
		var inset := 0.0 if maneuver.is_empty() else 49.0
		var body_height := subtle.get_multiline_string_size(entry.instruction,HORIZONTAL_ALIGNMENT_LEFT,width-inset,21).y
		var separator := 15 + maxf(32,body_height)
		if used > 0 and used+separator > height:
			pages.append([])
			used = 0.0
		pages.back().append({"entry":entry,"y":used,"inset":inset,"rule_y":used+separator})
		used += separator+26
	desk.guidance_page = posmod(desk.guidance_page,pages.size())
	for row: Dictionary in pages[desk.guidance_page]:
		var entry: Dictionary = row.entry
		text(at+Vector2(0,row.y),str(entry.title).to_upper(),MONO,15,OXBLOOD)
		var body := at+Vector2(row.inset,row.y+7)
		if row.inset > 0:
			_pencil_arrow(body+Vector2(-28,16),entry.maneuver)
		multiline(body+Vector2(0,subtle.get_ascent(21)),entry.instruction,subtle,21,INK,width-row.inset)
		rule(at.x,at.y+row.rule_y,width,Color("#b4b7a9"))
	return pages.size()

func _recovery_levers() -> void:
	var width := minf(365,dim.x-32.)
	var rect := Rect2((dim.x-width)*.5,dim.y-112,width,70)
	draw_rect(rect,RUBBER)
	draw_rect(rect,Color("#ad9a76"),false,1.4)
	fitted(Rect2(rect.position+Vector2(8,3),Vector2(width-16,30)),str(drawn.get("boom_instruction",drawn.get("drum_instruction",""))),subtle,20,CREAM)
	var keys := "↑  RAISE    →  SWING IN    ↓  LOWER" if desk.is_touch_mode() else "W  RAISE    D  SWING IN    S  LOWER"
	if drawn.get("roof_slew",false):
		keys = "↑  HOIST    ←  SLEW OUT    ↓  LOWER" if desk.is_touch_mode() else "W  HOIST    A  SLEW OUT    S  LOWER"
	if drawn.has("drum_instruction"):
		keys = "↑/↓ MAIN IN/OUT    ←/→ CHECK IN/OUT" if desk.is_touch_mode() else "W/S MAIN IN/OUT    A/D CHECK IN/OUT"
	fitted(Rect2(rect.position+Vector2(8,34),Vector2(width-16,27)),keys,MONO,15,AMBER)
	hud_panels.append(rect)

func _pencil_arrow(center: Vector2, maneuver: String) -> void:
	var stem := PackedVector2Array()
	var head := PackedVector2Array()
	match maneuver:
		"left", "right":
			var side := 1 if maneuver == "right" else -1
			stem = PackedVector2Array([Vector2(-8*side,14),Vector2(-8*side,-1),Vector2(-5*side,-6),Vector2(13*side,-7)])
			head = PackedVector2Array([Vector2(5*side,-14),Vector2(14*side,-7),Vector2(6*side,1)])
		"around":
			stem = PackedVector2Array([Vector2(10,14),Vector2(10,-5),Vector2(7,-12),Vector2(1,-15),Vector2(-6,-13),Vector2(-10,-7),Vector2(-10,6)])
			head = PackedVector2Array([Vector2(-16,-1),Vector2(-10,8),Vector2(-3,0)])
		"ahead":
			stem = PackedVector2Array([Vector2(-1,15),Vector2(0,-13)])
			head = PackedVector2Array([Vector2(-9,-5),Vector2(0,-15),Vector2(8,-6)])
	for stroke: PackedVector2Array in [stem,head]:
		for i in stroke.size():
			stroke[i] += center
		draw_polyline(stroke,BLUE,3.6,true)

# The requested turn has its own strip. A long transmission can span several
# junctions, so the next maneuver must remain live while its pages advance.
func _turn_strip(words: String, top: float) -> float:
	var move := str(drawn.get("route_maneuver",""))
	var inset := 55.0 if move in ["left","right","around","ahead"] else 15.0
	var size_px := 20 if desk.is_touch_mode() else 18
	var length := minf(minf(dim.x-116,674)-inset-15,ceilf(subtle.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x))
	var lines := subtle.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,length,size_px)
	var box := Rect2(0,top,length+inset+15,maxf(44.,lines.y+12.))
	box.position.x = (dim.x-box.size.x)*.5
	# A wide phone has space between the four hardware keys and the compass.
	# Take that space first to leave the road and headlights unobscured.
	if desk.is_touch_mode() and not desk.rehearsal_enabled:
		var left := HUD_MARGIN+4*(RADIO_TAB_WIDTH+THUMB_GAP)
		var room := _touch_camera_box().position.x-COMPASS_WIDTH-COMPASS_GAP-left-THUMB_GAP
		if room >= 308:
			var narrow := minf(length,room-inset-15)
			var wrapped := subtle.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,narrow,size_px)
			if wrapped.y+12 <= TOP_ROW_HEIGHT:
				lines = wrapped
				length = narrow
				box.size = Vector2(narrow+inset+15,maxf(44.,lines.y+12.))
				box.position = Vector2(left+(room-box.size.x)*.5,TOP_ROW_Y+(TOP_ROW_HEIGHT-box.size.y)*.5)
	draw_rect(box,Color("#172623",.95))
	if inset > 15:
		draw_rect(Rect2(box.position,Vector2(44,box.size.y)),CREAM)
		_pencil_arrow(box.position+Vector2(22,box.size.y*.5),move)
	else:
		draw_rect(Rect2(box.position,Vector2(3,box.size.y)),CREAM)
	var baseline := box.get_center().y-lines.y*.5+subtle.get_ascent(size_px)
	multiline(Vector2(box.position.x+inset,baseline),words,subtle,size_px,CREAM,length)
	hud_panels.append(box)
	return maxf(top,box.end.y+6)

func _edge_cue(direction: Vector2) -> void:
	# A small pair of open chevrons points toward the off-camera brackets.
	# Keep it out of the thumb zones and never make it another button.
	var side := absf(direction.x) > .6
	var center := dim*.5
	if side:
		center.x = 30 if direction.x < 0 else dim.x-30
		center.y += direction.y*48
	else:
		center.x += direction.x*dim.x*.24
		center.y = 33 if direction.y < 0 else dim.y-33
		if desk.is_touch_mode() and direction.y < 0:
			center.x = clampf(center.x,424.,dim.x-310)
		if direction.y > 0 and _inspecting_berm() and not drawn.get("feedback","").is_empty():
			center.y = dim.y*.72
	var normal := direction.orthogonal()
	for depth: float in [-7.,6.]:
		var tip := center+direction*depth
		var back := tip-direction*9.
		var points := PackedVector2Array([back+normal*11.,tip,back-normal*11.])
		draw_polyline(points,INK,7.,true)
		draw_polyline(points,CREAM,3.5,true)
	hud_panels.append(Rect2(center-Vector2.ONE*22,Vector2.ONE*44))

func _hud() -> void:
	var exterior: bool = drawn.get("standstill_shot",false)
	if exterior:
		var matte := dim.y*.044
		draw_rect(Rect2(0,0,dim.x,matte),Color("#0c1011"))
		draw_rect(Rect2(0,dim.y-matte,dim.x,matte),Color("#0c1011"))
		if desk.is_touch_mode(): _control("pause",Rect2(dim.x-74,4,66,60),"")
	var work_bounds: Rect2 = drawn.get("tow_work_bounds",Rect2())
	work_bounds = Rect2(work_bounds.position*dim,work_bounds.size*dim)
	if work_bounds.has_area(): hud_panels.append(work_bounds)
	if drawn.get("tower_glasses",false):
		_field_glasses()
	if drawn.has("boom_instruction") or drawn.has("drum_instruction"): _recovery_levers()
	if drawn.has("ice_line"):
		var meter := Rect2(dim.x*.5-87.,dim.y-160.,174,34)
		draw_rect(meter,RUBBER)
		draw_rect(meter,Color("#ac9c7e"),false,1.)
		fitted(meter.grow(-3),drawn.ice_line,MONO,16,AMBER)
		hud_panels.append(meter)
	if not drawn.get("in_cab",true):
		var edge: Vector2 = drawn.get("tow_work_edge",Vector2.ZERO)
		if not edge.is_zero_approx() and not drawn.get("work_available",false): _edge_cue(edge)
		draw_circle(dim*0.5,1.7,Color(0.08,0.11,0.13,0.70))
		draw_circle(dim*0.5,1.0,Color(0.92,0.95,0.90,0.82))
		var plate_number := str(drawn.get("license_plate",""))
		if not plate_number.is_empty():
			var right := dim.x-HUD_MARGIN
			if desk.is_touch_mode(): right -= TOP_ROW_HEIGHT+THUMB_GAP
			var tag := Rect2(right-144,TOP_ROW_Y,144,49)
			hud_panels.append(tag)
			draw_rect(tag,CREAM)
			draw_rect(tag.grow(-2),INK,false,1.5)
			fitted(Rect2(tag.position+Vector2(4,3),Vector2(136,15)),"LICENSE PLATE",MONO,12,INK)
			fitted(Rect2(tag.position+Vector2(4,18),Vector2(136,27)),plate_number,MONO,22,DARK)
	var feedback := str(drawn.get("feedback",""))
	var words: String = str(drawn.get("subtitle","")).strip_edges()
	var touch: bool = desk.is_touch_mode()
	var dash_bottom := dim.y-HUD_MARGIN
	var caption_top := TOP_ROW_Y+TOP_ROW_HEIGHT+10
	if drawn.get("in_cab",true) and not exterior and not desk.glance:
		var turn := str(drawn.get("route_cue",""))
		if feedback == turn: feedback = ""
		var tutorial_step := Documents.TutorialTow.matches(drawn.get("job",{})) and not feedback.is_empty()
		if not turn.is_empty() and not tutorial_step:
			if turn == words: words = ""
			caption_top = _turn_strip(turn,caption_top)
	if not words.is_empty() and not desk.glance:
		var body := 21 if touch else 19
		var available := minf(710,dim.x-100)
		var line_height := subtle.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,available-30,body).y
		var height := 36+line_height
		var top := caption_top if touch and not exterior else dim.y-24-height
		var box := Rect2((dim.x-available)*0.5,top,available,height)
		if not touch: dash_bottom = top-8
		hud_panels.append(box)
		draw_rect(box,Color(0.035,0.048,0.055,0.92))
		draw_rect(Rect2(box.position,Vector2(3,box.size.y)),AMBER)
		var who := str(drawn.get("speaker","DISPATCH")).to_upper()
		fitted(Rect2(box.position+Vector2(15,3),Vector2(available-30,22)),who,MONO,15,AMBER,HORIZONTAL_ALIGNMENT_LEFT)
		multiline(box.position+Vector2(15,25+subtle.get_ascent(body)),words,subtle,body,WHITE,box.size.x-30)
	if exterior: return
	if not feedback.is_empty() and not desk.glance:
		var line_width := minf(dim.x-180,580)
		var inspection := _inspecting_berm()
		var on_dash: bool = inspection or drawn.get("guided_cab",false) or (touch and drawn.get("in_cab",true) and dim.x >= 960)
		if on_dash and touch:
			var controls_width := HUD_MARGIN+(2*STICK_RADIUS+8 if inspection else 2*THUMB_WIDTH+THUMB_GAP)
			line_width = minf(line_width,dim.x-2*(controls_width+20))
		elif touch and drawn.get("work_available",false):
			line_width = minf(line_width,dim.x-2*(HUD_MARGIN+144+22))
		var size_prompt := 18 if on_dash else 19
		var length := minf(line_width,ceilf(subtle.get_string_size(feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,size_prompt).x))
		var height := subtle.get_multiline_string_size(feedback,HORIZONTAL_ALIGNMENT_CENTER,length,size_prompt).y
		var box := Rect2((dim.x-length)*.5-10,dim.y*.555,length+20,maxf(33,height+10))
		if on_dash:
			box.position.y = dash_bottom-box.size.y
		elif work_bounds.has_area() and work_bounds.grow(6).intersects(box):
			box.position.y = dim.y*.44-box.size.y
		hud_panels.append(box)
		draw_rect(box, Color(0.045,0.065,0.07,0.77))
		draw_rect(Rect2(box.position,Vector2(2,box.size.y)),AMBER)
		multiline(box.position+Vector2(10,5+subtle.get_ascent(size_prompt)),feedback,subtle,size_prompt,WHITE,length,-1,HORIZONTAL_ALIGNMENT_CENTER)
	if not str(drawn.get("readable_fire_plate","")).is_empty() and not desk.is_touch_mode():
		var read_key := Rect2(16,60,197,36)
		hud_panels.append(read_key)
		draw_rect(read_key,RUBBER)
		var plate := Rect2(read_key.position+Vector2(3,3),Vector2(77,30))
		draw_rect(plate,Color("#254e40"))
		draw_rect(plate.grow(-1),CREAM,false,1.0)
		fitted(plate,drawn.readable_fire_plate,scaled,21,WHITE)
		fitted(Rect2(plate.end.x+3,read_key.position.y,111,36),"G   Check plat",subtle,16,WHITE)
	if drawn.get("in_cab",true):
		_driving_view()
		if drawn.get("passenger_drop",false) and not desk.is_touch_mode():
			var latch := Rect2(16,16,205,36)
			draw_rect(latch,RUBBER)
			fitted(latch,"E   Let the passenger out",subtle,17,WHITE)
	if not desk.is_touch_mode() and (drawn.get("roof_ladder",false) or drawn.get("tower_height",-1.0) >= 0.0 or drawn.get("tower_action","") == "tower_ladder"):
		_ladder_keys()
	if desk.is_touch_mode():
		_mobile()
		if drawn.get("work_available",false) and not drawn.get("in_cab",true):
			_tension_dial()
	if drawn.has("milk_load") and (drawn.get("work_available",false) or drawn.get("in_cab",false) or drawn.get("phase","") == "loaded"):
		_milk_load_dial(drawn.milk_load)

const TOWER_LABELS := {"tower_ladder":"LADDER","tower_off":"STEP OFF","tower_glass":"GLASSES","tower_lower":"LOWER","tower_note":"NOTE CAR"}

func _ladder_keys() -> void:
	var action := str(drawn.get("tower_action",""))
	var controls := "" if action == "tower_ladder" else ("S   Descend" if drawn.get("tower_top",false) else "W / S   Climb")
	if drawn.get("roof_ladder",false):
		controls = "W / S   Climb"
		if drawn.get("roof_action","") in ["roof_off","roof_top"]: controls += "     E   Step off"
	if TOWER_LABELS.has(action):
		var verb := "Take ladder" if action == "tower_ladder" else str(drawn.prompt)
		controls += ("     " if not controls.is_empty() else "") + "E   " + verb
	var width := subtle.get_string_size(controls,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x + 24
	var box := Rect2(16,16,width,36)
	hud_panels.append(box)
	draw_rect(box,RUBBER)
	fitted(box.grow(-5),controls,subtle,17,WHITE)

func _field_glasses() -> void:
	# The rubber eyecups frame the real county view. Leave the middle clear.
	var radius := Vector2(dim.x*.48,dim.y*.46)
	for side: float in [-1.0,1.0]:
		var lip := PackedVector2Array()
		for step in 65:
			var angle := PI*step/64.
			var x := cos(angle)
			var y := sin(angle)*(.90+.15*absf(x))
			lip.append(dim*.5 + Vector2(x*radius.x,side*y*radius.y))
		var brim := lip.duplicate()
		var edge_y := 0.0 if side < 0.0 else dim.y
		brim.append(Vector2(0,dim.y*.5))
		brim.append(Vector2(0,edge_y))
		brim.append(Vector2(dim.x,edge_y))
		brim.append(Vector2(dim.x,dim.y*.5))
		draw_colored_polygon(brim,Color("#101417"))
		draw_polyline(lip,Color("#44494a"),4,true)
	# A magnetic scale floats below the sight line in the lower lens.
	var heading := float(drawn.get("glass_bearing",0))
	var bearing := posmod(roundi(heading/45.0),8)
	var compass := "%s   %03d°" % [["N","NE","E","SE","S","SW","W","NW"][bearing],posmod(roundi(heading),360)]
	var plate := Rect2(dim.x*.5-59,dim.y*.91,118,28)
	draw_rect(plate,Color("#101417"))
	fitted(plate,compass,MONO,18,CREAM)

func _touch_camera_box() -> Rect2:
	return Rect2(dim.x-HUD_MARGIN-TOP_ROW_HEIGHT-THUMB_GAP-140,TOP_ROW_Y,140,TOP_ROW_HEIGHT)

func _dash_key(box: Rect2, key_label: String, caption: String) -> void:
	hud_panels.append(box)
	switch_face(box,RUBBER)
	var key := Rect2(box.position+Vector2(6,5),Vector2(27,26))
	switch_face(key,CREAM)
	fitted(key,key_label,scaled,18,DARK)
	fitted(box.grow_individual(-37,-2,-6,-2),caption,subtle,17,WHITE)

func _driving_view() -> void:
	var chase: bool = drawn.get("driving_view","chase") == "chase"
	var right := dim.x-HUD_MARGIN
	var destination := "CAB VIEW" if chase else "CHASE VIEW"
	var camera_box: Rect2
	if desk.is_touch_mode():
		camera_box = _touch_camera_box()
		_control("camera",camera_box,destination)
	else:
		camera_box = Rect2(right-165,16,165,37)
		_dash_key(camera_box,"C","Switch to cab" if chase else "Switch to chase")
	var show_beacons: bool = not chase and drawn.get("beacons_active",false)
	var compass := Rect2(camera_box.position.x-COMPASS_WIDTH-COMPASS_GAP,7,COMPASS_WIDTH,41)
	if not desk.is_touch_mode() and not desk.glance:
		var route_key := Rect2(compass.position.x-COMPASS_GAP-135,16,135,37)
		_dash_key(route_key,"T","Directions")
		hit("talk_in",route_key)
		if drawn.get("guide_radio",false):
			var radio_key := Rect2(route_key.position + Vector2.DOWN*(route_key.size.y+4),route_key.size)
			_dash_key(radio_key,"R","Radio")
			_guide_corners(radio_key)
			hit("radio",radio_key)
	hud_panels.append(compass)
	_dash_compass(compass)
	var meter := Rect2(compass.position.x,compass.end.y+1,COMPASS_WIDTH,49)
	hud_panels.append(meter)
	switch_face(meter,Color("#292d29"),true)
	draw_rect(meter.grow(-4),Color("#151b18"))
	fitted(Rect2(meter.position+Vector2(7,1),Vector2(42,29)),"%d" % roundi(absf(float(drawn.get("speed_mph",0)))),LCD,23,AMBER,HORIZONTAL_ALIGNMENT_RIGHT)
	fitted(Rect2(meter.position+Vector2(53,2),Vector2(32,27)),"MPH",MONO,13,CREAM)
	var tank := clampf(float(drawn.get("fuel",1.0)),0.0,1.0)
	var fuel_ink := Color("#f79775") if tank <= 0.15 else AMBER
	fitted(Rect2(meter.position+Vector2(4,28),Vector2(84,17)),"FUEL %d%%" % ceili(tank*100.0),MONO,14,fuel_ink)
	if show_beacons:
		var indicator := Rect2(meter.position.x,meter.end.y+1,meter.size.x,20)
		hud_panels.append(indicator)
		switch_face(indicator,RUBBER)
		fitted(indicator,"BEACONS",MONO,16,AMBER)

func _dash_compass(box: Rect2) -> void:
	switch_face(box,Color("#42443d"))
	draw_rect(box.grow(-4),Color("#171e1b"))
	var center := box.get_center()
	var degrees := fposmod(float(drawn.get("heading_degrees", 0.0)), 360.0)
	fitted(Rect2(box.position+Vector2(6,1),Vector2(38,25)),str(drawn.get("heading","N")),scaled,21,CREAM)
	fitted(Rect2(box.position+Vector2(44,1),Vector2(42,25)),"%03d°" % posmod(roundi(degrees),360),MONO,14,CREAM)
	# Marks travel past the fixed orange lubber line as the truck turns.
	for i in range(floori(degrees/5.0)-5, ceili(degrees/5.0)+6):
		var x := center.x + (i*5.0 - degrees)*1.65
		if absf(x-center.x) > 35:
			continue
		draw_line(Vector2(x,box.end.y-8),Vector2(x,box.end.y-(15 if posmod(i,3)==0 else 12)),CREAM,1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(center.x-4,box.end.y-4),Vector2(center.x,box.end.y-11),Vector2(center.x+4,box.end.y-4)]),AMBER)

func _mobile() -> void:
	var left := HUD_MARGIN
	var tabs := [["radio","RADIO"],["map","PLAT"],["slip","SLIP"]]
	var tab_width := RADIO_TAB_WIDTH
	if drawn.get("in_cab",true) and not desk.glance:
		tabs.insert(1,["talk_in","DIRECTIONS"])
		var compass_left := _touch_camera_box().position.x-COMPASS_WIDTH-COMPASS_GAP
		tab_width = minf(tab_width,(compass_left-left)/tabs.size()-THUMB_GAP)
	for tab in tabs:
		var box := Rect2(left,TOP_ROW_Y,tab_width,TOP_ROW_HEIGHT)
		_control(tab[0],box,tab[1])
		if tab[0] == "radio" and drawn.get("guide_radio",false): _guide_corners(box)
		left+=tab_width+THUMB_GAP
	var right := dim.x-HUD_MARGIN
	var bottom := dim.y-HUD_MARGIN
	if not str(drawn.get("readable_fire_plate","")).is_empty():
		var read := Rect2(right-THUMB_WIDTH*2-THUMB_GAP,bottom-164-THUMB_GAP-96,THUMB_WIDTH,96)
		_control("read_fire_plate",read,"")
		var plate := Rect2(read.position+Vector2(13,15),Vector2(read.size.x-26,36))
		draw_rect(plate,Color("#254e40"))
		draw_rect(plate.grow(-1),CREAM,false,1.2)
		fitted(plate,drawn.readable_fire_plate,scaled,23,WHITE)
		fitted(Rect2(read.position+Vector2(3,54),Vector2(read.size.x-6,28)),"CHECK PLAT",scaled,16,CREAM)
	_control("pause",Rect2(right-TOP_ROW_HEIGHT,TOP_ROW_Y,TOP_ROW_HEIGHT,TOP_ROW_HEIGHT),"")
	if drawn.get("in_cab",true):
		# The wheel is one piece of hardware with independent left/right touch zones.
		var left_rim := Rect2(HUD_MARGIN,bottom-178,THUMB_WIDTH+THUMB_GAP/2,178)
		var right_rim := Rect2(left_rim.end.x,left_rim.position.y,left_rim.size.x,left_rim.size.y)
		CabControls.wheel(self,left_rim.merge(right_rim),desk.is_down("steer_l"),desk.is_down("steer_r"))
		hit("steer_l",left_rim)
		hit("steer_r",right_rim)
		var pedal_x := right-THUMB_WIDTH
		var brake_x := pedal_x-THUMB_GAP-THUMB_WIDTH
		var stopped: bool = drawn.get("truck_stopped",true)
		var reversing: bool = desk.is_down("reverse")
		var reverse_label: bool = reversing or (stopped and not desk.brake_held())
		_control("gas",Rect2(pedal_x,bottom-164,THUMB_WIDTH,164),"GAS")
		_control("brake",Rect2(brake_x,bottom-130,THUMB_WIDTH,130),"REVERSE" if reverse_label else "BRAKE")
		_control("horn",Rect2(HUD_MARGIN,bottom-178-THUMB_GAP-94,102,94),"HORN")
		if drawn.get("aux_lamps",false):
			_control("spot",Rect2(HUD_MARGIN+102+THUMB_GAP,bottom-178-THUMB_GAP-94,132,94),"SPOT ON" if drawn.get("spot_on",false) else "SPOT OFF")
		if stopped:
			_control("interact",Rect2(pedal_x,bottom-164-THUMB_GAP-96,THUMB_WIDTH,96),"LET OUT" if drawn.get("passenger_drop",false) else "EXIT CAB")
	else:
		stick_center = Vector2(HUD_MARGIN+STICK_RADIUS,bottom-STICK_RADIUS)
		draw_circle(stick_center,STICK_RADIUS,RUBBER)
		draw_arc(stick_center,STICK_RADIUS-1,0,TAU,48,Color("#a29b85"),2,true)
		draw_arc(stick_center,STICK_RADIUS-13,0,TAU,48,Color(0.75,0.71,0.59,0.24),1.3,true)
		if drawn.get("tower_height",-1.0) >= 0.0 or drawn.get("roof_ladder",false):
			fitted(Rect2(stick_center-Vector2(52,86),Vector2(104,28)),"CLIMB",scaled,18,CREAM)
			fitted(Rect2(stick_center+Vector2(-52,57),Vector2(104,28)),"DESCEND",scaled,16,CREAM)
		var thumb: Vector2 = stick_center + desk.stick*(STICK_RADIUS-33)
		draw_circle(thumb,31,Color("#706b59"),true,-1,true)
		draw_arc(thumb,29,PI,TAU,24,CREAM,1.7,true)
		for i in [-1,0,1]:
			rule(thumb.x-11,thumb.y+i*5,22,Color("#47453a"),1.6)
		hit("stick",Rect2(stick_center-Vector2.ONE*STICK_RADIUS,2*Vector2.ONE*STICK_RADIUS).grow(8))
		var use_label := "WIPE" if drawn.get("can_wipe",false) else ("INSPECT" if drawn.get("can_inspect_sighting",false) else "USE")
		match drawn.get("rig_action",""):
			"restow": use_label = "STOW CABLE"
			"unhook": use_label = "UNHOOK"
		if not str(drawn.get("visit_action","")).is_empty():
			use_label = drawn.visit_action
		var roof_labels := {"roof_ladder":"CLIMB","roof_top":"STEP UP","roof_down":"LADDER","roof_off":"STEP OFF","roof_shackle":"PIN SLING","roof_boom":"LEVERS"}
		use_label = roof_labels.get(drawn.get("roof_action",""),use_label)
		if drawn.has("boom_instruction") or drawn.has("drum_instruction"): use_label = "LET GO"
		var tower_action := str(drawn.get("tower_action",""))
		if TOWER_LABELS.has(tower_action):
			use_label = TOWER_LABELS[tower_action]
		if not str(drawn.get("tou_button","")).is_empty():
			use_label = drawn.tou_button
		if drawn.get("tower_height",-1.0) < 0.0 or not tower_action.is_empty():
			_control("interact",Rect2(right-144,bottom-112,144,112),"ENTER CAB" if drawn.get("can_enter_cab",false) else use_label)
		if drawn.get("work_available",false):
			_control("work",Rect2(right-144,bottom-112-THUMB_GAP-106,144,106),"WINCH")

func stick_input(point: Vector2) -> Vector2:
	return ((point-stick_center)/(STICK_RADIUS*0.85)).limit_length()

func _control(id: String, r: Rect2, caption: String) -> void:
	var pressed: bool = desk.is_down(id) or (id == "brake" and desk.is_down("reverse"))
	CabControls.paint(self,id,r,caption,pressed)
	hit(id,r)

func _guide_corners(box: Rect2) -> void:
	for x: float in [-1.,1.]:
		for y: float in [-1.,1.]:
			var corner := box.get_center()+box.size*.5*Vector2(x,y)
			var points := PackedVector2Array([corner-Vector2(x*10,0),corner,corner-Vector2(0,y*10)])
			draw_polyline(points,INK,5.)
			draw_polyline(points,CREAM,3.)

func arrow(center: Vector2,scale_px: float,colour: Color,right: bool) -> void:
	var side := 1 if right else -1
	var points := PackedVector2Array([center+Vector2(-.4*side,-.78)*scale_px, center+Vector2(.38*side,0)*scale_px, center+Vector2(-.4*side,.78)*scale_px])
	draw_polyline(points,colour,maxf(2.5,scale_px*.24),true)

func _milk_load_dial(load_shift: Vector2) -> void:
	var face := Rect2(dim.x-110,TOP_ROW_Y+(TOP_ROW_HEIGHT if desk.is_touch_mode() else 39)+8,88,94)
	hud_panels.append(face)
	switch_face(face,Color("#3d4844"))
	draw_rect(face.grow(-4),Color("#dfd8b9"))
	var pivot := face.get_center()+Vector2(0,4)
	draw_arc(pivot,23,0,TAU,40,INK,1.5,true)
	draw_arc(pivot,17,0,TAU,40,Color("#c09360"),1.,true)
	draw_line(pivot-Vector2(29,0),pivot+Vector2(29,0),LINES,1)
	draw_line(pivot-Vector2(0,25),pivot+Vector2(0,25),LINES,1)
	var weight := pivot+Vector2(load_shift.x,-load_shift.y).limit_length(1.35)*17.0
	draw_circle(weight,4.8,Color("#77382e"),true,-1,true)
	fitted(Rect2(face.position+Vector2(4,4),Vector2(80,20)),"TANK LOAD",scaled,14,DARK)
	var cue := "EASE OFF" if load_shift.length()>.87 else "FRONT  ↑"
	fitted(Rect2(face.position+Vector2(4,73),Vector2(80,16)),cue,MONO,12,OXBLOOD if load_shift.length()>.87 else DARK)

func _tension_dial() -> void:
	var value := clampf(float(drawn.get("tension",0.0)),0,1)
	var slipping := bool(drawn.get("drum_slipped",false))
	var face := Rect2(dim.x*.5 - 65,dim.y-116,130,75)
	hud_panels.append(face)
	var pivot := Vector2(face.get_center().x,face.position.y+51)
	draw_rect(face, Color("#222c2b"))
	draw_rect(face.grow(-3),Color("#c3c1a7"))
	var start := PI*1.10
	var stop := PI*1.90
	draw_arc(pivot,36,start,stop,32,DARK,1.5,true)
	draw_arc(pivot,36,lerpf(start,stop,.82),stop,10,Color("#893633"),4,true)
	for tick in 11:
		var mark := Vector2.from_angle(lerpf(start,stop,tick*.1))
		draw_line(pivot+mark*(31 if tick%5==0 else 33),pivot+mark*40,DARK,1.5,true)
	var needle := Vector2.from_angle(lerpf(start,stop,value))
	draw_line(pivot-needle*4,pivot+needle*34,Color("#893633"),2.5,true)
	draw_circle(pivot,3.6,DARK)
	var caption := "LINE LOAD"
	if slipping:
		caption = "DRUM SLIP"
	elif value>=.82:
		caption = "EASE OFF"
	var shade := Color("#813730") if slipping or value>=.82 else DARK
	fitted(Rect2(face.position+Vector2(6,53),Vector2(118,20)),caption,scaled,13,shade)
	if value>=.82 or slipping:
		var pulse := 0.52 + 0.45*cos(Time.get_ticks_msec()*0.013)
		draw_circle(face.position+Vector2(13,13),3.5,Color("#b93736").lerp(Color("#f5945f"),pulse))
