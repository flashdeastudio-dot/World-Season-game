@tool
class_name Balance
extends RefCounted

const CLOUD_VOID_RESIST := 1.6

const ABILITY_RADIUS := 10.0
const ABILITY_REACH := 18.0
const ABILITY_COOLDOWN := 80
const COMBO_WINDOW := 30
const COMBO_DIST := 14.0
const SEAL_RADIUS := 8.0
const SEAL_TTL := 320

const ERA_NAMES := ["Племена", "Королевства", "Индустрия", "Авиация", "Космос", "Орбита", "Луна", "Марс", "Галактика", "Вечность"]
const ERA_POP_CAP := [100.0, 220.0, 400.0, 650.0, 900.0, 1100.0, 1300.0, 1500.0, 1750.0, 2000.0]
const LEVEL_POP := [0.0, 60.0, 150.0, 350.0, 700.0]
const MAX_SETTLEMENTS := 24
const CLAIM_CITY_COST := 60.0
const BUBBLE_GOLD := 12.0
const BUBBLE_WOOD := 15.0
const BUBBLE_STONE := 8.0
const BUBBLE_FAITH := 6.0
const TECH_RATE := 0.016
const FIRST_RESEARCH_CHOICE := 120
const GROWTH_OWN := 0.005
const GROWTH_FOREIGN := 0.001
const VOID_STARVE := 4.0

const HAPPY_BASE := 50.0
const HAPPY_WAR := 10.0
const HAPPY_VOID_FEAR := 20.0
const HAPPY_POLLUTION := 8.0
const HAPPY_UNREST := 25.0
const HAPPY_PROTEST := 12.0
const HAPPY_GOLDEN := 80.0

const TENSION_PER_CONTACT := 0.03
const TENSION_DECAY := 0.01
const WAR_MAX_DAYS := 450
const TRUCE_ON := 0.28
const TRUCE_OFF := 0.16

const ARMY_SPEED := 0.7
const PLANE_SPEED := 1.8
const PLANE_COOLDOWN := 70
const AA_RANGE := 5.0
const AA_HIT := 0.10
const SHIP_COOLDOWN := 360
const ORBITAL_CORE_DMG := 50.0
const ORBITAL_PURGE_RADIUS := 6.0

const VOID_PRESSURE := 0.005
const VOID_GROWTH := 0.03
const VOID_EAT_BELOW := 0.45
const VOID_IMMUNE := 0.9
const VOID_POWER_DAYS := 4000.0
const CORE_HP := 3500.0
const CORE_REGEN := 1.0
const CORE_CLOUD_DMG := 0.5
const CORE_REACH := 12.0
const CORE_SIEGE := 5.0
const CREATURE_START_DAY := 1200
const CREATURE_EVERY := 70
const CREATURE_MAX := 8
const CREATURE_SPEED := 0.4
const RIFT_RADIUS := 3.5

const TEMPLE_RADIUS := 3.5
const TEMPLE_GAIN := 0.012
const POLLUTION_RADIUS := 2.5
const POLLUTION_DRAIN := 0.004
const SMOG_EVERY := 10
const ERA_SMOG := [0.0, 0.0, 10.0, 14.0, 12.0, 10.0, 6.0, 2.0, 0.0, 0.0]
const SMOG_DECAY := 4
const SMOG_FADE := 15
const SOIL_FADE := 10
const SMOG_FOREST := 8
const SMOG_QUARRY := 8
const SMOG_FALLOUT := 60.0
const SMOG_KILL := 170
const SMOG_PROBES := 80
const SMOG_HARM := 0.35
const SOIL_USE := 6
const SOIL_REST := 2
const SOIL_HARM := 0.35

const EVENT_MIN_GAP := 110
const EVENT_MAX_GAP := 190

const STORM_START_DAY := 450
const STORM_GAP_MIN := 140
const STORM_GAP_MAX := 260
const METEOR_START_DAY := 280
const METEOR_GAP_MIN := 180
const METEOR_GAP_MAX := 320
const METEOR_BIG := 4.0

