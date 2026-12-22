extends RefCounted
## Economy, damage and handling share one table with the armory and HUD.
const STOCK := [
# name, cost, type, damage, RPM, magazine, reload s, recoil, zoom FOV
	["Cove",      0,"Pistol",   30, 370, 15,1.35,1.10,61],
	["Wasp",    450,"Auto",     23, 740, 20,1.55,1.25,60],
	["Merit",   600,"Pistol",   40, 320, 12,1.45,0.94,55],
	["Oxide",   850,"Revolver", 61, 215,  6,1.95,1.65,50],
	["Swift",  1050,"SMG",      23, 905, 28,1.65,0.92,57],
	["Tempest",1550,"SMG",      27, 810, 35,1.85,0.96,54],
	["Breaker", 950,"Shotgun",  16,  85,  6,2.35,2.40,60],
	["Surge",  1800,"Shotgun",  13, 175,  9,2.45,2.00,57],
	["Kestrel",1950,"Rifle",    31, 660, 25,1.85,1.05,51],
	["Corsair",2800,"Rifle",    36, 670, 30,2.05,1.14,48],
	["Mirage", 3000,"Rifle",    34, 765, 32,2.15,0.90,49],
	["Typhoon",3150,"Rifle",    43, 540, 24,2.15,1.35,45],
	["Scout",  1250,"Marksman", 66, 210, 10,1.95,1.40,31],
	["Piercer",2450,"Marksman", 83, 152,  8,2.20,1.85,28],
	["Horizon",4200,"Sniper",  135,  54,  5,2.90,2.80,19],
	["Atlas",  3200,"LMG",      30, 780, 75,3.10,1.15,52],
]
const EXTRA := [
	["Smoke",250,"Break sight lines for 8 seconds.  [Q]"],
	["Pulse",350,"Reveal nearby enemies for 5 seconds.  [C]"],
	["Med kit",400,"Recover up to 45 health.  [X]"],
	["Light vest",400,"Absorbs 25 damage."],
	["Heavy vest",950,"Absorbs 50 damage."]
]
const PRIMARY := 9

static func label(i:int) -> String:
	return STOCK[i][0] if i<16 else EXTRA[i-16][0]

static func cost(i:int) -> int:
	return STOCK[i][1] if i<16 else EXTRA[i-16][1]

static func group(i:int) -> int:
	if i < 4: return 0
	if i < 16: return 1
	if i < 19: return i-14
	return 5

static func loadout() -> Array[int]:
	return [0,PRIMARY,-1,-1,-1,-1]
