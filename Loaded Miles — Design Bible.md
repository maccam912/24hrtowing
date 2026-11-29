# 24 HR Towing — Design Bible

Matthew Koski

## Pitch and pillars

**24 HR Towing** is a slow, lonely driving game about running the last tow truck in a rural Wisconsin county during a blizzard that never ends. A tow ban keeps everyone else off the roads, so you only go out when the sheriff's dispatcher calls you. Something else is moving cars in Tamarack County. Lights pace your wrecker across the fields, cars turn up where no truck could leave them, and the storm goes still when they come close. You can watch from the cab and keep working, or go see what they left.

- **The job is the game.** Driving, rigging and hauling are skills that feel better on the tenth run than the first. The jobs never run out and never depend on the story.
- **Realism is the baseline.** Tow bans, police tape, evidence holds, fire numbers and plat books work the way they do in rural Wisconsin. The strange stands out because everything around it is ordinary.
- **Obvious, never urgent.** Every strange thing is big enough to describe to a friend afterward, and none of them needs you. Nothing blocks the road you need, every event ends on its own, and you can always drive past.
- **The player decides when to investigate.** Turn toward the lights, walk out to the car in the field, or keep to your route. Arlene still has work for you.
- **Unsettling, not scary.** No jump scares, no chase, no threat. The dread is being watched by something patient, and a calm that arrives too suddenly.
- **Pressure, not punishment.** Cold and fuel push you along. There is no game over and no failed job.

It is not survival horror, not a story you have to finish, and not a rescue fantasy. Nobody is saved and nothing is fixed. Touchstones: Easy Delivery Co. (structure), Silent Hill 2 (look), the second season of *Fargo* (deadpan Upper Midwest procedure with something in the sky), *Close Encounters of the Third Kind* (lights over a rural road at night).

## Premise

You are Brandt Towing & Recovery of Esker, Wisconsin: one owner, one heavy wrecker, a fenced yard and a heated bay. Tamarack County is under a tow ban that never lifts, and you are the only operator the sheriff will send. The storm started recently enough that nobody talks about a time before it, and long enough ago that nobody can say exactly when. The lights came with it.

### Why the sheriff calls you

