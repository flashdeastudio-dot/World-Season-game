@tool
class_name Palette
extends RefCounted

const PEOPLE := [Color("ff7eb6"), Color("ffcf3f"), Color("ff7a2f"), Color("5fb0ff")]
const INK_SEASON := [Color("ff9cc8"), Color("ffd86b"), Color("ff9a5c"), Color("8cc6ff")]
const DEEP_SEASON := [Color("6e2348"), Color("6b5208"), Color("6e2d0e"), Color("1d3f6b")]
const VOID := Color("a65cff")
const INK_VOID := Color("c99bff")

const PAPER := Color("1a2038")
const PAPER_DARK := Color("252d4d")
const PANEL_EDGE := Color("39436e")
const INK := Color("eef1fb")
const INK_SOFT := Color("a3adcc")
const RULE := Color("5a6693")
const SHADOW := Color(0.0, 0.0, 0.03, 0.55)
const OUTLINE := Color(0.06, 0.05, 0.10)
const GOLD := Color("ffd25e")
const DANGER := Color("ff6b6b")
const GOOD := Color("7ee08a")
const FAITH := Color("ffb35c")
const BUBBLE := {
	"gold": Color("ffd25e"),
	"wood": Color("b98a4e"),
	"stone": Color("9fb0d8"),
	"faith": Color("ffb35c"),
	"build": Color("7ee08a"),
}

