extends RefCounted

const Terms := preload("res://scripts/towing_terms.gd")
const PER_LEAF := 8
const PLATE := Color("#9c5741")
const METAL := Color("#69706a")

static func leaf_count() -> int:
	return ceili(float(Terms.ENTRIES.size()) / PER_LEAF)

static func paint(c) -> void:
	var touch: bool = c.desk.is_touch_mode()
	var w := minf(846,c.dim.x-40)
	var p := Rect2((c.dim.x-w)*0.5,(c.dim.y-554)*0.5,w,554)
	c.draw_rect(Rect2(Vector2.ZERO,c.dim),Color(0.035,0.05,0.06,0.70))
	c.switch_face(p.grow(6),Color("#53483a"))
	c.sheet(p,c.PAPER)
	c.draw_line(p.position+Vector2(18,0),Vector2(p.position.x+18,p.end.y),Color("#b99283"),1.3)
	var x := p.position.x+35
	var y := p.position.y+28
	var width := w-64
	c.text(Vector2(x,y),"BRANDT TOWING & RECOVERY    /    OPERATOR GUIDE",c.MONO,13,c.BLUE)
	var id: String = c.desk.glossary_term
	var title := "Glossary" if id.is_empty() else str(Terms.ENTRIES[id].title)
	if c.desk.glossary_ranges:
		title = "Glossary A–Z"
	c.fitted(Rect2(x,y+4,width,56),title,c.scaled,40,c.INK,HORIZONTAL_ALIGNMENT_LEFT)
	c.rule(x,y+65,width,c.OXBLOOD,2)
	c.rule(x,y+69,width,c.OXBLOOD)
	var body := Rect2(x,y+81,width,334)
	var footer := Rect2(x,p.end.y-98,width,80 if touch else 54)
	if c.desk.glossary_ranges:
		_ranges(c,body)
		c.button("glossary_index",Rect2(footer.position,Vector2(174,footer.size.y)),"Back to terms")
	elif id.is_empty():
		_index(c,body,footer)
	else:
		_entry(c,body,footer,id)
	c.button("close",Rect2(footer.end.x-170,footer.position.y,170,footer.size.y),"Close glossary",true)

static func _index_rect(body: Rect2, i: int) -> Rect2:
	var column_width := (body.size.x-16)*0.5
	var h := (body.size.y-12)*0.25
	var column := floori(float(i)/4.0)
	return Rect2(body.position+Vector2(column*(column_width+16),(i%4)*(h+4)),Vector2(column_width,h))

static func _index(c, body: Rect2, footer: Rect2) -> void:
	var ids := Terms.ENTRIES.keys()
	var page: int = c.desk.glossary_leaf
	for i in mini(PER_LEAF,ids.size()-page*PER_LEAF):
		var id: String = ids[page*PER_LEAF+i]
		var action := "term:"+id
		var r := _index_rect(body,i)
		var active: bool = c.hover == action or c.desk.is_down(action)
		if active:
			c.draw_rect(r,Color("#d7cfb1"))
		c.rule(r.position.x,r.end.y-1,r.size.x,c.LINES)
		c.fitted(r.grow_individual(-8,0,-25,0),Terms.ENTRIES[id].title,c.subtle,25,c.INK,HORIZONTAL_ALIGNMENT_LEFT)
		c.arrow(Vector2(r.end.x-12,r.get_center().y),7,c.BLUE,true)
		c.hit(action,r)
	var h_footer := footer.size.y
	var left := footer.position
	if page > 0:
		c.button("glossary_prev",Rect2(left,Vector2(116,h_footer)),"Previous")
	if page < leaf_count()-1:
		c.button("glossary_next",Rect2(left+Vector2(126,0),Vector2(116,h_footer)),"Next")
	c.fitted(Rect2(body.end.x-160,body.position.y-72,160,44),"%d / %d" % [page+1,leaf_count()],c.MONO,15,c.BLUE,HORIZONTAL_ALIGNMENT_RIGHT)
	c.button("glossary_ranges",Rect2(left+Vector2(254,0),Vector2(162,h_footer)),"A–Z index")