1. **The ban has an exception.** A tow ban suspends every tow unless emergency personnel request it, so owner and motor-club calls stop and police calls continue ([Outagamie County](https://news.yahoo.com/outagamie-county-suspends-towing-41-110330581.html)).
2. **Heavy work skips the rotation.** Sheriffs rotate ordinary tows through a list of approved companies, except for scenes that need heavy-duty equipment or expertise ([Sheboygan County ordinance](https://sheboygancounty.com/home/showpublisheddocument/6894/635895660988700000)). You own the only heavy wrecker for forty miles.
3. **Video-game stretch: everyone else quit.** The other outfits parked their trucks when the ban started. The light-duty shop in Tamarack shut after one of its drivers lost three hours on Kolpack Road and came to with his truck in a hayfield, facing the way he'd come. Deputies now call nearly anything a hazard so it can be moved: "Everything's a hazard if I say it is."
4. **Why the county keeps you running.** Arlene compares the number and location of calls when county equipment moves or parks. The sheriff keeps emergency tows moving under the ban, and the jobs gradually expose a pattern county workers can test together.

### The setting

Tamarack County is fictional, modeled on the country around Wausau: dairy farms on a one-mile road grid, ginseng gardens, tamarack swamp, and a river with a dam and flowage. Esker (population about 400) is home. The county seat, also called Tamarack, is the east end of the map. The case numbers put it in 1996: a county radio and a plat book, no phone in your pocket and no GPS.

It is always night and always snowing, but snow-glow keeps the world readable. The clock on the radio runs; there is no dawn and no shift structure. Time is measured in jobs.

### Real things the game is built on

| Real thing | How it works | In the game |
| --- | --- | --- |
| Tow ban | Ditch cars stay put until the ban lifts unless they're a hazard | The premise. Ditch cars pile up and become landmarks |
| Rotation list | Light tows rotate between companies; heavy goes to whoever has the gear | Why every call comes to you |
| Checked-vehicle tape | Tape on a mirror or antenna means checked, nobody inside ([Livingston County](https://whmi.com/news/article/35483)) | A taped car found somewhere else is how deputies know it was moved |
| Evidence hold | The tow yard keeps a vehicle secured until the investigating unit releases it ([Austin PD policy](https://www.AustinTexas.gov/sites/default/files/files/350%20Vehicle%20Towing%20and%20Impound.pdf)) | A locked bay and a signed record of who has the keys |
| Fire numbers | Rural addresses encode distance from a county origin ([Fond du Lac County](https://www.fdlco.wi.gov/departments/departments-f-m/land-information/rural-address-numbering-system)); in Dane County each number is 20 feet ([Dane County](https://department8-test.countyofdane.com/documents/pdf/Zoning-Forms/Rural-Address-Assignment-and-Supplies-Application.pdf)) | A navigation skill |
| Plat book | A printed county atlas of parcels and owner names | Your map. You pencil in whatever isn't printed |
| Survey grid | Six-mile townships, 36 one-mile sections, monumented corners | Tou's work. The rings it leaves in open fields sit on section corners |
| Loaded miles | Towing is billed per mile with a vehicle on the hook | The pay that keeps you on the road |
| Lights reported to police | Small-town officers have taken sighting reports for decades. Elmwood, in Pierce County, founded UFO Days in 1978 after a run of 1975–76 sightings, including a town police officer's ([MPR News](https://www.mprnews.org/story/2018/07/27/when-ufos-visited-western-wisconsin)) | Arlene logs every call as "lights, no action" |
| "Swamp gas" | In March 1966 Washtenaw County deputies in Michigan chased lights over a swamp, and the Air Force's consultant J. Allen Hynek suggested marsh gas ([Wikipedia](https://en.wikipedia.org/wiki/Michigan_%22swamp_gas%22_UFO_reports), [Bentley Historical Library](https://bentley.umich.edu/news-events/magazine/flying-saucers-and-swamp-gas)) | Kowalski's official explanation, on Swamp Road |
| Thundersnow | Lightning and thunder inside a heavy snowstorm, documented in Wisconsin by the weather service ([NWS Milwaukee/Sullivan](https://www.weather.gov/mkx/groundhogdaysnowfall)) | Cover for the green flashes, except these have no thunder |

## Core loop

Every job has the same shape: a call, a drive out, a recovery, a drive back, a slip. The loop pays you, wears you down a little and fills the yard. The story sits beside it and never blocks it.

Most of the time you just run the loop. Strange things happen around it, and the story moves only when you step off it to look.

1. **The call.** Arlene, the overnight dispatcher, radios a location: a road and fire number, a section corner, or "the Lindquist place." You answer on the radio. There is no job board and no waypoint.
2. **Plan.** Open the plat book on the passenger seat, find the parcel, count section lines, pick a route. If you're unsure, ask Arlene to talk you in. That's always free.
3. **Drive out, empty.** The wrecker is quick and loose with nothing on the hook, and the rear steps out on ice.
4. **The scene.** Leave the cab. Set flares, read the tape, talk to whoever is there, then rig it: anchor, winch line, snatch block, wheel-lift or dollies.
5. **Drive back.** After a ditch pull, the driver takes their car. Keep the slip on the clipboard and take the next call from the cab, or head back to the yard. With a car on the wheel-lift, braking takes longer and steering goes light. When someone needs a ride, you have company in the cab.
6. **The yard.** Deliver any car on the hook to storage or the hold bay. The slip prints the odometer reading. Fax the finished slips to the county together.
7. **Between calls.** Fuel, a word with Mai at Esker Fuel & Food, upgrades from the parts catalog, or a drive out to something you saw.

### Pressure

| Meter | Drains when | Restored by | When it runs out |
| --- | --- | --- | --- |
| Warmth | You're outside the cab, the heater is off, a window is cracked | Cab heater and heated buildings | Frost creeps in at the screen's edges and rigging slows. You climb back in the cab; nobody dies |
| Fuel | Driving, idling, running the PTO for the boom and winch | Buy diesel at the yard office or Esker Fuel & Food from the first shift | Call Arlene from the stopped cab. A county plow brings a fifth of a tank for $19.20, double the pump price. Its 18-minute ETA counts down over 18 seconds of play. Accounts payable carries any shortfall as an IOU |
| Wear | Hard hits, an overloaded winch, dragging a car on its belly | Parts at the yard | One system degrades, such as the light bar or the winch speed, until you fix it |

### Pay

The county schedule pays for call-out, hookup, winch time, loaded miles and storage. Heavy recoveries add $36. Each filed slip counts toward lifetime earnings. The clerk clears pending invoices every third slip and faxes the batch to the yard. New operators start with $35 in the till. Diesel costs $48 for a full tank, and the counter can sell a partial fill. Servicing a worn winch costs $24.

If the operator or wrecker is stuck, the truck log can call the county garage for a $24 tow back to Brandt’s yard. The operator confirms the charge and restarts unfinished fieldwork on the same ticket. Finished slips, observations, fuel and equipment carry over. The next county payments cover any unpaid balance.

### What grows

Brandt orders equipment at the yard office and fits it with the wrecker parked on the lot. The catalog has separate leaves for recovery gear, cab equipment and yard fittings.

| Upgrade | What it changes | Opens with |
| --- | --- | --- |
| Tire chains | Better grip, braking and deep-snow travel. Required for the run up Alder Cut | $95 at the yard office |
| Driving light bar and pillar spot | Wider beams. Aim the spot to read a fire plate from the road and look up the parcel on the plat | $115 at the yard office |
| Heated mirrors | Elements clear both mirrors on long hauls. Stock mirrors can be wiped by hand | $55 at the yard office |
| Snatch block set | A double line for Unit 38 and recurring loaded utility pickups | $175 at the yard office |
| Go-Jacks (wheel dollies) | Move cars with locked or broken wheels | First evidence hold |
| Scanner crystals | Tune the sheriff and county garage channels. The highway channel comes with the truck | $65 after meeting Deputy Kowalski |
| Second winch | Steady a jackknifed trailer on one drum while the other pulls the tractor. Deliver the whole combination to River Lanes | $340 after filing a heavy recovery and fitting the snatch block |
| Boom controls | Lift a car down off a roof or out of the trees | First impossible recovery (Act 2) |
| Auxiliary fuel tank | A reserve holds half a main tank. Buy the fuel at the yard or Esker and use the wrecker’s transfer hose in the field | $155 after filing the Unit 38 hold |
| Yard fittings | Meter fuel at the bulk tank or open twelve more stalls west of the original five. The register keeps the overflow carbons | Pump $145, west fence $245 |
| Second hold bay | Book a separate sheriff’s order in West Hold 2, lock the entrance chain and meet the deputy there to countersign the release | $185 after extending the west lot |
| Rollback (second truck) | Slide the bed to the snow, draw a light car up its runners and strap both sides. A heavy order waits for the wrecker while Arlene finds work for the carrier | $640 after twelve filed slips. Exchange keys at the parked truck’s driver door |

The plat book grows too. Roads you've driven get inked in, roads that aren't printed get your pencil, and you can pencil a mark wherever you saw something. Good work for the sheriff opens heavier ordinary calls as the equipment becomes available. A particular evidence hold needs a deputy's order, and a retrieval needs a road you can reach. A driver who stays on the printed roads can make a living there indefinitely. After the coordinated standstill and departure, the storm and ordinary county work continue, existing aftermath remains recoverable at Doreen's rates, and no new sightings occur in 24 HR Towing.

## Job catalog

The full game calls for ten job types. Early jobs are short and easy to read. Later ones are rigging puzzles. Dispatch can reuse a kind of recovery many times. A named driver, a case number and a particular truck each have one history.

| Job | Who's there | What you do | Skill | Story use |
| --- | --- | --- | --- | --- |
| Ditch pull | A stranded driver, cold and chatty | Winch the car back onto the road; they drive off | Anchor and angle | Some drivers didn't go off here. Twenty minutes ago they were on the four-lane |
| Hazard tow | Nobody; a taped car | Hook it out of a lane or off a shoulder and haul it to storage | Wheel-lift in tight spaces | Taped cars become landmarks. One night the ditch is empty and bare |
| Impossible recovery | Usually nobody. Sometimes the driver, calm and warm inside | Bring back a car it set down: roll it upright in a field, winch it off the flowage ice, lift it off a roof or out of the trees | Heavy, unusual rigging | A sighting's aftermath turned into work. The best rigging puzzles in the game |
| Jackknifed semi | The driver, sometimes a deputy | Straighten or upright it with two lines and snatch blocks, then tow it to the truck stop | Heavy rigging | An out-of-state driver watched the lights from his cab while he waited for you |
| Stuck plow | A county plow driver | Pull the plow out of a drift or ditch | Short, heavy pull | Duane went in the ditch looking up |
| Emergency vehicle | A deputy or EMTs | Pull an ambulance or squad car out, fast | Speed over finesse | The only job with a clock, and the clock only affects a pay bonus |
| Milk tanker | A driver from the 24-hour dairy | Recover a loaded tanker on a farm lane while the slosh shifts its weight | Load management | The dairy is the busiest place left. The herd won't go in when the lights are out |
| Evidence hold | Deputy Kowalski | Sign the custody card, move the car on dollies and lock it in the bay | Careful handling | Unit 38 first. Later, cars that came back with nobody in them |
| Look-see | Nobody | No deputy is free, so Arlene asks you to drive past a reported sighting and tell her what's there | Observation | Sends you toward the strange on purpose, without a tow |
| Passenger | Someone it set down far from home | Give them a ride to Esker Fuel & Food or the hospital | Company in the cab | They tell you plainly what happened to them |

### How Arlene finds the next job

Generate ordinary work from the first radio call. For the first pull, pick a nearby ditch with room to park, a straightforward cable angle and a landmark visible from the road. Teach the driver how to take the call, work the winch and file the slip on whichever pull comes up. Angie can be the nurse in that ditch or in a later one.

- Draw a recovery type and a compatible site from the open districts. Vary the shoulder or ditch, approach angle, vehicle, occupant and reason the sheriff needs it moved. Favor underused sites and types. If only one type is workable, vary its site and setup. Keep a reachable local pull in the pool even when a story offer is waiting.
- Build the radio call, directions, scene and paperwork from the same facts. A wagon blocking the dairy lane needs a clear place to set the wrecker, checked tape, directions that get you to that lane and a storage space back at Brandt's. On another run that lane might have a driver bound for the dairy with two wheels off the pavement. They drive away after the pull.
- From Act 2 on, build some ordinary calls from the aftermath pool. The car you saw upside down in a field three jobs ago becomes the call. About one ordinary job in five or six should be an impossible recovery once the gear for it is fitted.
- Reserve the few jobs that need a particular person, object or place. Ordinary work can take you past Unit 38 in the Swamp Road turnout. Once Arlene relays your report, Kowalski can offer a separate hold for that truck. The offer waits until your current slip is filed. On the radio you can take it or say "Keep me on rotation" and get a regular call immediately.
- Space the eight case leads by 5, 6, 5, 7, 6, 8, 5 and 6 filed ordinary jobs, respectively. Count the first five from a new shift and each subsequent interval from the previous case filing. Taking every lead when it arrives gives 48 ordinary jobs and eight case slips. Allowing three minutes per ordinary tow and four and a half per case gives a three-hour tuning target. The radio keeps an offered case available until Brandt chooses it. Aftermath stays where it was left, so a car you saw in a field twenty jobs ago is still there until someone brings it in.
- The storm leaves taped cars at plausible spots. An occupied shoulder stays occupied until the car is removed. Keep named vehicles and evidence out of the ordinary vehicle pool.

### Rigging on foot

At a scene you walk with a flashlight and place flares, chocks and cribbing. Anchor points highlight when you look at them. You run cable from the winch drum through snatch blocks to the attach points, then work the boom, winch and wheel-lift from the truck's side control panel. A needle gauge shows line tension. Pull too hard and the line slips or kinks, which costs money and time, never an injury. An assist option highlights suggested anchors for players who want less puzzle.

Impossible recoveries use the same tools in odd places. An upside-down car takes two lines and a snatch block to roll it onto its wheels. A car on the ice takes every foot of cable and a slow pull from the shore. A car on a roof or in the trees takes the boom.

### Tape and hold rules

- Tape is yellow and tied to a mirror or antenna. The deputy writes the date and a badge number on it in marker, and it rides with the car to your yard.
- A taped car found somewhere else, tape still on the mirror, is the county's proof that it was moved.
- A hold gets a custody card: case number, deputy, and the times and odometer readings at pickup and drop-off. The bay is locked and you hold the key.
- You can open a hold car. Nothing stops you and nobody checks. Kowalski may ask whether you went through it; you choose the answer, and it only changes the conversation.

## The mystery

Something else is moving cars in Tamarack County. It came with the storm. Lights pace the roads at night, cars turn up where no truck could leave them, and drivers come to miles from where they were driving with hours gone. The sheriff knows, the tow ban is how the county copes, and in the end the county simply prices it into the rate schedule.

### The truth (for the designer only)

- **Something above the storm lifts cars off the roads and sets them down somewhere else.** Nothing is dented. Headlights stay on and engines keep running. It sets them down gently and level, in places no truck could reach: a field with no tracks, a roof, the flowage ice, the tops of the tamaracks.
- **It takes what's out at night.** That's the ban: the fewer cars on the road, the fewer it moves. Taped ditch cars sit out every night, so they go first.
- **People go along.** They come to in their cars, warm and calm, hours later and miles away. Some face back the way they came. Some arrive in summer clothes with a sunburn on one side of the face and say it was warm where they were. A few haven't come back.
- **It arranges and repositions them.** From the Esker water tower, one blue Hoffmann sedan sits in the snowy stubble inside the Lindquist fence, headlights shining across unbroken snow toward its own farm lane at N5104. Bare wet rings at survey corners, living heifers on Kolpack and tracks ending in open snow remain distinct physical evidence.
- **It watches changes in position.** It may repeat a physical separation it witnessed, put something somewhere familiar, and wait to see what moves next. It has yet to distinguish the driver, the car and the two moving together as sources of choice. Its imitation can reproduce a destination. Human language, dispatch authority, kinship, rescue and ownership are outside what the evidence establishes.
- **When it's near, the storm stops.** The wind drops, the snow hangs or falls straight down, and the air warms enough to feel. The calm is the tell. It's pleasant, which is worse.
- **It can take a car off a moving wheel-lift.** On Route 2 the wagon holds its attention as the wrecker drives on. Elsewhere it may wait for the operator to unhook or choose another moment suited to what it has seen. Brandt's truck stays controllable, the engine keeps running and the road stays clear. Ambient events still never interfere with rigging under tension; the first Route 2 break is authored mechanical failure on a rusted tow eye. Even when its effect reaches a car, the light source stays distant.
- **It's steady.** It never turns into a threat. Being near it can make the truck's electrics falter, the radio fill with a slow pulse, and the compass swing, while the engine never dies.
- **What and why are never answered.** What it is, where the missing go, why it leaves after the county holds still, and whether boredom or having learned enough look identical from a cab all stay open. Tou's best guess: "I don't know if it's taking them or trying to put them back."

### Rules for the unexplained

- **Big enough to tell a friend.** If a player wouldn't mention it afterward, it's too small. No tell lives only on paper, in a number or in a VIN.
- **The lights keep their distance.** You can watch them move, a car lift away or taillights glide into the trees, and even when an effect reaches a vehicle on Route 2 or at Mai's forecourt, the light source remains distant. Overhead passes in Act 4 are the rare close exception.
- **Never what's behind the lights.** No craft, no beam source, no beings, no voices.
- **Never a threat.** It doesn't chase you, disable the wrecker or block the road you need. Every event ends on its own.
- **Never required.** No ordinary job needs you to watch an event or go look. Story calls give you a reason; they never force it.
- **Never during ambient rigging under tension.** No ambient event starts while a line is under tension or a car is coming down off the boom. Lights can hang beyond a treeline or yard fence while you work without interfering.
- **Every sight has a second channel.** Its lights make no sound at all. The second channel is the wind stopping and the pulse on the radio.
- **Its colors are its own.** Cold white-green light and bare dark ground. Never sodium orange, your amber or tape yellow.
- **Visible when nothing else is.** The storm swallows the world past about 100 meters. Its lights ignore the storm and read at several hundred. That's the first thing wrong with them.
- **Behavior, not motive.** Describe only what it visibly watches, repeats and tests. Keep private hypotheses on the design side and leave the next encounter for the solo sailing game.

### What people will actually say

Everyone gets an ordinary reason to be on the radio or at a scene, and some of them say what they saw plainly. Being matter-of-fact about it is the county's way of coping.

| Where you hear it | Example | What it tells you |
| --- | --- | --- |
| Duane to the county garage | "Garage, I'm going to sit here a minute." | He's stopped under them on Hendricks. Drive out and you'll find the plow sitting with its lights going |
| Arlene, logging a call on the air | "Got another one over Swamp Road. Lights, no action." | She hears these every night |
| Kowalski, asked straight | "Swamp gas." | The official explanation. She doesn't believe it |
| A driver in a ditch | "I was on the four-lane outside Wausau. Where am I?" | It moved them |
| Bev Lindquist | "The heifers have been standing like that since supper." | You can see the ring of cows from Kolpack |
| Mai at the register | "Lot lights went out at ten after two again." | She keeps track |
| Angie, after a shift | "Third sunburn this week. In January." | The people it takes come back a little changed |

Use these lines sparingly, one in three or four jobs, so they stay part of the night rather than a chorus. Give Duane ordinary shop talk on other passes. Save Tou's plain answers for the questions you choose to ask on the ride home.

The case reveals how the storm brought the lights, why the sheriff keeps Brandt working and what happened to the surveyor. Tou recognizes the section corners where the cars sit. Even he cannot explain who moves them or where the missing go.

### Acts

Each act builds on the last. Every step can wait while Brandt takes ordinary calls, and sightings keep happening in ordinary play whether or not you take the story (see Sightings).

| Act | What Brandt does | What that makes possible | What you see |
| --- | --- | --- | --- |
| 0. Normal | Take local recoveries on the radio | Work and payment continue here indefinitely | Far lights over the swamp, short calms, a remark or two |
| 1. The empty turnout | Find Unit 38 running in the Section 3 turnout, follow Tou's prints and tell Arlene | Kowalski opens the case on the surveyor and offers the hold | Prints that stop in open snow. A bare ring around the tripod |
| 2. Where they can't be | Read Tou's field book in the bay, look in on N5104, then go up the water tower | Arlene and Kowalski start sending you to the cars it sets down | An empty house with supper on the table. One blue Hoffmann sedan in the stubble inside the Lindquist fence, headlights aimed at N5104 |
| 3. Recruited | Bring a car in off the flowage ice (watched through the yard fence at STORAGE) and the carrier's wagon from Route 2 | Kowalski brings you into the missing-time inquiry. Route 2 demonstrates a repeated release and pre-arrival storage placement | A rusty tow eye breaks and is repaired; later the wagon lifts off the moving wheel-lift and turns up at STORAGE before Brandt arrives |
| 4. The ride | Drive up Alder Cut on chains, find Tou in the calm and bring him home | Tou's notes go to the county. Unit 38 is released | The snow hanging in the air, the hole in the storm, the lights directly overhead |
| 5. Afterward | Answer Angie's call at N5420, then join the county standstill at Esker Fuel & Food | The county prices existing aftermath into the rate schedule, tests holding completely still together, and watches the lights leave | Two parked cars nudge across the stripe while everyone stays parked; the distant light slides away and ordinary winter work continues |

### The eight calls on the case file

The totals below count ordinary slips when Brandt takes each case as soon as it becomes available. A deferred call stays with dispatch. The next interval starts when Brandt files that case slip.

| Ordinary slips filed | County business | What Brandt finds |
| --- | --- | --- |
| 5 | Get the door number off the white truck at the Section 3 turnout | Unit 38 idling with its headlights on and the driver's door open. The tripod stands in a ring of bare, wet ground. Tou's prints head north and stop mid-stride in open snow, with his rod case at the end of them, dry. Kowalski can put the truck on a custody card |
| 11 | Look in on N5104 Kolpack. The milk hauler says every light is on and nobody's answering | The Hoffmann place: the door open, supper on the table, nobody home. The car is gone from the drive, and a bare ring sits where it was parked. Tou had N5104 circled in his book |
| 16 | Go up the Esker water tower for Kowalski and see where the headlights past the Lindquist fence point | From the tank, one blue sedan sits in the snowy stubble inside the Lindquist fence, headlights shining across unbroken snow toward the Hoffmann lane (N5104). At ground level the plate reads WLP 504 |
| 23 | Bring a car in off the flowage ice above the dam | A sedan sits level in the middle of the ice with its headlights on the dam and no tracks around it. It takes every foot of cable. Two quiet distant lights watch through the yard fence behind STORAGE during the unload. Kowalski's report tells you about missing time and why the ban stays on |
| 29 | Recover the relief carrier's wagon (RUH 220) on Route 2 | Her wagon idles at the N5104 boxes with the mail on the seat and footprints ending in the field. On first winch take-up a rusty tow eye snaps off in the hook; Brandt reconnects to the sound tow point beside it. On a clear straight on Kolpack, the wind drops and the wagon separates off the moving wheel-lift with intact straps. Approaching on foot lifts it level away, leaving four tire prints; Kowalski immediately radios from STORAGE that RUH 220 is already there |
| 37 | Follow Tou's line up Alder Cut | Past the Kraemer place, Alder Cut is an old logging road on the 1936 plat that the modern plat dropped. On chains to the striped witness stakes. The wind stops, then the snow stops in the air around the truck. Tou's pencil lies in the snow beside the cap. Arlene picks up his portable |
| 42 | Bring the surveyor back to his truck | Tou stands in a bare ring at the end of Alder Cut under a hole in the storm, stars showing. He thinks he's been out forty minutes. His thermos is still warm and one side of his face is sunburned. On the way out, the lights pass directly over the cab. Ask him what you like on the ride home, then countersign Unit 38's release at the yard |
| 48 | Answer N5420 Alder Cut | Angie needs her sedan towed to storage so her ride to Memorial can use the drive. She signs at the porch and notes that the lights sat while Duane idled the plow and went right with him when he lifted the blade and pulled out. Lot 3 on the auction notice documents WLP 504's collection |

### Unit 38, from roadside sighting to evidence hold

The highway garage’s fax offers an unpaid stop. Tracking the fax or selecting the favor on the radio makes the turnout the next destination. Arlene talks the operator in, and the wrecker’s amber roof beacons start flashing as you approach the selected stop. The operator keeps the paying slip and can switch back to it at any time. Later contacts offer the same choice. Field observations carry forward into the county assignment. A contact who needs a free truck explains how to take the order when the current job is clear. Over several skipped calls or a long drive, Arlene goes from mentioning the favor to naming the next place or object to check.

1. An ordinary job takes you along Swamp Road. Its customer has their own car and their own slip. At the Section 3 turnout sits a white county pickup, clear of the lane, engine idling, headlights on, driver's door standing open. You can read **Survey Unit 38** on the door. Twenty feet away a tripod stands over the corner in a ring of bare, wet ground. You can finish the paying job and leave.
2. Boot prints head north from the tripod toward the swamp. A hundred steps out they stop mid-stride in open snow. Tou's rod case lies at the end of them, dry, with no snow on it. Walk out on your own, on this call or a later one. The pickup, prints and rod case stay between calls. Arlene knows only what you tell her.
3. Back at the cab you can tell Arlene, "Thirty-eight's running in the Section Three turnout with the door open. Prints go north and quit. Anybody heard from the surveyor?" That radio choice becomes available once you've seen the door and the rod case. The report can wait.
4. Arlene tries Tou on the county channel. When he doesn't answer, Kowalski asks for the location, opens a case and offers to meet you at the pickup. If you have a car on the hook, finish that job first. If you'd like to work other calls, the pickup stays in the turnout until you take the order.
5. Now there is a deputy, a case number and a reason to use the hold bay. Sign with Kowalski, stow the tripod, fit the dollies, bring that same pickup in and lock the chain before faxing. Tou's field book rides on the seat. It isn't numbers. It's sketches: rings drawn on the section grid, each on a corner, N5104 circled, and a little drawing of the Esker water tower with "see from the tank" under it. You can close the cover and go back to work.

### The ride home

You drive and pick questions. Tou answers short and dry.

- **Where were you?** "Taking a shot on the corner. The wind quit. Forty minutes, maybe." When you tell him how long it's been: "Then my book's wrong."
- **The sunburn?** "It was warm where I was. That's all I've got."
- **The rings?** "On section corners. I'd set my rod, take the shot, walk on to the next. That's where I found the bare spots."
- **The cars?** "Not a dent on one of them. I don't know if it's taking them or trying to put them back."
- **The people?** "Most come back. They're all fine. That's the part I don't like."
- **Why does it follow me?** "I stopped to set the rod. They stopped too. I walked the chain out and there they were again."
- **Is it stopping?** "It hasn't hurried once since the snow started."
- **Why go back out?** "Somebody ought to keep the corners."

He asks to be dropped at your yard and leaves his field book for the county. Kowalski radios the release. Pull the card for Unit 38 and countersign when Tou signs for his truck. He drives north.

### The ending

1. A fax from the county board's emergency session. The tow ban stays in effect "pending conditions," and the sheriff is authorized to recover vehicles "wherever found."
2. Doreen's revised rate schedule. New lines sit between winch time and storage: *vehicle on structure*, *vehicle on ice*, *vehicle inverted, no approach*. The county prices the work already on the books and moves on.
3. A call from N5420 Alder Cut, the last case call. Angie needs her blue sedan towed to storage so her ride to Memorial can use the drive. If you pulled her out on an earlier shift, she remembers the tow. As she turns to the door she adds what she saw: Duane idled the plow and the lights sat too; when he lifted the blade and pulled out, they went right with him. You tow her car to storage.
4. A fax: a public auction notice for unclaimed vehicles in storage. Lot 3 records WLP 504 (Hoffmann) collected under sheriff's order, owner notice returned.
5. Back in the cab, Arlene offers a standing request to meet at Esker Fuel & Food with the plow drivers and sheriff's deputies (or stay on rotation). When Brandt accepts, Duane and Arlene brief the county channel on what stops the lights. Brandt pulls off into Mai's forecourt facing two parked cars while county units park across the road.
6. The wind drops. Everyone holds still. After ~5 seconds, the closer car rolls half a tire turn across the white parking stripe; headlights shift on the storefront. After ~11 seconds, the second car shifts sideways a few inches. If Brandt moves or steps out, the lights linger and Arlene asks Brandt to park again. After ~8 uninterrupted quiet seconds, the distant light slides across the empty road and dwindles behind the trees. Wind and snow return, wipers sweep, and dispatch clears the county. Credits frame the two ordinary cars and the tire across the stripe.
7. The storm and work continue. Existing unusual aftermath on the books remains recoverable at Doreen's rates; all new sightings in Towing end at departure.

## Sightings

Sightings are the strange things that happen during ordinary play. They come whether or not you take the story calls, so a player who never investigates still feels the county change. Story calls add set pieces and answers; sightings are the weather of the game.

### The sighting director

- Nothing happens on the first two jobs. Let the county be normal first.
- Each drive can hold at most one major event, on the drive out or back. Minor tells (a short calm, a remark, a flicker) can come any time after that.
- No major event starts while you're rigging on foot; at most, far lights hang over the treeline. Nothing touches the route you need. Events pick a spot ahead of the truck, past the edge of the storm, and run on their own clock.
- The more slips you've filed, the closer and longer the sightings get. Story acts can raise the tier early.
- Once-only events fire once per save. Repeatable ones have cooldowns so they never become routine.
- Aftermath persists. A car in a field stays until someone tows it. Rings and pressed lines last a few jobs, then the snow covers them.
- Arlene doesn't mention an ambient event unless you radio it in. From Act 3 on, she stops pretending she didn't hear about it.

| Tier | Starts | How close | How often | Typical events |
| --- | --- | --- | --- | --- |
| 1. Far | Slip 3 | Over the horizon | One drive in three | Lights over the swamp, short calms, green flashes |
| 2. Pacing | Slip 8 | A field away | Most drives | Pacing lights, electrics fading, cars in fields, the cow ring |
| 3. Close | Slip 20 or Act 2 | Across the road | Every drive, one major at most | The lift, the car into the woods, streetlights, missing time |
| 4. Overhead | Slip 40 or Act 4 | Directly above | Rare and big | Hanging snow, the hole in the storm, the dry roof, a car at your gate |

### Event catalog

Every event is listed with its ID, the tier it starts at and what it leaves behind. IDs are for the build.

#### In the sky

| ID | Tier | What you see and hear | What's left |
| --- | --- | --- | --- |
| `swamp_lights` | 1 | Three cold lights hang in a row over the swamp treeline, perfectly still, then go out together. No sound | Nothing. Arlene logs it if you call it in |
| `pacing_lights` | 2 | A cluster of lights keeps pace with the wrecker a field away, matching your speed. Stop and they stop. Turn toward them and they're always over the next field | Nothing. The signature event, repeatable |
| `moving_moon` | 2 | A broad glow crosses slowly behind the clouds. The snow-glow brightens and every shadow swings across the road. About twenty seconds | Nothing |
| `far_landing` | 2 | Lights drop below the treeline a mile off. The snow above them glows from underneath, then they lift and go | A bare ring at that spot, if you drive out |
| `mirror_follow` | 3 | On a loaded haul, lights trail the wrecker. You see them in the side mirror, low over the road behind the car on your hook | Nothing |
| `streetlights_out` | 3 | Esker's streetlights go out one at a time down Main as if something passed over, then come back on in the same order | Mai mentions the lot lights next stop |
| `the_lift` | 3 | Far ahead, lights settle over a taped car in a ditch. The car rises off the shoulder, level, headlights still on, and is carried off over the treeline | An empty, bare ditch. The car turns up later as an impossible recovery |
| `yard_visit` | 3 | As you come up K, lights hang over your storage stalls, then slide north | Every car in storage now faces the same way (`yard_turned`) |
| `snow_column` | 3 | Far off, a column of light where the snow falls upward | A bare ring |
| `overhead` | 4 | The lights pass directly over the wrecker, low. The cab fills with cold light, the dash goes dark and the snow stops. Then they're gone | Nothing. Once on the way out of Alder Cut, and rare before departure |

#### On the road, happening live

| ID | Tier | What you see and hear | What's left |
| --- | --- | --- | --- |
| `woods_car` | 3 | Taillights ahead on an empty road. The car leaves the road at speed without a bump, taillights level, glides between trees too close together for it, and goes dark | An unbroken snowbank. Tracks start ten feet into the trees, run straight through gaps narrower than the car, and end at a steaming ring |
| `empty_oncoming` | 3 | Headlights come at you on a tow-ban road. As the car passes, nobody's at the wheel. In the mirror its taillights are already gone | Nothing |
| `deer_line` | 2 | A line of deer stands across the road, every head tipped up. They don't move for the horn or the lights. When the calm ends, they walk off together | Hoofprints in a straight line |
| `plow_stopped` | 2 | Duane's plow sits in the road with its lights going and the blade down. He's in the cab looking up. He waves you around | On the scanner after: "Garage, I'm going to sit here a minute." |
| `power_lines` | 2 | The power lines along the road hum loud enough to hear in the cab, and the snow shakes off them in one long wave | Nothing |
| `dry_road` | 2 | A quarter mile of pavement is bare, wet and steaming, and the air in the cab warms. Past it, the road is glazed | The wet stretch refreezes over a few jobs |
| `snow_roof` | 4 | You drive under something you can't see. For two hundred meters no snow falls, the road is dry and the storm's noise drops away. Then the snow starts again behind you | A dry strip of road for a while |

#### Found afterward

| ID | Tier | What you find | What's left |
| --- | --- | --- | --- |
| `field_car` | 2 | A spotless car sits upside down in the middle of a section, headlights on, engine running, no tracks in or out | Stays until towed. Becomes an impossible recovery: roll it with two lines |
| `bare_ring` | 2 | A ring of bare, wet ground where something sat, steaming. The most common leftover | Snowed over in a few jobs |
| `cow_ring` | 2 | The Lindquists' heifers stand in a perfect circle in the snow, heads in | Gary goes in the ditch checking them, again |
| `empty_ditch` | 2 | A taped car you've passed for weeks is gone. Its ditch is bare and dry, and the tape lies neatly on the ground | The car turns up somewhere else |
| `nose_car` | 3 | A car stands on its nose in a field, perfectly balanced | Impossible recovery |
| `roof_car` | 3 | A car sits level on the roof of the co-op office | Impossible recovery with the boom |
| `ice_car` | 3 | A car sits in the middle of the flowage above the dam, headlights on the dam | Impossible recovery: every foot of cable from shore |
| `tree_car` | 3 | A car rests in the tops of the tamaracks along Swamp Road, eight feet up, level | Impossible recovery with the boom and a snatch block |
| `green_circle` | 3 | A circle of summer grass steams in a snowfield, with dandelions in it | Snowed over in a few jobs |
| `pressed_lines` | 3 | Long straight lines pressed into the snow across a field, too regular to be drifts | Part of the pattern you can see from the water tower |
| `yard_turned` | 3 | You come back to find every car in storage turned to face north | Stays. Nobody comments unless you ask |
| `hoffmann_field` | 3 | From the Esker water tower, one blue sedan sits in the snowy stubble inside the Lindquist fence, headlights aimed across unbroken snow at the Hoffmann lane | Story call 3 sends you up; ground-level plate reads WLP 504 until sheriff collection for Lot 3 |
| `gate_car` | 4 | A car sits outside your yard gate, running, nobody in it, set down square to the gate | Arlene: "That's not one of mine." The sheriff authorizes the tow (pre-departure only) |

#### Weather

| ID | Tier | What you see and hear | What's left |
| --- | --- | --- | --- |
| `the_calm` | 1 | The wind stops dead. Snow falls straight down and the storm's noise drops out, leaving the diesel and the heater fan. Short at first, longer later. Comes with most major events | Nothing. The signature second channel |
| `green_flash` | 1 | Green-white flashes light the clouds from inside. No thunder follows | Nothing |
| `warm_air` | 2 | Frost on the windshield runs. On foot, the warmth meter fills instead of draining | The relief is the tell |
| `thaw_glaze` | 2 | Water drips off the mirrors and the light bar, then everything glazes as the cold comes back | Cosmetic |
| `snow_up` | 3 | In a field nearby, the snow falls upward | A bare ring |
| `hanging_snow` | 4 | The flakes stop in the air. Your headlights light them like dust. Drive through and they part around the truck | Nothing. Once on Alder Cut, and rare before departure |
| `storm_hole` | 4 | The clouds open in a circle overhead: stars, with the storm walled around them. It closes over a minute | Once at the end of Alder Cut, then very rare before departure |

#### The wrecker

| ID | Tier | What happens | Guards |
| --- | --- | --- | --- |
| `electrics_fade` | 2 | The headlights, dash lights and radio dim to nothing for a few seconds. The engine keeps running and the light bar keeps turning | Never while you're braking hard or on a grade |
| `compass_turns` | 2 | The dash compass swings away from north and holds on the lights. You can follow it to them | Settles back when they go |
| `radio_pulse` | 2 | A slow, even pulse fills Arlene's channel under the static | Arlene's next transmission comes through clean |
| `missing_time` | 3 | A cut to black. You're farther along the same road, the clock is forty minutes later, and Arlene is asking where you've been | Never moves you farther from the job, never during a recovery, at most once every few shifts. Fuel is unchanged |

#### People

| ID | Tier | Who and what | Where |
| --- | --- | --- | --- |
| `arlene_log` | 1 | Arlene, on the air: "Lights over Swamp Road. No action." | Radio, between calls |
| `kowalski_swamp` | 1 | Kowalski, if you ask about the lights: "Swamp gas." At the hold: "That's not anything." | At a scene with her |
| `displaced_driver` | 2 | "I was on the four-lane outside Wausau. Where am I?" | Replaces a ditch customer's usual line |
| `gentle_driver` | 2 | "It picked the whole car up. Set it down real gentle." | Ditch customer |
| `lost_hours` | 2 | "I pulled over to look. Ten minutes, tops." Arlene took the call three hours ago | Ditch customer |
| `duane_sits` | 2 | "Garage, I'm going to sit here a minute." | Scanner. Pairs with `plow_stopped` |
| `bev_heifers` | 2 | "They've been standing like that since supper." | A Kolpack pull. Pairs with `cow_ring` |
| `mai_lot` | 2 | "Lot lights went out at ten after two again." | Esker Fuel & Food. Pairs with `streetlights_out` |
| `angie_sunburn` | 2 | "Third sunburn this week. In January." | Angie, on a pull |
| `summer_driver` | 3 | A driver in a T-shirt, sunburned on one side: "It was warm where I was." They ask for a ride | A passenger job to Esker Fuel & Food |

## Cast

The cast is small and almost everyone works nights. Most contact is by radio, fax or a few lines at a scene. You play Brandt, who is never seen and speaks only through short choices.

| Name | Role | Where you meet them | What they know | Voice |
| --- | --- | --- | --- | --- |
| Arlene Kujawa | Overnight dispatcher, Tamarack County 911 | The radio, every job | Compares the timing and location of county calls against moving and parked trucks; logs sightings as "no action" and coordinates the county standstill | Flat, warm, efficient. Uses your call sign and never hurries |
| Deputy Jess Kowalski | Night-shift deputy on her third double | Scenes, holds, the bay | Every missing-time case since the snow started, witnesses the lights at storage, and finds RUH 220 waiting at the amber posts | Tired and dry; honest when asked straight |
| Tou Vang | County surveyor, 20 years setting corners | Absent until Act 4; present through his field book and his truck | That bare spots appear at section corners he worked, and the lights paused and moved with his chain | Precise, unbothered, won't speculate |
| Sheriff Ron Siebert | Keeps the ban in place | Signatures on faxes, one radio call | Authorizes emergency tows and unclaimed storage collection under the ban | Never more than one sentence at a time |
| Doreen Pfaff | Clerk's office, accounts payable | Faxes only | How to bill for a car on a roof | Typed memos with underlines |
| Duane Ruesch | County plow driver, 31 winters | Stuck plows, radio chatter | Every road by feel, and where the lights sit over his routes | Talks through the whole pull. His jokes slowly stop being jokes |
| Mai Xiong | Night clerk at Esker Fuel & Food | At the counter | When the lot lights go out, and who has stopped coming in. She keeps a tally of regulars on register tape | Quick and funny |
| Angie Kraemer | Night nurse at Tamarack Memorial; lives at N5420 Alder Cut, the last house before the swamp | An early generated ditch pull can introduce her. She treats the people who come back. She calls in Act 5 | What the people who come back look like | Practical and kind, a little calmer each time |
| Gary and Bev Lindquist | Elderly dairy farmers on Kolpack Road | Gary goes in the ditch checking heifers, over and over | Bev: "The heifers have been standing like that since supper." | Comic, stubborn, unchanged |
| The Hoffmanns | Dairy family at N5104 Kolpack | Never. Their empty house and their car | Nothing anyone can ask them | — |
| Stranded drivers | Out-of-state truckers, a propane driver, kids home from college | Ditch pulls and semis | Some of them where they were before they were here | Generated from a pool of lines per district |

## The map

The map is one compressed township on a one-mile road grid, with spokes running from your yard out to the river and the county seat. It's small enough to learn by heart, which is what makes a car upside down in a field you know so wrong.

**Scale.** One game mile is 400 meters, about a quarter of real size, so a section takes about 20 seconds at 45 mph. The township is six sections square, about 2.4 km a side. Add three miles of highway east to Tamarack and the four-lane along the river to the west. The odometer counts game miles.

Every spoke starts at the yard in Esker. The lights show up everywhere, but they settle over the swamp, and Alder Cut runs north off Swamp Road into the middle of it.

### Districts

| District | Where | What's there | Roads | Jobs |
| --- | --- | --- | --- | --- |
| Esker | Center-west | Your yard on the north edge, Esker Fuel & Food (open 24 hours), St. Hedwig's twin steeples, Zion Lutheran, the fire hall, the feed co-op, the Esker Tap (closed, sign still lit), a shut cheese factory, the water tower | Highway 64 (Main Street), County K | Ditch pulls, look-sees. The water tower overlooks the dairy grid |
| The dairy grid | South and east | Section-line town roads named for families, farms with orange sodium yard lights and bunker silos, the 24-hour Brzezinski Dairy with its lit freestall barns, the Hoffmann place at N5104 | Kolpack Rd, Hendricks Rd, Zielinski Rd, County FF | Ditch pulls, milk tankers, hazard tows. The Hoffmann sedan sits in the stubble behind the Lindquist fence facing N5104 |
| Ginseng gardens and the swamp | North | Rows of bare shade frames (posts and wire) over straw-covered beds; the Tamarack Swamp, which is state land; Swamp Road, which dead-ends at it; Alder Cut, printed as far as the Kraemer place | County K north, Swamp Rd, Garden Ln, Alder Cut Rd | Ditch pulls and checked hazards. Unit 38 stands in its turnout. Where the lights settle |
| River and the four-lane | West | The Tamarack River, the Esker dam and flowage, the river bridge, the four-lane US 59 with a truck stop at the interchange and a wayside rest area | US 59, the Highway 64 bridge, River Rd | Jackknifed semis, emergency vehicles, cars on the flowage ice |
| Tamarack (county seat) | East end of Highway 64 | Sheriff's office and 911 center, courthouse, county highway garage, Tamarack Memorial hospital, a radio tower with a red beacon you can see from most of the map | Highway 64 | Stuck plows, emergency vehicles |

### Finding your way without GPS

- **The plat book** is the map: parcels, owner names, section numbers and fire numbers. Glance at it on the passenger seat while driving, or pull over to study it.
- **Fire numbers** follow the real grid. The prefix is N on north–south roads and W on east–west roads, and every number is 20 feet, so about 264 to a mile. Experienced players read a sign and know how far along the road they are.
- **Landmarks** do the rest: the radio tower's red beacon to the east, St. Hedwig's steeples, the dairy's lit barns, the roar of the dam, and the orange skyglow over Esker and Tamarack.
- **Arlene talks you in** whenever you ask, by landmark: "Past the co-op, left at the Lindquist silo." Up Alder Cut past the Kraemer place she can't: "I don't have anything out there."
- **The dash compass** gives heading only, as period trucks did, except when it's pointing at them.
- **Your marks.** The plat book inks in the roads you've driven. Roads that aren't printed go in in pencil, and you can mark anything you saw.

### How sightings are built

- **During the story**, set pieces are hand-placed: Unit 38's turnout, N5104, the Hoffmann field sedan behind the Lindquist fence, the flowage car and storage witness, the Route 2 boxes and Kolpack straight, Alder Cut, and Mai's forecourt for the standstill.
- **Ambient events** come from the sighting director. Each one picks a spot along your route ahead of the truck, past the edge of the storm, and runs on its own clock.
- **The lights** are emissive sprites with small lights of their own that ignore the storm fog, so they read at 300 meters while the ground fades at 100. They hold a set distance from the truck and drop behind terrain or a treeline if you close in.
- **The calm** is an override on the storm: wind to zero, flakes falling straight or frozen, fog pushed back, the wind audio ducked.
- **Aftermath props** (an upside-down car, a bare ring, pressed lines) are placed out of sight, beyond the fog, and saved with the world.
- **After departure**, all new live sightings, weather overrides, and synthetic aftermath generation stop. Existing pre-hold aftermath stays recoverable at Doreen's rates while ordinary snowy county work continues indefinitely.

## Visual style

The look is PS2-era Silent Hill 2 moved to a county highway at 3 a.m.: low resolution, snow doing the fog's job, film grain, and a palette where every saturated color means something. PS1 style was the alternative. Its wobbling geometry reads retro and cute, while PS2's stable geometry and soft fog suit a game about things that shouldn't be where they are.

### Rendering rules

- The world renders at 288 lines with square pixels and nearest-neighbor upscaling. The width follows the screen aspect ratio, from 384 × 288 at 4:3 to 512 × 288 at 16:9.
- 30 fps target, with a 60 fps option.
- Textures 128 to 256 pixels with bilinear filtering. A little shimmer is fine.
- World lighting is per-vertex. Only the headlights, spot and flashlight light per-pixel, and only the flashlight casts shadows, as in Silent Hill 2.
- Polygon budgets: the wrecker about 8,000 triangles, cars 1,500 to 3,000, farm buildings 300 to 1,500, people about 2,000.
- Snow replaces fog. Distance fog is tinted storm blue with 60 to 120 meters of visibility. Streaking snow billboards thicken in the headlights into a tunnel, and drift sprites cross the road. Its lights are the only thing the fog doesn't touch.
- Faint CRT scanlines, film grain, a slight vignette and a little horizontal bleed on bright edges.
- None of the modern extras: no screen-space reflections, simulated volumetric fog, depth of field or motion blur.
- Side mirrors are low-resolution render textures, so the car on your hook, and sometimes the lights behind it, show in them.
- Your tire tracks persist as decals. On roads you've driven you can see where you've been. Cars it set down have no tracks at all.

### Palette

| Name | Hex | Used for | Rule |
| --- | --- | --- | --- |
| Storm | #1B2330 | Sky, far distance | The base everything sits on |
| Snow shadow | #7F8B9B | Snow away from light |  |
| Snow lit | #D9DEE4 | Snow in the headlights |  |
| Sodium | #E8892B | Streetlights, yard lights, skyglow | The county's lights |
| Cold | #B7D9CF | Its lights and their glow on the snow | Its color only. This is the main tell |
| Thaw | #6E8F4A | Summer grass in the green circle | The only living green in the game |
| Beacon amber | #FFB000 | Your light bar and work lights | Yours only |
| Tape | #F4E409 | Checked-vehicle tape | Reserved. Nothing else in the game uses this yellow |
| Tail red | #B3202A | Taillights, flares, the tower beacon |  |
| Truck maroon / cream | #6B1F24 / #E8E0CB | Your wrecker | Two-tone 1990s livery |

### The truck

A 1990s Class 8 conventional with an integrated 35-ton wrecker body: boom, underlift and two winches. It's maroon over cream with an amber light bar and door lettering that reads "BRANDT TOWING & RECOVERY · ESKER, WIS. · 24 HR." The cab is the home space and gets the most detail: bench seat, plat book on the passenger side, thermos, a clipboard of slips, a dash compass, and the dispatch radio and scanner.

### Light tells

Over Esker and Tamarack the sky glows orange, and the yard lights are sodium. Its lights are cold white-green and show through the storm farther than anything else can. When they're near, the snow in your headlights looks colder, and when the calm comes it stops moving. People are drawn plainly, with restrained faces and heavy winter clothes. Nobody is made uncanny on purpose, including the people it brought back.

## Audio

The truck, wind, dispatch and the county scanner make up the soundtrack. Silence is the main tool.

- **The truck:** diesel idle and turbo spool, the engine brake on grades, air brakes, the PTO's whine when the wrecker body engages, chains on pavement, wipers and the backup alarm. Winch cable creaks under load and rises in pitch as tension climbs, so you can hear the gauge. The heater fan is the comfort sound, and it gets a little louder when you're cold.
- **Dispatch radio:** Arlene on the county channel, in plain language with a squelch tail after each call. You answer by push-to-talk choices. When the lights are near, a slow, even pulse rides under the static.
- **Scanner:** deputies, plow drivers and the county garage. This is where most overheard story comes from, including the sighting calls, and the upgrade adds channels.
- **Outside the cab:** layered wind, snow hissing on your jacket, boots squeaking in cold snow, the dairy's vacuum pumps far off, the dam's roar. Sodium lights buzz. Its lights make no sound at all.
- **The calm is quiet.** The wind stops, the dairy's vacuum pumps stop, the dogs stop. Only the diesel, the heater fan and your boots are left.
- **The yard:** the fax machine's handshake before every document, fluorescent hum in the office and the bay furnace.
- **Dialogue.** Speaker-tagged subtitles carry dispatch calls, roadside conversations, scanner traffic and Tou’s ride home. A key-up click and squelch mark county transmissions.

## UI and typography

Almost all of the UI is paper or truck hardware. A drive opens behind the wrecker, with a small MPH readout beside the camera switch. Switch to the cab to read the dash instruments. The operator's view choice carries across shifts. On touchscreens, the wheel, pedals and equipment controls take the shapes of the things you handle. The paperwork is a slip, a book, a fax or a card you hold up to the camera.

### Screens

| Screen | What it is in the world | What it shows | Type |
| --- | --- | --- | --- |
| Dash | The gauge cluster and a compass on the dash pad | Speed, trip and total odometer, fuel, air pressure, heater, heading | DSEG7 for the odometer; needles for the rest |
| Radio stack | Dispatch radio and scanner | Channel, a receive light, the last three calls as text | DSEG14 on the LCDs |
| Plat book | Spiral-bound county atlas on the passenger seat | Sections, parcels, owners, fire numbers, your ink and pencil | Public Sans for print, Caveat for your pencil |
| Tow slip | Three-part carbonless form on a clipboard | Job, location, vehicle, VIN, plate, odometer at each stage, loaded miles, charges | IBM Plex Mono for the form, Caveat for your entries |
| Custody card | Sheriff's evidence tag | Case number, deputy, times, odometer readings, signatures | IBM Plex Mono and Caveat |
| Fax | Thermal paper curling out of the office machine | Invoices, rejections, payments, resolutions | IBM Plex Mono, printed slightly faded |
| Field book | Tou's waterproof survey book | Sketches of the rings on the section grid, N5104 circled, the water tower | Architects Daughter |
| Parts catalog | A paper catalog with a fax order form | Upgrades and prices | Public Sans, prices in IBM Plex Mono |
| Signs | Green road signs and fire-number plates in the world | Road names, fire numbers, mileage | Overpass |
| Title and menus | The title card is a green guide sign | Settings, saves | Overpass |

### Rules

- No minimap, waypoint or objective marker. The current job is the top slip on the clipboard.
- One key glances at the clipboard or plat book while you drive: a tilted, low-detail view in your lap. Stop the truck to study either one full-screen.
- Pause and open **Directions & next action** in the truck log to read a route cue, review the current procedure, or check what you can operate within reach. Brief equipment feedback appears when you act.
- Subtitles are Overpass Semibold with a speaker tag such as DISPATCH or KOWALSKI.
- UI is drawn at output resolution over the 288-line world, so text stays crisp while the world stays rough.
- Every color tell has a second channel. Its lights come with the calm, and the tape is printed with SHERIFF in black.

### Fonts

All of these are under the SIL Open Font License, so they're free to ship in a commercial game.

| Use | Font | Why |
| --- | --- | --- |
| Signs, title, menus, prompts, subtitles | [Overpass](https://fonts.google.com/specimen/Overpass/about) | An open interpretation of Highway Gothic, the US road-sign alphabet |
| Forms, fax, slips, prices | IBM Plex Mono | A clean monospace that stays legible tiny |
| Your handwriting | Caveat | A fast, legible pencil hand |
| Tou's field book | Architects Daughter | Draftsman's block lettering, the way surveyors write |
| Plat book print, catalog, county documents | Public Sans | A neutral, institutional sans |
| Odometer, radio clock | [DSEG7 Classic](https://www.npmjs.com/package/dseg) | Seven-segment digits |
| Radio LCD text | DSEG14 Classic | Fourteen-segment letters from the same family |

## County fieldwork

The Hoffmann look-see and Unit 38 each have a named case. Arlene can also offer a paid check at the parish, the dam landing or the ginseng dryhouse. The operator can pass on the visit and take the waiting tow. The same county pays routine ditch pulls, checked-car hauls and passenger transfers between cases. A plow driver takes the wheel after a recovery. A milk hauler waits for the sealed truck at the dairy transfer pad. The trailer receiver looks for the last axle inside the posts at River Lanes.

Brandt can read a checked car’s original date, badge and road at the driver’s mirror. Those details stay with the car if it moves and reach the impound copy. Fire numbers lead from an actual roadside plate to the owner’s parcel on the plat. The wrecker has working mirror heaters, a pillar spot, a blower and a crank window. Heated shelter matters on long jobs outside.

Highway 64 reaches the county garage three miles east of County FF. Bay 03 receives disabled county cars after Brandt checks which axle can roll. At Memorial an EMT wheels the cot through the night doors while her partner stays with the ambulance. In Esker, clearing a taped car off the fire apron gives the volunteers room to bring Tanker 2 outside.

The yard can keep two trucks on separate keys. The rollback has its own tank, odometer and deck controls. At the wheel-lift, the free axle tracks the corner as the wrecker rolls and holds its angle when the driver stops. On the river job the drum stays ashore while Brandt walks the hook out to the sedan. At the co-op a ladder reaches the car on the canopy. Both ends of its sling must be in place before the boom can lift it clear of the roof.

## Sources

Checked 2026-11-23: [Outagamie County tow ban](https://news.yahoo.com/outagamie-county-suspends-towing-41-110330581.html) · [Sheboygan County towing ordinance](https://sheboygancounty.com/home/showpublisheddocument/6894/635895660988700000) · [Livingston County checked-vehicle tape](https://whmi.com/news/article/35483) · [Austin PD hold definition](https://www.AustinTexas.gov/sites/default/files/files/350%20Vehicle%20Towing%20and%20Impound.pdf) · [Fond du Lac County rural addressing](https://www.fdlco.wi.gov/departments/departments-f-m/land-information/rural-address-numbering-system) · [Dane County rural addressing](https://department8-test.countyofdane.com/documents/pdf/Zoning-Forms/Rural-Address-Assignment-and-Supplies-Application.pdf) · [Overpass](https://fonts.google.com/specimen/Overpass/about) · [DSEG](https://www.npmjs.com/package/dseg)

Checked 2026-11-24: [MPR News, "When UFOs visited western Wisconsin"](https://www.mprnews.org/story/2018/07/27/when-ufos-visited-western-wisconsin) · [Wikipedia, Michigan "swamp gas" UFO reports](https://en.wikipedia.org/wiki/Michigan_%22swamp_gas%22_UFO_reports) · [Bentley Historical Library, "Flying saucers and swamp gas"](https://bentley.umich.edu/news-events/magazine/flying-saucers-and-swamp-gas) · [NWS Milwaukee/Sullivan, Groundhog Day 2016 snowstorm](https://www.weather.gov/mkx/groundhogdaysnowfall)
