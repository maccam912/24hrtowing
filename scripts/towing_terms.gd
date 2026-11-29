extends RefCounted
## Player-visible names. Keep entries alphabetical for the operator's glovebox glossary.
## Aliases are lowercase words separated by spaces. A short name must make sense
## outside its original sentence (for example, "ground block", never just "block").
const ENTRIES := {
	"anchor": {
		"title": "Anchor", "aliases": ["anchor", "anchors", "anchor point", "anchor points"],
		"description": "A place strong enough to hold a pull. At the field gate, wrap the wide strap around one of the thick trees by the opening. It holds the pulley while the cable moves.",
	},
	"apron": {
		"title": "Apron", "aliases": ["apron", "forecourt"],
		"description": "The open, level pavement in front of a building. Pull onto it to unload or let a passenger out clear of the road.",
	},
	"auxiliary_tank": {
		"title": "Auxiliary diesel tank", "aliases": ["auxiliary diesel tank", "auxiliary diesel", "auxiliary tank", "reserve tank", "diesel reserve", "transfer pump"],
		"description": "The spare fuel tank is the green box marked AUX DIESEL behind the cab on the passenger side. Fill it at a pump. When stopped, use its switch to move fuel into the main tank.",
	},
	"auxiliary_winch": {
		"title": "Auxiliary winch", "aliases": ["auxiliary winch", "second winch", "auxiliary drum", "second drum", "check drum"],
		"description": "A second powered spool of cable, with red ends, on the back of the truck. It lets you pull or hold one end of a load while the main cable works the other.",
	},
	"axle": {
		"title": "Axle", "aliases": ["axle", "axles"],
		"description": "An axle supports a pair of wheels across from each other under the vehicle. Lifting an axle raises both tires at that end. The trailing axle is the pair left behind the lift.",
	},
	"bed_runners": {
		"title": "Bed runners", "aliases": ["bed runners", "the runners"],
		"description": "The two ridged steel strips that run the length of the flatbed. The car’s tires follow them up the tilted bed as the cable pulls.",
	},
	"boom": {
		"title": "Boom", "aliases": ["boom"],
		"description": "The long lifting arm behind the cab. Its tip reaches out over a car. Work the levers at the truck’s side to lift the car, swing it clear and lower it.",
	},
	"brake_caliper": {
		"title": "Brake caliper and rotor", "aliases": ["brake caliper and rotor", "brake caliper", "caliper", "rotor"],
		"description": "Look behind the wheel. The rotor is the metal disc that turns with it. The caliper is the clamp on the disc. If the clamp sticks, the tire drags a stripe in the snow.",
	},
	"carbon": {
		"title": "Carbon copy", "aliases": ["carbon copy", "carbon", "carbons"],
		"description": "The duplicate sheet beneath a paper form. Writing on the top sheet marks the one below, so the yard and the deputy can each keep a signed record.",
	},
	"casualty": {
		"title": "Casualty vehicle", "aliases": ["casualty vehicle", "casualty"],
		"description": "Tow operators call the vehicle that needs help the casualty. When you judge cable reach or leave room to lift, measure from your truck to that car.",
	},
	"check_line": {
		"title": "Check line", "aliases": ["check line", "check hook", "second line", "second hook"],
		"description": "The second cable and hook from the truck’s rear panel. On an overturned car, fasten it opposite the first hook. On a folded trailer, fasten it by the rear wheels to help pull them back in line.",
	},
	"checked_tape": {
		"title": "Checked tape", "aliases": ["checked tape", "checked and taped", "checked hazard", "checked strip", "mirror tape", "taped car", "taped sedan"],
		"description": "The yellow strip tied to a car’s side mirror means someone already checked the vehicle. Walk up to the strip to read who checked it, where and when.",
	},
	"creep": {
		"title": "Creep gear", "aliases": ["creep gear", "creep"],
		"description": "The winch’s slow setting, marked CREEP at the side panel. Select it there to draw the car off the ice a little at a time.",
	},
	"cribbing": {
		"title": "Cribbing", "aliases": ["cribbing", "crib pack", "crib packs", "crib", "hardwood packs"],
		"description": "Stacks of short hardwood blocks from the truck’s side rack. Set one stack under each hanging tire. The blocks make small ramps the tires can roll down during the pull.",
	},
	"custody_card": {
		"title": "Custody card", "aliases": ["custody card", "transfer order", "hold order", "evidence hold", "sheriff hold", "hold bay", "evidence bay", "countersign"],
		"description": "The paper record of who has a vehicle under sheriff’s hold. Sign at pickup and lock the bay after unloading. To countersign a release, add your signature beside the person taking the vehicle.",
	},
	"double_line": {
		"title": "Double line", "aliases": ["double line", "double lined"],
		"description": "One cable makes a round trip from the truck, around a pulley on the load and back to the truck. Two lengths of cable share the pull so the winch can move a heavier vehicle.",
	},
	"driveline": {
		"title": "Driveline", "aliases": ["driveline"],
		"description": "The shafts and gears under a truck that carry power from the engine to its wheels. A truck with a broken driveline can have a running engine and still need a tow.",
	},
	"fax": {
		"title": "Fax", "aliases": ["fax", "faxes"],
		"description": "The machine at the yard office sends and receives copies of paper over a phone line. Bring finished tow slips there and choose Fax to file them for payment.",
	},
	"field_glasses": {
		"title": "Field glasses", "aliases": ["field glasses"],
		"description": "A pair of binoculars. Raise the two eyepieces to look closely at something across a field, then lower them to see the whole view again.",
	},
	"fire_plate": {
		"title": "Fire number", "aliases": ["fire number", "fire numbers", "fire plate", "fire plates"],
		"description": "A rural address on a small roadside sign. Look for a letter followed by digits near a driveway. Match it to the number dispatch gave you to find the right place.",
	},
	"flowage": {
		"title": "Flowage", "aliases": ["flowage"],
		"description": "The lake formed where a dam holds back the river. In winter it looks like a broad white sheet. The landing is the ramp on the bank leading down to the water.",
	},
	"ground_block": {
		"title": "Ground block", "aliases": ["ground block", "ground blocks"],
		"description": "A red pulley held low by two stakes and a gold ring across the car from your truck. Take the hook at the truck’s side panel. Its cable bends around the wheel to pull from the far side.",
	},
	"high_centered": {
		"title": "High-centered", "aliases": ["high centered", "high centering", "high centred"],
		"description": "The car’s belly is resting on a ridge, leaving tires hanging in the air. Look under the doors to see which wheels need support or which end you can pull back down.",
	},
	"hoist": {
		"title": "Hoist", "aliases": ["hoist", "hoisting"],
		"description": "To hoist is to lift straight up. At the truck’s side panel, move the lifting lever up and watch for daylight between the tires and the surface below.",
	},
	"impound": {
		"title": "Impound register", "aliases": ["impound", "impounds", "impound register"],
		"description": "An impound is a vehicle kept in the storage yard. The green book by the front row lists the vehicles and their stalls. Each windshield tag identifies the car in that spot.",
	},
	"jackknife": {
		"title": "Jackknife", "aliases": ["jackknife", "jackknifed", "jackknifes"],
		"description": "The cab and trailer have folded toward each other at the hitch, leaving the truck bent like a pocketknife. One cable pulls the cab while the other brings the trailer back in line.",
	},
	"line_tension": {
		"title": "Line tension", "aliases": ["line tension", "tension", "line load", "drum slip", "take slack", "take the slack", "slack line", "line slack"],
		"description": "Slack is the loose curve in a cable. Reel it in until the cable straightens and starts pulling. Watch the LINE LOAD needle. Release the winch if it climbs into the red.",
	},
	"loaded_miles": {
		"title": "Loaded miles", "aliases": ["loaded miles", "loaded mi", "loaded mile"],
		"description": "The distance you drive with a vehicle on the truck or lift. The pickup and drop mileage on the tow slip tell the county how many miles to pay for.",
	},
	"loading_skates": {
		"title": "Loading skates", "aliases": ["loading skate", "loading skates", "skates"],
		"description": "Short, flat pads with curled-up ends. Fit them under the pair of tires with a stuck wheel so that end slides up the flatbed as the winch pulls.",
	},
	"look_see": {
		"title": "Look-see", "aliases": ["look see", "welfare check"],
		"description": "A call to go see how someone or something is doing. Read the location on the slip, get out to check the scene, then tell dispatch what you found.",
	},
	"odometer": {
		"title": "Odometer", "aliases": ["odometer", "odo"],
		"description": "The row of numbers on the dashboard that counts miles as you drive. The pickup and drop-off readings are recorded on your tow slip. ODO is short for odometer.",
	},
	"pay_out": {
		"title": "Pay out", "aliases": ["pay out", "payout", "pay the car down"],
		"description": "Let cable unwind from its spool under control. Watch the line grow longer as you lower a load or let a car roll down the tilted bed.",
	},
	"pillar_spot": {
		"title": "Pillar spot", "aliases": ["pillar spot", "pillar lamp", "driving bar"],
		"description": "The driving bar is a row of lights facing ahead. The spot is a single lamp by the windshield post. Switch it on and look toward the shoulder to light up a roadside sign.",
	},
	"plat": {
		"title": "Plat book", "aliases": ["plat", "plat book"],
		"description": "The book of county maps in the cab. Its pages show roads, landmarks and property lines. Open it to find a turn or mark a place with the pencil.",
	},
	"pto": {
		"title": "Power take-off (PTO)", "aliases": ["power take off", "pto"],
		"description": "The connection that sends power from the truck’s engine to its towing equipment. PTO is printed beside the levers on the truck’s side. Work the equipment from that panel.",
	},
	"ratchet_straps": {
		"title": "Ratchet straps", "aliases": ["ratchet straps", "wheel straps", "ratchet"],
		"description": "The orange bands that fit over the tires on the flatbed. Each has a metal buckle with a handle that tightens the band one click at a time. Secure both wheels on each side before driving.",
	},
	"reeve": {
		"title": "Reeve", "aliases": ["reeve", "reeved", "reeving"],
		"description": "To reeve a cable is to thread it around the wheel inside a pulley. If the cable is already reeved, it follows that bend and you can carry its free hook to the car.",
	},
	"rigging": {
		"title": "Rigging", "aliases": ["rigging"],
		"description": "The cables, hooks and straps you set between the truck and the vehicle. Set them for the pull, then put the loose gear back on the truck before moving it.",
	},
	"road_crown": {
		"title": "Road crown", "aliases": ["road crown", "the crown"],
		"description": "The higher middle of the road. A plowed road slopes down toward its edges. Bringing a vehicle back onto the crown puts its tires on the firm driving surface.",
	},
	"road_flare": {
		"title": "Road flare", "aliases": ["road flare", "flare", "flares"],
		"description": "A short red stick that burns with a bright orange light. Walk to the spot named in the job instructions and set it on the ground to mark the work area.",
	},
	"rocker_panel": {
		"title": "Rocker panel", "aliases": ["rocker panel", "under the sill"],
		"description": "The long strip of bodywork just below the doors, also called the sill. Look underneath from the side to see where the car rests and which wheels hang free.",
	},
	"rollback": {
		"title": "Rollback", "aliases": ["rollback", "carrier bed", "flatbed carrier", "car carrier", "flatbed"],
		"description": "A tow truck with a long, flat bed. The bed slides back and tilts into a ramp. Pull the car up with the cable, strap its wheels and bring the bed back level to drive.",
	},
	"rotation": {
		"title": "Rotation call", "aliases": ["rotation call", "rotation", "rotation tow"],
		"description": "An everyday county job offered when your turn comes up. Open the cab radio to read the location and the work requested, then choose whether to take the call.",
	},
	"scanner_crystals": {
		"title": "Scanner crystals", "aliases": ["scanner crystals", "fit crystals", "county scanner"],
		"description": "Small plug-in parts for the cab’s radio receiver. Each tunes it to another frequency. Fit them at the shop, then use the scanner to hear the sheriff or highway garage.",
	},
	"section_corner": {
		"title": "Section corner", "aliases": ["section corner", "section corners", "brass cap", "survey cap", "section lines"],
		"description": "A corner of a surveyed square of land. On the county map, look where the grid lines meet. On the ground, a round brass survey marker can mark that same point.",
	},
	"shackle": {
		"title": "Shackle", "aliases": ["shackle", "shackles", "shackled"],
		"description": "A U-shaped metal link closed by a pin. The pin joins the pulley or strap to a metal loop on the car. Carry the gear to the loop and use it there to fasten the two together.",
	},
	"slew": {
		"title": "Slew", "aliases": ["slew", "slew out", "slewing"],
		"description": "Swing the lifting arm sideways. Once the tires are high enough to clear the edge, move the lever in the direction shown to carry the hanging car over its landing spot.",
	},
	"sling": {
		"title": "Sling", "aliases": ["sling", "slings", "axle sling", "wheel bridle", "wheel bridles", "bridle", "bridles"],
		"description": "A heavy strap that cradles part of the vehicle. Look for a loop beside the car or straps running to its wheels. Pin their ends to the lifting gear so it takes the car’s weight.",
	},
	"snatch_block": {
		"title": "Snatch block", "aliases": ["snatch block", "snatch blocks"],
		"description": "A pulley with a wheel between two red plates. Fasten its bottom loop to the car. The cable doubles back around the wheel so two lengths share the pull. On a tree strap, it turns the cable around a corner.",
	},
	"spreader": {
		"title": "Spreader frame", "aliases": ["spreader frame", "swing the spreader", "to the spreader", "unused spreader", "spreader overhead", "spreader is waiting", "lifting spreader"],
		"description": "The yellow H-shaped lifting frame hanging above the car. Pin the straps from the wheels to its sides. The frame keeps them spaced apart as the arm lifts all four wheels.",
	},
	"stabilizers": {
		"title": "Stabilizers", "aliases": ["stabilizers", "stabilizer", "outriggers"],
		"description": "The legs with wide, flat feet that extend from both sides of the truck. Lower them at the controls to brace the truck before swinging a car overhead.",
	},
	"survey_rod": {
		"title": "Survey rod case", "aliases": ["survey rod case", "survey rod", "rod case"],
		"description": "A survey rod is a marked measuring pole. Its case is a long green box with metal edges, latches and a handle. Walk up to the case to examine it.",
	},
	"tire_chains": {
		"title": "Tire chains", "aliases": ["tire chains", "tyre chains"],
		"description": "A web of metal links that wraps over the tire tread. The links bite into packed snow, giving the truck more grip when it starts, turns and stops.",
	},
	"tow_ban": {
		"title": "Tow ban", "aliases": ["tow ban"],
		"description": "A county order limiting which vehicles can be moved. The written order is in the office fax tray. Dispatch tells you which calls are authorized.",
	},
	"tow_eye": {
		"title": "Tow eye", "aliases": ["tow eye", "tow eyes", "recovery eye", "rear eye", "front eye", "bumper eye"],
		"description": "A metal loop low on a bumper. On a regular car, hook the end facing your truck. Use the rear loop on the plow or the front loop below the tanker or semi’s grille.",
	},
	"tow_slip": {
		"title": "Tow slip", "aliases": ["tow slip", "tow slips", "current slip", "finished slips", "fax slip", "fax slips"],
		"description": "The numbered paper form for one job. It lists the vehicle, where to find it and what the county owes. Open SLIP to read it and file the finished form at the office fax.",
	},
	"tractor_trailer": {
		"title": "Tractor-trailer", "aliases": ["tractor trailer", "semi", "semitrailer", "semi trailer"],
		"description": "The tractor is the powered front part with the driver’s cab. It pulls the long box behind it, the trailer. They turn at the hitch just behind the cab.",
	},
	"trailer_tandem": {
		"title": "Trailer tandem", "aliases": ["trailer tandem", "tandem wheels", "tandem"],
		"description": "The two axles set close together near the back of the trailer. Look for two rows of wheels. Fasten the second cable to the trailer frame just ahead of them to pull the trailer straight.",
	},
	"tree_strap": {
		"title": "Tree strap", "aliases": ["tree strap", "webbing"],
		"description": "A wide tan band that wraps around a tree by the gate. It holds the pulley at the trunk. Carry the free hook through the opening to the car so the cable clears the fence.",
	},
	"turnout": {
		"title": "Turnout", "aliases": ["turnout"],
		"description": "A space where the shoulder widens so a vehicle can pull off the road. Look along the side dispatch named for a break in the tree line or a patch of open ground.",
	},
	"vin": {
		"title": "VIN", "aliases": ["vin", "vehicle identification"],
		"description": "The vehicle identification number is a string of letters and digits unique to the car. Look under VEHICLE IDENTIFICATION on the tow slip to match the number with the car’s paperwork.",
	},
	"wheel_chocks": {
		"title": "Wheel chocks", "aliases": ["wheel chocks", "wheel chock", "chocks", "chock", "chocked"],
		"description": "Small brown wedges that sit against the tow truck’s rear tires to keep it still. The side controls set them when you take the cable or lower a flatbed for loading.",
	},
	"wheel_dollies": {
		"title": "Wheel dollies", "aliases": ["wheel dollies", "dollies", "dolly", "go jacks", "go jack"],
		"description": "Low carts with little wheels, also called Go-Jacks. Fit them under the two tires that will trail behind the lift. The carts roll along while the car’s own tires stay off the road.",
	},
	"wheel_lift": {
		"title": "Wheel-lift", "aliases": ["wheel lift", "underlift"],
		"description": "The low metal crossbar and wheel cradles sticking out behind the tow truck. Pull one pair of tires up to it, then use the side panel to raise and strap that end for towing.",
	},
	"winch": {
		"title": "Winch and drum", "aliases": ["winch and drum", "winch", "winches", "drum", "drums", "main line", "main hook", "main drum", "rear drum", "stock drum"],
		"description": "The winch is the powered reel on the tow truck. Its drum is the round spool wrapped in cable. Take the hook from the side panel, fasten it to the car, then reel the cable back in to pull.",
	},
	"windrow": {
		"title": "Windrow", "aliases": ["windrow", "windrows", "berm"],
		"description": "A long ridge of snow left by the plow, often across a driveway or along the road edge. Look for a raised bank with the stuck vehicle resting against or across it.",
	},
	"wrecker": {
		"title": "Wrecker", "aliases": ["wrecker"],
		"description": "Your tow truck with the lifting arm and cable on the back. Walk to the yellow WINCH panel above the left rear wheels to take the cable and work the towing gear.",
	},
}

static var _alias_ids: Dictionary = {}
static var _pattern: RegEx

static func matching_ids(source: String) -> Array[String]:
	var matches: Array[String] = []
	if source.is_empty():
		return matches
	if not _pattern:
		var names: Array[String] = []
		for id: String in ENTRIES:
			for alias: String in ENTRIES[id].aliases:
				_alias_ids[alias] = id
				names.append(alias)
		# Prefer "auxiliary winch" and "check drum" to the generic equipment.
		names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
		_pattern = RegEx.create_from_string("\\b(?:%s)\\b" % "|".join(names))
	var words := source.to_lower().replace("-", " ").replace("‑", " ").replace("–", " ")
	for hit: RegExMatch in _pattern.search_all(words):
		var id: String = _alias_ids[hit.get_string()]
		if not id in matches:
			matches.append(id)
	return matches
