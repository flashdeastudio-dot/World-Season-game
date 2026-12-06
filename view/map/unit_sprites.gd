@tool
class_name UnitSprites
extends RefCounted

const WALK_A := ["..o.o..", ".o...o."]
const WALK_B := ["...o...", "...o..."]
const BODIES := {
	"spear": ["......m", ".....mm", "..hhh.w", "..ss..w", ".ccccsw", ".cccc.w", ".cccc.w", ".dddd.w"],
	"sword": ["......m", "..hhhm.", "..ssm..", ".cccs..", "WWccc..", "WWccc..", ".Wccc..", ".dddd.."],
	"archer": ["..hhh..", "..ss.b.", ".cccs.b", ".ccc..b", ".ccc..b", ".ccc.b.", ".ddd..."],
	"rifle": ["..hhh...", "..ss....", ".cccsMMM", ".ccc....", ".ccc....", ".ccc....", ".ddd...."],
	"infantry": ["..GGG...", ".GGGG...", "..ss....", ".GGGsMMM", ".GGG....", ".GGG....", ".ddd...."],
	"laser": ["..CCC....", "..ggg....", ".mmmsMMrr", ".mmm.....", ".mmm.....", ".MMM....."],
	"drop": ["..CCC....", "..ggg....", ".mmmsMMrr", "Mmmm.....", "Mmmm.....", ".MMM....."],
	"druid": [".l.l...", "..lll..", "..ss..w", ".GGGs.w", ".GGG..w", ".GGG..w", ".GGG..."],
	"leaf_archer": ["..lll..", "..ss.b.", ".GGGs.b", ".GGG..b", ".GGG..b", ".GGG.b.", ".ddd..."],
}
const BIG := {
	"knight":
	[
		[
			"....hh.......",
			"....ss...m...",
			"...cccc.m..HH",
			"...ccc.m..HHH",
			"..HHHHHHHHHH.",
			".HHHHHHHHHH..",
			"b.HHHHHHHH...",
			"..H.H...H.H..",
			".H...H.H...H.",
		],
		[
			"....hh.......",
			"....ss...m...",
			"...cccc.m..HH",
			"...ccc.m..HHH",
			"..HHHHHHHHHH.",
			".HHHHHHHHHH..",
			"b.HHHHHHHH...",
			"...HH....HH..",
			"...H.H..H.H..",
		],
	],
	"chariot":
	[
		[
			"...yy.........",
			"...ss.....HH..",
			"..cccc...HHHH.",
			".wwwwwwwHHHHHs",
			".wwwwww.HHHHH.",
			"..wyw...H.H.H.",
			"..yMy..H.....H",
		],
		[
			"...yy.........",
			"...ss.....HH..",
			"..cccc...HHHH.",
			".wwwwwwwHHHHHs",
			".wwwwww.HHHHH.",
			"..wyw....HH.H.",
			"..yMy...H.H...",
		],
	],
	"cannon": [["........MM", ".....MMMMM", "...wwMMM..", "..w.ww....", ".wbw......", "..w......."]],
	"tank":
	[
		[".....dddd.....", "....dccccMMMMM", "..dccccccc....", ".dcccccccccd..", "oMoMoMoMoMoMo.", ".ooooooooooo.."],
		[".....dddd.....", "....dccccMMMMM", "..dccccccc....", ".dcccccccccd..", "MoMoMoMoMoMoM.", ".ooooooooooo.."],
	],
	"hover":
	[
		[".....dddd.....", "....dccccMMMMM", "..dccccccc....", ".dcccccccccd..", "..gggggggggg..", "..............", "...g...g...g.."],
		[".....dddd.....", "....dccccMMMMM", "..dccccccc....", ".dcccccccccd..", "..gggggggggg..", "...g...g...g..", ".............."],
	],
	"mech":
	[
		["...mmm...", "...mgm...", ".ccccccMM", "Mccccc...", ".ccccc...", "..c.c....", ".mm..mm..", ".m....m.."],
		["...mmm...", "...mgm...", ".ccccccMM", "Mccccc...", ".ccccc...", "..c.c....", "..mm.mm..", "..m...m.."],
	],
	"drone": [["MM.....MM", ".MdcccdM.", "..cgggc..", "...ccc...", "....r...."], ["mm.....mm", ".MdcccdM.", "..cgggc..", "...ccc...", "....r...."]],
	"frost_giant":
	[
		["..CCC..m", ".CsssCm.", ".CsssCm.", "CCCCCs..", "CCCCC...", "CCCCC...", ".CC.CC..", ".C...C.."],
		["..CCC..m", ".CsssCm.", ".CsssCm.", "CCCCCs..", "CCCCC...", "CCCCC...", "..CCC...", "..C.C..."],
	],
}
const CARS := {
	"cart": [".wwwwww.......", "wWWWWWWw..HH..", "wwwwwwww.HHHH.", ".ww..ww..HHHHs", "oMo.oMo..H..H."],
	"wagon": ["..ttttt......", ".ttttttt..HH.", ".ttttttt.HHHH", ".wwwwwww.HHHs", ".oMo.oMo.H..H"],
	"truck": ["......cccc..", "ccccccc.gg..", "cCCCCCcccccc", "cccccccccccc", ".oMo....oMo."],
	"car": ["...ggg.....", ".ccccccC...", "cccccccccc.", ".eee..eee.."],
}


static func frame(kind: String, phase: float) -> Array:
	var walk := sin(phase) > 0.0
	if BODIES.has(kind):
		return BODIES[kind] + (WALK_A if walk else WALK_B)
	if BIG.has(kind):
		var frames: Array = BIG[kind]
		return frames[1 if walk and frames.size() > 1 else 0]
	return BODIES["spear"] + WALK_A


static func car(era: int) -> String:
	if era <= 1:
		return "cart"
	if era <= 3:
		return "wagon"
	return "truck" if era <= 5 else "car"