const TREE := {
	"spring": [Color("3f8f3a"), Color("5fb34a"), Color("ff9fd0"), Color("ffd1ea")],
	"summer": [Color("8fa52a"), Color("c7c23a"), Color("e9d35a"), Color("6d7f1f")],
	"autumn": [Color("c0521a"), Color("ec8a2a"), Color("f4b13d"), Color("8f3412")],
	"winter": [Color("2f5a52"), Color("41736a"), Color("f2f7ff"), Color("c9dcef")],
	"void": [Color("2a1838"), Color("5b2a8c"), Color("c77dff"), Color("150b1f")],
}
const ROCK := [Color("5c5662"), Color("7d7784"), Color("9c97a3"), Color("f4f6ff")]
const RACES := [Color("6ee7b7"), Color("f472b6"), Color("a78bfa"), Color("fb923c"), Color("22d3ee"), Color("facc15")]
const ERA := [
	Color("7fb552"),
	Color("c9a35a"),
	Color("b8461f"),
	Color("7fd6ff"),
	Color("9fb8ff"),
	Color("c77dff"),
	Color("c7c5cf"),
	Color("e08a5a"),
	Color("6f8cff"),
	Color("ffe08a")
]
const CITY := [
	{
		"wall": [Color("f0dfc4"), Color("c98f73"), Color("e8eef2")],
		"roof": Color("c25a7e"),
		"ground": Color("9fbf6a"),
		"accent": Color("ffb7d5"),
		"tree": Color("ff9fd0"),
		"field": Color("7fb552"),
	},
	{
		"wall": [Color("e8c48a"), Color("d2a060"), Color("f2e6c8")],
		"roof": Color("d99a3a"),
		"ground": Color("d8b978"),
		"accent": Color("ffd25e"),
		"tree": Color("6d8f2a"),
		"field": Color("d9b24a"),
	},
	{
		"wall": [Color("8a5a3a"), Color("9a4a32"), Color("7a7f88")],
		"roof": Color("b8461f"),
		"ground": Color("8a7444"),
		"accent": Color("f0a030"),
		"tree": Color("ec8a2a"),
		"field": Color("b5652a"),
	},
	{
		"wall": [Color("dfe9f5"), Color("9fb4cc"), Color("cfe6ff")],
		"roof": Color("5b8fd6"),
		"ground": Color("eef4fb"),
		"accent": Color("a8e0ff"),
		"tree": Color("2f5a52"),
		"field": Color("aebfca"),
	},
]
const CITY_COMMON := {
	"road": [Color("b8a27a"), Color("8f8a80"), Color("4d5058")],
	"glass": Color("9fe3ff"),
	"lit": Color("ffe08a"),
	"dark": Color("2a2730"),
	"rubble": Color("6a6460"),
	"ember": Color("ff6a2a"),
	"smoke": Color("3a3a40"),
	"stone": Color("8f877a"),
	"stone_light": Color("b9b1a2"),
	"pad": Color("5b5e66"),
	"water": Color("3d7fbf"),
	"heal": Color("ff4d5e"),
}
const QUARRY := {
	"floor": Color("3b3740"),
	"face": Color("5c5662"),
	"bench": Color("847e8a"),
	"rim": Color("b0aab6"),
	"shadow": Color(0, 0, 0, 0.3),
	"block": Color("d6cfc0"),
	"dust": Color("a89a82"),
	"rope": Color("c8c0b0"),
	"worker": Color("e8c39e"),
	"vest": Color("e08a2a"),
}
const BRIDGE := {
	"wood": Color("8a6038"),
	"stone": Color("a09888"),
	"steel": Color("7d8794"),
	"rail": Color("3a2a1c"),
	"lamp": Color("ffe08a"),
	"sail": Color("efe6d0"),
	"hull": Color("2e3440"),
	"window": Color("9fe3ff"),
	"smoke": Color("4a4a52"),
	"foam": Color("e8f4ff"),
}
const STORM := {
	"hurricane": [Color("5d6472"), Color("8a919e"), Color("c3c8d1"), Color("f2f4f8"), Color("5a8a6a")],
	"typhoon": [Color("2c3340"), Color("4b5566"), Color("7a8699"), Color("c0c8d6"), Color("3d6a5a")],
	"cyclone": [Color("6a7480"), Color("98a2ad"), Color("cfd6de"), Color("ffffff"), Color("6a9a7a")],
	"rain": Color("a8c4ee"),
	"bolt": Color("f4f8ff"),
	"debris": [Color("7a5232"), Color("5a8a3a"), Color("9a6a42"), Color("b9b1a2")],
	"dust": Color("c9b48e"),
	"crack": Color("2a2220"),
	"wave": Color("2d6aa6"),
}
const BLAST := {
	"core": Color("fffbe8"),
	"flame": Color("ffd25e"),
	"fire": Color("ff8a2a"),
	"deep": Color("c2361a"),
	"smoke": Color("3a3436"),
	"ash": Color("6a625e"),
	"dirt": Color("6b4a2e"),
	"dust": Color("b59a72"),
	"rim": Color("8a7a66"),
	"bowl": Color("2e241e"),
	"magma": Color("ff5a1a"),
	"glass": Color("6fd0c8"),
	"char": Color("1e1a1c"),
	"spray": Color("e8f4ff"),
	"sea": Color("4f8fd0"),
	"void": Color("a65cff"),
	"void_core": Color("150b1f"),
	"fire_ramp": [Color("fffbe8"), Color("ffe98a"), Color("ffc23e"), Color("ff8a2a"), Color("e0501e"), Color("a8301a"), Color("4a2420")],
	"smoke_ramp": [Color("9a9298"), Color("6a6268"), Color("443e42"), Color("221e20")],
	"dust_ramp": [Color("e6d6b0"), Color("c4a878"), Color("9a7f58"), Color("5e4630")],
	"water_ramp": [Color("ffffff"), Color("d8ecff"), Color("9cc8f0"), Color("4f8fd0")],
	"void_ramp": [Color("f0d8ff"), Color("c99bff"), Color("a65cff"), Color("6a2aa8"), Color("2a1040"), Color("150b1f")],
	"magma_ramp": [Color("fff2b0"), Color("ffb03a"), Color("ff5a1a"), Color("b8301a"), Color("4a1a14")],
	"crater_ramp": [Color("b9a888"), Color("8a7a66"), Color("5a4a3a"), Color("2e241e")],
	"glass_ramp": [Color("bff4ee"), Color("6fd0c8"), Color("2f7f7a"), Color("1e1a1c")],
	"char_ramp": [Color("4a4044"), Color("332c30"), Color("221e20"), Color("141012")],
}
const SKY := {
	"fair": [Color("ffffff"), Color("e4ecf6"), Color("bccbdc"), Color("94a6bc")],
	"storm": [Color("a8b0bc"), Color("7c8696"), Color("586272"), Color("3c4452")],
	"rain": Color("b8d0f0"),
}
const SMOG := {
	"dry": Color("c8b080"),
	"crack": Color("6b5238"),
	"stain": Color("5e5848"),
	"oil": Color("1e1a22"),
	"dead": Color("8a7a52"),
	"slick": Color("3a3440"),
	"haze": Color("b8a88c"),
}
const BIOME_HOMES := {
	"desert": {"wall": Color("d9b77e"), "roof": Color("c9894a"), "post": Color("8a6038"), "leaf": Color("4f8a3a"), "block": Color("e2c48c")},
	"savanna": {"wall": Color("b8784a"), "roof": Color("d8b25a"), "post": Color("7a5232"), "leaf": Color("7a9a3a"), "block": Color("c9a070")},
	"jungle": {"wall": Color("9a7a4a"), "roof": Color("4f8a3a"), "post": Color("5a3a22"), "leaf": Color("3a7a2a"), "block": Color("8a9a6a")},
	"swamp": {"wall": Color("7a6a4a"), "roof": Color("a89a5a"), "post": Color("4a3a2a"), "leaf": Color("5a7a3a"), "block": Color("7a7a6a")},
	"north": {"wall": Color("7a5232"), "roof": Color("5a4a3e"), "post": Color("5a3a22"), "leaf": Color("2f5a3a"), "block": Color("9a948a")},
	"ice": {"wall": Color("e8f2ff"), "roof": Color("c9dcef"), "post": Color("8aa8c0"), "leaf": Color("a8c8e0"), "block": Color("d8e8f8")},
	"steppe": {"wall": Color("ece4d2"), "roof": Color("b8443a"), "post": Color("7a5232"), "leaf": Color("9a9a4a"), "block": Color("c9b48e")},
}
const ART := {
	"day": [Color("3d6fb6"), Color("6c9fd8"), Color("a8cdf0")],
	"dusk": [Color("3a2350"), Color("a8456a"), Color("f0a35c")],
	"night": [Color("05060f"), Color("0e1230"), Color("1b1f4a")],
	"void": [Color("0b0612"), Color("2a1040"), Color("5b2a8c")],
	"mars": [Color("6b2a1a"), Color("b5512e"), Color("e08a5a")],
	"earth": [Color("1d3f6b"), Color("3d7fbf"), Color("7ee08a")],
	"cloak": Color("2a2a3a"),
	"dirt": Color("5a3a1a"),
	"skin": Color("e8c39e"),
	"bark": Color("5a3a22"),
	"wood": Color("7a5232"),
	"wood_light": Color("9a6a42"),
	"pupil": Color("150b1f"),
	"stem": Color("8a6a5a"),
}
const SPACE := {
	"sky": [Color("04050d"), Color("080b1c"), Color("0e1230")],
	"nebula": [Color("1b1440"), Color("2c1a52"), Color("16305a")],
	"star": [Color("8f97c8"), Color("d8ddff"), Color("ffffff"), Color("ffe6a8")],
	"steel": [Color("3a3f4c"), Color("6c7384"), Color("b0b6c4"), Color("e4e8f2")],
	"solar": [Color("1a2f6b"), Color("2d4fa3"), Color("9fb8ff")],
	"lab": Color("7fd6ff"),
	"glass": Color(0.7, 0.85, 1.0, 0.55),
	"air": Color(0.35, 0.6, 1.0, 0.16),
	"moon": [Color("2b2a33"), Color("4a4954"), Color("6f6d7a"), Color("9a98a5"), Color("c7c5cf")],
	"ice": Color("a8f0ff"),
	"helium": Color("e0b45a"),
	"dark": Color("3d2a5c"),
	"crystal": Color("c77dff"),
}

static var _fonts := {}


static func font(name: String) -> Font:
	if not _fonts.has(name):
		var path := "res://fonts/%s.ttf" % name
		var f: Font = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
		_fonts[name] = f
	return _fonts[name]


static func serif() -> Font:
	return font("PTSans-Bold")


static func sans() -> Font:
	return font("PTSans-Regular")


static func sans_bold() -> Font:
	return font("PTSans-Bold")
