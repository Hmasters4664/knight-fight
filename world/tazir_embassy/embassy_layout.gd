@tool
extends RefCounted
## Layout data for the Embassy of Tazir. EDIT THIS FILE to change the building.
##
## Plan coordinates, in metres: u = west -> east (0..52), v = north -> south (0..72).
## Room:  [name, Rect2(u, v, width, depth), [doors], secret?]
## Door:  [side, position 0..1 along that side, type]
##        side: "N" "S" "E" "W"   type: "door" (COGITO door), "arch" (3 m opening), "hidden"

const W := 52.0
const D := 72.0
const FLOOR_H := 4.5
## Floor surface height of each level: basement, first, second, third. Then the roof.
const LEVELS := [-4.5, 0.0, 4.5, 9.0]
const ROOF := 13.5
const COURT := Rect2(18, 23, 16, 24)
const WELL_W := Rect2(0, 34, 11, 8)
const WELL_E := Rect2(41, 34, 11, 8)

static func rooms() -> Array:
	var out := [_basement(), _first(), _second(), _third()]
	for level: Array in out:
		level.append(["Stairs W", WELL_W, [["E", 0.5, "arch"]], false])
		level.append(["Stairs E", WELL_E, [["W", 0.5, "arch"]], false])
	return out

static func _basement() -> Array:
	return [
		["Cold Storage", Rect2(0, 2, 11, 11), [["E", 0.5, "door"]], false],
		["Food Storage", Rect2(0, 13, 11, 11), [["E", 0.5, "door"]], false],
		["Supply Storage", Rect2(0, 24, 11, 10), [["E", 0.5, "door"]], false],
		["Equipment Storage", Rect2(0, 42, 11, 8), [["E", 0.5, "door"]], false],
		["Fuel and Oil Store", Rect2(0, 50, 11, 8), [["E", 0.5, "door"]], false],
		["Boiler Room", Rect2(0, 58, 14, 14), [["N", 0.6, "door"], ["E", 0.6, "hidden"]], false],
		["General Storage", Rect2(14, 0, 24, 16), [["S", 0.5, "arch"]], false],
		["Archival Storage", Rect2(41, 2, 11, 11), [["W", 0.5, "door"]], false],
		["Textile Storage", Rect2(41, 13, 11, 11), [["W", 0.5, "door"]], false],
		["Trade Goods", Rect2(41, 24, 11, 10), [["W", 0.5, "door"]], false],
		["Maintenance Workshop", Rect2(41, 42, 11, 8), [["W", 0.5, "door"]], false],
		["Utility Room", Rect2(41, 50, 11, 8), [["W", 0.5, "door"]], false],
		["Heat Transfer", Rect2(38, 58, 14, 14), [["N", 0.4, "door"]], false],
		["Smuggler's Store", Rect2(14, 60, 24, 12), [["E", 0.6, "hidden"]], true],
	]

static func _first() -> Array:
	return [
		["Public Waiting Area", Rect2(0, 0, 13, 13), [["S", 0.6, "arch"], ["E", 0.5, "door"]], false],
		["Grand Audience Chamber", Rect2(16, 0, 20, 14), [["S", 0.5, "arch"], ["W", 0.7, "door"], ["E", 0.7, "door"]], false],
		["Visa and Passport", Rect2(39, 0, 13, 13), [["S", 0.4, "door"], ["W", 0.5, "door"]], false],
		["Visa and Consular", Rect2(0, 13, 11, 15), [["E", 0.5, "door"]], false],
		["Side Office W", Rect2(0, 28, 11, 6), [["E", 0.5, "door"]], false],
		["Restrooms W", Rect2(0, 42, 11, 7), [["E", 0.5, "door"]], false],
		["Security and Screening", Rect2(0, 49, 11, 11), [["E", 0.5, "door"], ["S", 0.5, "hidden"]], false],
		["Citizen Services", Rect2(41, 13, 11, 15), [["W", 0.5, "door"]], false],
		["Side Office E", Rect2(41, 28, 11, 6), [["W", 0.5, "door"]], false],
		["Restrooms E", Rect2(41, 42, 11, 7), [["W", 0.5, "door"]], false],
		["Protocol Office", Rect2(41, 49, 11, 11), [["W", 0.5, "door"], ["S", 0.5, "hidden"]], false],
		["Reception Hall", Rect2(17, 49, 18, 15), [["N", 0.25, "arch"], ["N", 0.75, "arch"], ["W", 0.35, "arch"], ["E", 0.35, "arch"]], false],
		["Grand Entrance", Rect2(19, 64, 14, 8), [["N", 0.5, "arch"]], false],
		["Hidden Archive", Rect2(0, 60, 17, 12), [], true],
		["Interrogation Chamber", Rect2(35, 60, 17, 12), [], true],
	]

