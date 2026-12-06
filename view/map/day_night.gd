@tool
class_name DayNight
extends RefCounted

const YEARS := 5
const DEEP := 0.42


static func cycle() -> float:
	return Calendar.YEAR * YEARS * 2.0


static func phase(day: float) -> float:
	return fposmod(day, cycle()) / cycle()


static func darkness(day: float) -> float:
	return clampf(-sin(phase(day) * TAU) * 3.0, 0.0, 1.0) * DEEP


static func night(day: float) -> bool:
	return phase(day) >= 0.5


static func years_left(day: float) -> int:
	var half := cycle() * 0.5
	return maxi(1, ceili((half - fposmod(day, half)) / Calendar.YEAR))


static func label(day: float) -> String:
	return ("ночь, ещё %d г." if night(day) else "день, ещё %d г.") % years_left(day)


static func moon_angle(day: float) -> float:
	return phase(day) * TAU
