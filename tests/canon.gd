class_name Canon
extends RefCounted


static func hash_of(v: Variant) -> String:
	return var_to_bytes(of(v)).hex_encode().sha256_text()


static func of(v: Variant) -> Variant:
	if v is Object and v.has_method("to_dict"):
		v = v.to_dict()
	if v is Dictionary:
		var d := _norm(v)
		var ks: Array = d.keys()
		ks.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x) < str(y))
		var out := []
		for k in ks:
			out.append([str(k), of(d[k])])
		return out
	if v is Array:
		var arr := []
		for x in v:
			arr.append(of(x))
		return arr
	return v


static func _norm(d: Dictionary) -> Dictionary:
	var out := d.duplicate()
	if out.has("pop") and out.has("cd") and out.has("b"):
		if float(out.get("dmg", 0.0)) == 0.0:
			out.erase("dmg")
		if String(out.get("focus", "")) == "":
			out.erase("focus")
		if float(out.get("qs", 1.0)) == 1.0:
			out.erase("qs")
		if not out.has("mood"):
			out.erase("mood_until")
	if out.has("size") and out.has("frozen") and out.has("target"):
		if int(out.get("fight", 0)) == 0:
			out.erase("fight")
		if not bool(out.get("ctrl", false)):
			out.erase("ctrl")
	return out