static func _second() -> Array:
	return [
		["The Hidden Study", Rect2(0, 0, 12, 13), [], true],
		["Deputy Ambassador", Rect2(12, 0, 7, 13), [["S", 0.5, "door"], ["W", 0.7, "hidden"]], false],
		["Ambassador's Office", Rect2(19, 0, 16, 14), [["S", 0.5, "arch"]], false],
		["Private Meeting Room", Rect2(35, 0, 6, 13), [["S", 0.5, "door"], ["E", 0.7, "hidden"]], false],
		["Cipher Room", Rect2(41, 0, 11, 13), [], true],
		["Political Affairs W", Rect2(0, 13, 11, 11), [["E", 0.5, "door"]], false],
		["Economic Affairs W", Rect2(0, 24, 11, 10), [["E", 0.5, "door"]], false],
		["Legal Affairs", Rect2(0, 49, 13, 23), [["E", 0.25, "door"]], false],
		["Political Affairs E", Rect2(41, 13, 11, 11), [["W", 0.5, "door"]], false],
		["Economic Affairs E", Rect2(41, 24, 11, 10), [["W", 0.5, "door"]], false],
		["Archives and Records", Rect2(38, 49, 14, 23), [["W", 0.25, "door"]], false],
		["Conference Room", Rect2(15, 52, 21, 18), [["N", 0.5, "arch"]], false],
	]

static func _third() -> Array:
	return [
		["Staff Lounge", Rect2(0, 0, 14, 13), [["S", 0.6, "arch"]], false],
		["Dining Hall", Rect2(14, 0, 24, 14), [["S", 0.5, "arch"]], false],
		["Observation Niche", Rect2(41, 0, 11, 11), [["S", 0.5, "hidden"]], true],
		["Resident Suite A", Rect2(0, 13, 11, 10), [["E", 0.5, "door"]], false],
		["Resident Suite B", Rect2(0, 23, 11, 11), [["E", 0.5, "door"]], false],
		["Kitchen and Service", Rect2(41, 13, 11, 21), [["W", 0.5, "door"]], false],
		["Medical Room", Rect2(0, 49, 11, 11), [["E", 0.5, "door"]], false],
		["Storage and Supplies", Rect2(41, 49, 11, 11), [["W", 0.5, "door"]], false],
		["Residence Suite", Rect2(13, 47, 26, 15), [["N", 0.3, "door"], ["N", 0.7, "door"], ["S", 0.5, "hidden"]], false],
		["Treasure Vault", Rect2(16, 62, 24, 10), [], true],
	]

## Crawlways tucked under a floor: [level, u_from, u_to, v]. A hatch and ladder sit at each end.
const CRAWLWAYS := [
	[1, 14.9, 37.1, 69.4],   # Hidden Archive <-> Interrogation
	[2, 10.4, 43.0, 2.0],    # Hidden Study <-> Cipher Room
]
## Straight ladders: [u, v, from height, to height, width of hatch in the upper floor]
const LADDERS := [
	[15.0, 61.5, -4.5, 0.0],  # Smuggler's Store -> Hidden Archive
	[39.0, 68.0, 4.5, 9.0],   # Archives -> Treasure Vault
	[49.5, 2.0, 9.0, 13.5],   # Observation Niche -> Roof
]

## Ventilation: one loop of ducts under each floor, with a grate in every room it passes.
## The loop is the outer rectangle in plan (u, v); every run is VENT_W wide.
const VENT_LOOP := Rect2(8.4, 6.0, 35.2, 53.6)
const VENT_W := 1.2

## Wall vents: a low grille in the wall two rooms share, which you crawl through.
## [level, room, neighbouring room, metres along the shared wall from its start]
const WALL_VENTS := [
	[0, "Cold Storage", "Food Storage", 1.5],
	[0, "Food Storage", "Supply Storage", 5.0],
	[0, "Fuel and Oil Store", "Boiler Room", 2.0],
	[0, "Textile Storage", "Trade Goods", 1.5],
	[0, "Maintenance Workshop", "Utility Room", 5.0],
	[1, "Public Waiting Area", "Visa and Consular", 2.0],
	[1, "Visa and Consular", "Side Office W", 5.0],
	[1, "Restrooms W", "Security and Screening", 2.0],
	[1, "Citizen Services", "Side Office E", 4.0],
	[1, "Restrooms E", "Protocol Office", 6.0],
	[2, "Deputy Ambassador", "Ambassador's Office", 8.5],
	[2, "Ambassador's Office", "Private Meeting Room", 2.5],
	[2, "Political Affairs W", "Economic Affairs W", 2.0],
	[2, "Political Affairs E", "Economic Affairs E", 5.0],
	[3, "Staff Lounge", "Dining Hall", 2.5],
	[3, "Staff Lounge", "Resident Suite A", 2.0],
	[3, "Resident Suite A", "Resident Suite B", 5.0],
]
const WALL_VENT_W := 1.0
const WALL_VENT_H := 0.95