static func _ranges(c, body: Rect2) -> void:
	var ids := Terms.ENTRIES.keys()
	var leaves := leaf_count()
	var groups := mini(PER_LEAF,leaves)
	for i in groups:
		var start := floori(float(i*leaves)/groups)
		var end := floori(float((i+1)*leaves)/groups)*PER_LEAF
		var first: String = Terms.ENTRIES[ids[start*PER_LEAF]].title
		var last: String = Terms.ENTRIES[ids[mini(end,ids.size())-1]].title
		var letters := first.left(1) if first.left(1)==last.left(1) else first.left(1)+"–"+last.left(1)
		var action := "glossary_jump:%d" % start
		var r := _index_rect(body,i)
		if c.hover == action or c.desk.is_down(action):
			c.draw_rect(r,Color("#d7cfb1"))
		c.rule(r.position.x,r.end.y-1,r.size.x,c.LINES)
		c.text(r.position+Vector2(8,29),letters,c.scaled,25,c.INK)
		c.fitted(Rect2(r.position+Vector2(8,35),Vector2(r.size.x-32,35)),first+"  –  "+last,c.subtle,17,c.BLUE,HORIZONTAL_ALIGNMENT_LEFT)
		c.arrow(Vector2(r.end.x-12,r.get_center().y),7,c.BLUE,true)
		c.hit(action,r)

static func _entry(c, body: Rect2, footer: Rect2, id: String) -> void:
	var description: String = Terms.ENTRIES[id].description
	var illustrated := id in ["ground_block","snatch_block","tire_chains","tow_eye","wheel_lift","winch","auxiliary_winch"]
	var text_width := body.size.x*0.62 if illustrated else minf(body.size.x,680)
	var px := 26
	while px > 18 and c.print_face.get_multiline_string_size(description,HORIZONTAL_ALIGNMENT_LEFT,text_width,px).y > body.size.y-28:
		px -= 1
	c.multiline(body.position+Vector2(0,14+c.print_face.get_ascent(px)),description,c.print_face,px,c.INK,text_width)
	if illustrated:
		var sketch := Rect2(body.position+Vector2(text_width+18,8),Vector2(body.size.x-text_width-18,body.size.y-38))
		if id in ["ground_block","snatch_block"]:
			_block_sketch(c,sketch,id=="ground_block")
		elif id in ["tow_eye","wheel_lift"]:
			var scale_factor := minf(sketch.size.x/220.0,1.22)
			c.draw_set_transform(sketch.get_center()*c.unit,0,Vector2.ONE*c.unit*scale_factor)
			if id == "tow_eye":
				_bumper_sketch(c)
			else:
				_wheel_lift_sketch(c)
			c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*c.unit)
		else:
			# Use the same ink drawings the operator sees in the parts catalog.
			c.draw_set_transform(sketch.get_center()*c.unit,0,Vector2.ONE*c.unit*2.7)
			if id == "tire_chains":
				c.docs._chain_illustration(c,Rect2())
			else:
				c.docs._drum_illustration(c,Rect2())
			c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*c.unit)
	c.button("glossary_index",Rect2(footer.position,Vector2(174,footer.size.y)),"All terms")

# Looking squarely at the front bumper, with the eye enlarged for identification.
static func _bumper_sketch(c) -> void:
	var hood := PackedVector2Array([Vector2(-90,-30),Vector2(-80,-51),Vector2(-51,-60),
		Vector2(51,-60),Vector2(80,-51),Vector2(90,-30)])
	c.draw_polyline(hood,c.INK,2.4,true)
	c.draw_rect(Rect2(-89,-30,178,28),c.INK,false,2)
	for x in [-84,53]:
		c.draw_rect(Rect2(x,-26,31,12),c.BLUE,false,1.5)
	for y in [-24,-20,-16]:
		c.rule(-37,y,74,METAL,1)
	for x in [-78,57]:
		c.draw_rect(Rect2(x,4,21,23),METAL)
	c.draw_rect(Rect2(-92,-3,184,12),METAL)
	c.draw_rect(Rect2(-92,-3,184,12),c.INK,false,1.6)
	c.draw_rect(Rect2(-17,-10,34,11),c.PAPER)
	c.draw_rect(Rect2(-17,-10,34,11),c.INK,false,1.2)
	c.draw_arc(Vector2(0,10),10,0,PI,20,c.OXBLOOD,4,true)
	c.draw_line(Vector2(0,24),Vector2(-16,50),c.BLUE,1.5,true)
	c.fitted(Rect2(-96,50,160,27),"Bumper eye",c.FIELD,21,c.BLUE)