const UNIT_KINDS := [
	["spear", "archer"],
	["sword", "archer", "knight"],
	["rifle", "cannon"],
	["infantry", "tank"],
	["mech", "hover"],
	["mech", "hover", "laser"],
	["laser", "hover", "drop"],
	["laser", "drop", "hover"],
	["laser", "drop", "hover"],
	["laser", "drop", "drone"],
]
const DAMAGE_REPAIR := 0.002
const QSHIELD_RECHARGE := 0.01
const DRONE_CHANCE := 0.3
const UNIT_NAMES := {
	"spear": "Копейщики",
	"archer": "Лучники",
	"sword": "Мечники",
	"knight": "Рыцари",
	"rifle": "Стрелки",
	"cannon": "Пушки",
	"infantry": "Пехота",
	"tank": "Танки",
	"mech": "Шагоходы",
	"laser": "Лазерная пехота",
	"drop": "Орбитальный десант",
	"hover": "Ховертанки",
	"druid": "Друиды Леса",
	"chariot": "Солнечные колесницы",
	"leaf_archer": "Лучники ветра",
	"frost_giant": "Ледяные великаны",
	"drone": "Рой дронов",
}
const UNIT_STATS := {
	"spear": [1.0, 1.0, 0.0],
	"archer": [1.0, 1.1, 0.2],
	"sword": [1.0, 1.2, 0.1],
	"knight": [1.7, 1.25, 0.0],
	"rifle": [1.1, 1.35, 0.2],
	"cannon": [0.6, 1.2, 0.8],
	"infantry": [1.15, 1.45, 0.3],
	"tank": [1.4, 1.7, 0.6],
	"mech": [1.2, 2.0, 0.7],
	"laser": [1.3, 2.4, 0.8],
	"drop": [2.4, 2.2, 0.6],
	"hover": [2.0, 1.8, 0.5],
	"druid": [1.0, 1.3, 0.2],
	"chariot": [1.9, 1.4, 0.1],
	"leaf_archer": [1.2, 1.4, 0.4],
	"frost_giant": [0.8, 1.9, 0.3],
	"drone": [2.6, 1.7, 0.7],
}
const UNIQUE_CHANCE := 0.35
const UNIQUE_ERA_VET := 0.15

const RELIEF_UPHILL := 2.6
const RELIEF_DOWNHILL := 0.6
const RELIEF_MIN := 0.35
const RELIEF_MAX := 1.3
const HIGH_GROUND_DEF := 0.6
const MOUNTAIN_SLOW := 0.35

const GOLD_RATE := 0.0022
const GOLD_GOLDEN := 1.25
const AUTO_BUILD_EVERY := 8
const BUILDINGS := {
	"farm": [0, 80.0, 3, 0],
	"walls": [0, 100.0, 3, 1],
	"temple": [1, 150.0, 2, 1],
	"workshop": [1, 160.0, 3, 1],
	"barracks": [1, 120.0, 2, 1],
	"aa": [3, 280.0, 2, 2],
	"airfield": [3, 360.0, 1, 2],
	"silo": [3, 600.0, 1, 2],
	"shield": [4, 520.0, 1, 2],
	"spaceport": [4, 800.0, 1, 2],
	"market": [1, 170.0, 3, 1],
	"hospital": [2, 260.0, 2, 1],
	"university": [2, 300.0, 2, 2],
	"dronehub": [4, 600.0, 2, 2],
	"qshield": [5, 1200.0, 1, 2],
	"dome": [5, 500.0, 3, 0],
	"he3_mine": [6, 900.0, 3, 0],
	"observatory": [6, 1100.0, 2, 1],
	"moon_gun": [6, 7000.0, 1, 2],
	"terraformer": [7, 2600.0, 3, 1],
	"mars_gun": [7, 11000.0, 1, 2],
	"sat_array": [5, 800.0, 3, 0],
	"orbital_shield": [5, 1600.0, 2, 1],
	"hangar_bay": [5, 2000.0, 3, 1],
}
const DOME_GROWTH := 0.35
const FARM_GROWTH := 0.25
const WALLS_DEF := 0.25
const WORKSHOP_TECH := 0.15
const BARRACKS_VET := 0.15
const TEMPLE_HAPPY := 3.0

const RECRUIT_SHARE := 0.4
const RECRUIT_COST := 20.0
const FIELD_RANGE := 1.6
const FIELD_DAMAGE := 0.05
const ENGAGE_RANGE := 4.0
const JOIN_REACH := 1.3
const ENGAGE_ODDS := 0.6
const RANGED_DAMAGE := 0.025
const POST_AHEAD := 3.0
const POST_NEIGHBOUR := 40.0
const POST_MIN_POP := 90.0
const POST_SHARE := 0.15
const RANGES := {"archer": 2.6, "leaf_archer": 3.0, "rifle": 2.6, "infantry": 2.8, "cannon": 4.5, "tank": 3.5, "mech": 4.0, "laser": 5.0, "drone": 4.5}
const FIELD_AA := ["infantry", "tank", "mech", "laser", "hover", "drone"]
const FIELD_AA_RANGE := 3.0

const NUKE_COST := 250.0
const NUKE_COOLDOWN := 240
const NUKE_RADIUS := 6.0
const NUKE_CORE_DMG := 700.0
const NUKE_GRIEF := 10.0
const NUKE_SPEED := 2.2
const NUKE_WINTER_DAYS := 100
const NUKE_WINTER_GROWTH := 0.65
const FALLOUT_TTL := 160
const FALLOUT_DRAIN := 0.9
const SHIELD_RANGE := 10.0
const SHIELD_HIT := 0.55
const AI_NUKE_CHANCE := 0.01

