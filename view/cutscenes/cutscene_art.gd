@tool
class_name CutsceneArt
extends RefCounted

const W := 160
const H := 90


static func smooth(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func sky(a: EventArt.Art, cols: Array, top: int, bottom: int) -> void:
	var last := cols.size() - 1
	for y in range(top, bottom):
		var f := float(y - top) / maxf(1.0, bottom - top) * last
		var bands: Array[int] = []
		for p in 4:
			bands.append(clampi(int(f + EventArt.dith(p, y) - 0.5), 0, last))
		var base := bands[0]
		var best := 0
		for p in 4:
			if bands.count(bands[p]) > best:
				best = bands.count(bands[p])
				base = bands[p]
		a.rect(0, y, W, 1, cols[base])
		for p in 4:
			if bands[p] != base:
				for x in range(p, W, 4):
					a.rect(x, y, 1, 1, cols[bands[p]])


static func stars(a: EventArt.Art, t: float, count: int, bottom: int) -> void:
	for k in count:
		var x := (k * 61 + 7) % W
		var y := (k * 37 + 3) % bottom
		var tw := sin(t * (1.0 + (k % 5) * 0.4) + k) > -0.2
		a.rect(x, y, 1, 1, Color(1, 1, 1, 0.9 if tw else 0.3))


static func ridge(a: EventArt.Art, base: int, amp: float, freq: float, offset: float, col: Color) -> void:
	for x in W:
		var h := base - (sin((x + offset) * freq) * 0.6 + sin((x + offset) * freq * 2.3 + 1.0) * 0.4) * amp
		a.rect(x, h, 1, H - h, col)
		if amp > 10.0 and sin((x + offset) * freq) > 0.75:
			a.rect(x, h, 1, 2, Palette.ROCK[3])


static func houses(a: EventArt.Art, x0: int, ground: int, count: int, season: int, t: float) -> void:
	var style: Dictionary = Palette.CITY[season]
	for k in count:
		var x := x0 + k * 9
		var h := 6 + (k * 7) % 5
		a.rect(x, ground - h, 7, h, style["wall"][0])
		a.rect(x - 1, ground - h - 2, 9, 2, style["roof"])
		var lit := int(t * 2.0 + k) % 4 != 0
		a.rect(x + 2, ground - h + 2, 1, 1, Palette.CITY_COMMON["lit"] if lit else Palette.CITY_COMMON["dark"])
		a.rect(x + 4, ground - h + 2, 1, 1, Palette.CITY_COMMON["lit"])


static func confetti(a: EventArt.Art, t: float) -> void:
	for k in 50:
		var fall := fmod(t * (8.0 + k % 5) + k * 7.0, float(H))
		var x := (k * 29) % W + sin(t * 2.0 + k) * 3.0
		a.rect(x, fall, 1, 1 + k % 2, Palette.PEOPLE[k % 4])