# Plan view from above the wrecker's rear, showing how the bars catch each tire.
static func _wheel_lift_sketch(c) -> void:
	c.fitted(Rect2(-100,-105,200,28),"Rear of wrecker",c.FIELD,19,c.BLUE)
	c.draw_rect(Rect2(-54,-69,108,17),METAL)
	c.draw_rect(Rect2(-54,-69,108,17),c.INK,false,2)
	c.draw_rect(Rect2(-6,-52,12,57),METAL)
	c.draw_rect(Rect2(-6,-52,12,57),c.INK,false,2)
	c.draw_rect(Rect2(-64,-4,128,11),METAL)
	c.draw_rect(Rect2(-64,-4,128,11),c.INK,false,2)
	for side in [-1,1]:
		var center_x: float = side*72
		c.draw_rect(Rect2(center_x-11,-24,22,50),c.INK)
		for y in range(-20,25,8):
			c.rule(center_x-8,y,16,METAL,1.2)
		var inner_x: float = center_x-side*17
		var outer_x: float = center_x+side*18
		c.draw_polyline(PackedVector2Array([Vector2(outer_x,-18),Vector2(inner_x,-18),
			Vector2(inner_x,20),Vector2(outer_x,20)]),c.OXBLOOD,4,true)
	c.draw_line(Vector2(86,23),Vector2(45,51),c.BLUE,1.5,true)
	c.fitted(Rect2(-58,51,164,27),"Wheel cradle",c.FIELD,21,c.BLUE)

# Side views of the two red pulley plates and the paired stakes used at a rollover.
static func _block_sketch(c, r: Rect2, anchored: bool) -> void:
	var mid := r.get_center()-Vector2(0,15)
	var radius := minf(40,r.size.x*0.15)
	var wheel := radius*.5 if anchored else radius
	if anchored:
		var ground_y := mid.y+radius*1.45
		c.rule(r.position.x+8,ground_y,r.size.x-16,c.LINES,2)
		for side: int in [-1,1]:
			var high := mid+Vector2(radius*1.4*side,radius*.36)
			var foot := Vector2(high.x+radius*.55*side,ground_y+radius*.24)
			c.draw_line(high,foot,Color("#78593f"),7,true)
			c.draw_line(high,mid+Vector2(0,wheel*.5),Color("#9a733a"),3,true)
		c.draw_arc(mid+Vector2(0,wheel*.5),wheel*1.14,0,TAU,32,Color("#c49146"),6,true)
		c.draw_line(mid+Vector2(-wheel*.5,-wheel*.66),r.position+Vector2(10,36),c.INK,3,true)
		c.draw_line(mid+Vector2(wheel*.5,-wheel*.66),Vector2(r.end.x-8,r.position.y+60),c.INK,3,true)
	else:
		var eye := mid+Vector2(0,radius*1.2)
		c.draw_arc(eye,radius*.42,0,TAU,36,c.INK,6,true)
		c.draw_line(mid-Vector2(radius*.89,0),mid+Vector2(-radius*.89,-radius*2.20),c.INK,3,true)
		c.draw_line(mid+Vector2(radius*.89,0),mid+Vector2(radius*.89,-radius*2.20),c.INK,3,true)
	# The offset between the side plates exposes the dark grooved wheel.
	var front := mid+Vector2(wheel*.18,1)
	c.draw_circle(mid-Vector2(wheel*.15,2),wheel,PLATE,true,-1,true)
	c.draw_circle(mid-Vector2(1,0),wheel*.93,METAL,true,-1,true)
	c.draw_arc(mid-Vector2(1,0),wheel*.86,0,TAU,42,c.INK,2,true)
	c.draw_circle(front,wheel*.89,PLATE,true,-1,true)
	c.draw_arc(front,wheel*.87,0,TAU,42,c.OXBLOOD,2,true)
	c.draw_circle(front,wheel*.23,c.INK,true,-1,true)
	c.draw_circle(front,wheel*.13,METAL,true,-1,true)
	var label := "Ground stakes" if anchored else "Attachment loop"
	c.fitted(Rect2(r.position.x,mid.y+radius*2.08,r.size.x,32),label,c.FIELD,22,c.BLUE)
	var tip := mid+Vector2(radius*1.78,radius*1.12) if anchored else mid+Vector2(0,radius*1.60)
	c.draw_line(tip,Vector2(mid.x-6,mid.y+radius*2.05),c.BLUE,1.5,true)