const REQUEST_GAP_MIN := 70
const REQUEST_GAP_MAX := 120
const REQUEST_DAYS := 60
const REQUEST_BLESSING := 15.0
const REQUEST_GOLD := 50.0
const REQUEST_GRIEF := 8.0

const HEART_REBORN_DAYS := 500
const HEART_CYCLE_GROWTH := 0.5
const REBIRTH_DAYS := 40
const REBIRTH_POP := 40.0

const BUILD_TECH := {
	"farm": "agriculture",
	"walls": "masonry",
	"temple": "faith",
	"workshop": "writing",
	"barracks": "bronze",
	"aa": "radar",
	"airfield": "flight",
	"silo": "nuclear",
	"shield": "shields",
	"spaceport": "spaceflight",
	"market": "pottery",
	"hospital": "medicine",
	"university": "printing",
	"dronehub": "drones",
	"qshield": "quantum",
	"dome": "orbital",
	"he3_mine": "helium3",
	"observatory": "moonbase",
	"moon_gun": "massdriver",
	"terraformer": "mars_terra",
	"mars_gun": "mars_colony",
	"sat_array": "orbital",
	"orbital_shield": "lasers",
	"hangar_bay": "lasers",
}
const BANKING_GOLD := 1.25
const COMPUTERS_SCIENCE := 1.25
const FUTURE_BONUS := 0.05
const LASER_CD := 60
const DRIVER_CD := 200
const LASER_CORE_DMG := 120.0
const DRIVER_CORE_DMG := 450.0
const ORBIT_DUEL_HIT := 0.3
const ORBIT_SHIELD_CUT := 0.3
const VOID_WAKE_DAY := 3000
const STOCK_BASE := 200.0
const STOCK_PER_CITY := 80.0
const WOOD_PER_CUT := 6.0
const WOOD_TRICKLE := 1.6
const STONE_PER_QUARRY := 0.6
const STONE_TRICKLE := 0.3
const WOOD_SHARE := 0.3
const STONE_SHARE := 0.15
const WOOD_PER_POP := 0.015
const NO_WOOD_GROWTH := 0.6
const GIANTS_FIRST := 1500
const GIANTS_GAP_MIN := 500
const GIANTS_GAP_MAX := 800
const GIANT_HP := 700.0
const GIANT_HP_ERA := 0.45
const GIANT_SPEED := 0.14
const GIANT_RAGE := 2
const GIANT_DAYS := 220
const GIANT_WALLS := 150.0
const GIANT_BOUNTY := 60.0
const INVASION_FIRST := 1500
const INVASION_GAP := 1800
const INVASION_ERA := 5
const CAMP_HP := 2400.0
const CAMP_SPAWN_DAYS := 45
const RAIDER_HP := 500.0
const RAIDER_SPEED := 0.35
const STAR_BONUS := 0.04
const PACT_BONUS := 0.03
const CARAVAN_GOLD := 1.4
const FIRE_SUMMER := 0.015
const FIRE_LIGHTNING := 0.008
const STAR_SYSTEMS := 56
const RACE_PACT_COST := 2500.0
const RACE_GROWTH := 1.5
const STAR_SPEED := 9.0
const CORE_DEFENSE := 900.0
const GUARD_DEFENSE := 160.0
const COLONY_DEFENSE := 40.0
const WARFLEET_POWER := 120.0
const ANOMALY_CHANCE := 0.25
const BOMBARD_HIT := 0.15
const DROP_SHIPS := 2
const FLEET_PER_HANGAR := 4
const FLEET_LASER_BONUS := 0.2
const FLEET_SHIELD_BONUS := 0.25
const FLEET_BATTLE_EVERY := 10
const FLEET_BUILD_DAYS := 40
const FLEET_LOSS := 0.3
const SHIP_COST := 400.0
const SHIP_UPKEEP := 4.0
const BLOCKADE_CUT := 0.5
const CONTEST_FIRST := 300
const CONTEST_GAP := 170
const CONTEST_DAYS := 100
const GLORY_WIN := 3.0
const GLORY_SECOND := 1.0
const GLORY_FIRST := 2.0
const GLORY_CAPTURE := 0.25
const GLORY_VICTORY := 5.0
const LEGEND_GLORY := 60.0
const ABSORB_SHARE := 0.3
const ABSORB_CITIES := 4
const FAITH_RATE := 0.25
const FAITH_CAP := 300.0
const ARMY_UPKEEP := 0.02
const MODULE_UPKEEP := 2.0
const BUILDING_UPKEEP := 0.08
const GOLD_STACK := 0.8
const GRANT_SHARE := 0.25
const GRANT_RATE := 0.3
const FESTIVAL_COST := 150.0
const FESTIVAL_BLESS := 15.0
const SAT_HAPPY := 3.0
const LUNA_EVENT_EVERY := 150
const LUNA_RUINS_EVERY := 40
const LUNA_FREEZE_DAYS := 40

