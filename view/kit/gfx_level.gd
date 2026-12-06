@tool
class_name GfxLevel
extends RefCounted

const DEFAULTS := {"fx": 1, "lang": "ru", "daynight": true, "colorblind": 0}


static func value(key: String) -> Variant:
	if Engine.is_editor_hint():
		return DEFAULTS.get(key, null)
	return Global.gfx.get(key, DEFAULTS.get(key, null))


static func q() -> int:
	return clampi(int(value("fx")), 0, 2)


static func pick(low: Variant, mid: Variant, high: Variant) -> Variant:
	return [low, mid, high][q()]