const DEPOSIT_RANGE := 4.0
const DEPOSIT_GOLD := 6.0
const DEPOSIT_MIN_GAP := 7.0
const MISSING_IRON := 0.75
const MISSING_OIL := 0.8
const RESOURCE_ENVY := 0.06

const CHOICE_FIRST_DAY := 90
const CHOICE_GAP_MIN := 60
const CHOICE_GAP_MAX := 110

const FAITH_GOAL_DAYS := 300
const FAITH_HAPPY := 78.0
const DOMINATION_SHARE := 0.5
const VOID_WINS := 3

const PACT_DAYS := 300
const TRADE_GOLD := 8.0
const GIFT_GOLD := 100.0
const GIFT_OPINION := 15.0
const TRIBUTE_RATIO := 1.5
const TRIBUTE_SHARE := 0.3
const BETRAYAL := 30.0
const ALLY_OPINION := 40.0
const TRADE_OPINION := 0.0
const OFFER_GAP_MIN := 90
const OFFER_GAP_MAX := 150
const WONDER_WINS := 8

const CITY_GAP := 4
const MERGE_GAP := 3
const CITY_HALF := [1.5, 2.0, 2.8, 3.5, 4.3]
const MERGE_TOUCH := 0.8
const FOUND_TRIES := 6
const MERGE_EVERY := 10
const QUARRY_BASE := 2
const PIER_DAYS := 6
const PIER_WOOD := 20.0
const PIER_REACH := 1.6
const PIER_SEARCH := 45
const DETOUR_MULT := 2.2
const DETOUR_PLUS := 14
const PATH_LIMIT := 3500
const ROAD_SLOPE := 260.0
const ROAD_MOUNTAIN := 60
const FORD_SPEED := 0.45
const SWIM_SPEED := 0.18
const SWIM_LOSS := 0.01
const BRIDGE_EVERY := 48
const BRIDGE_MAX := 2
const BRIDGE_GAP := 8.0
const BRIDGE_DIST := 15.0
const BRIDGE_WOOD := 25.0
const BRIDGE_STONE := 20.0
const TRANSPORTS := {"ladya": [1.0, 0.0], "galleon": [1.25, 0.25], "steamer": [1.5, 0.45], "landing": [1.8, 0.6]}
const TRANSPORT_NAMES := {"ladya": "ладьи", "galleon": "галеоны", "steamer": "пароходы", "landing": "десантные корабли"}
const ESCORT_REACH := 4.5

const QUAKE_START_DAY := 700
const QUAKE_GAP_MIN := 260
const QUAKE_GAP_MAX := 520
const QUAKE_RADIUS := 7.0
const QUAKE_DAMAGE := 0.35
const TSUNAMI_SPEED := 0.9
const TSUNAMI_REACH := 26.0
const TSUNAMI_DAMAGE := 0.25
const SEA_EDGE := 0.18
const RUNUP := 0.26
const STORM_WRECK := 0.18
const STORM_BLOWDOWN := 0.05

const CORE_STARS := 20
const FORT_MAX := 3
const FORT_COST := 4000.0
const FORT_MULT := 0.35
const FORT_FLAT := 60.0
const GARRISON_PLANET := 14.0
const GARRISON_LIVABLE := 26.0
const GARRISON_RACE := 0.18
const GARRISON_MIN := 12.0
const PLANET_RISE := 0.12
const RISE_HIT := 0.5
const BOMB_RATE := 0.35
const TROOP_POWER := 0.8
const RACE_RALLY := 1.5
const CRATER_DAYS := 360
const FRONT_START_DAY := 20
const FRONT_GAP_MIN := 30
const FRONT_GAP_MAX := 80
const FRONT_MAX := 3
const FRONT_R_MIN := 26.0
const FRONT_R_MAX := 48.0
const FRONT_DAYS_MIN := 90
const FRONT_DAYS_MAX := 200
const FRONT_SPEED := 0.35
const FRONT_BOLT := 0.35
const FRONT_FIRE := 0.15
const FX_MERGE := ["boom", "bomb", "shell", "splash"]
const FX_JOIN := 3.5
const FX_STRIP := 12.0
const CRATER_MAX := 40
const BLASTS := {
	"impact": [1.0, 0.9, 0.7, 0.45, 0.6],
	"kinetic": [0.8, 0.9, 0.5, 0.3, 0.35],
	"nuke": [1.0, 1.0, 1.0, 0.0, 0.5],
	"bomb": [0.35, 0.5, 0.25, 0.12, 0.0],
	"shell": [0.0, 0.15, 0.08, 0.0, 0.0],
	"beam": [0.25, 0.6, 0.6, 0.1, 0.0],
}
