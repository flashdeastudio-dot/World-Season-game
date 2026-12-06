@tool
class_name Native
extends RefCounted

const CLASS := "GridNative"

static var checked := false
static var ready := false


static func on() -> bool:
	if not checked:
		checked = true
		ready = ClassDB.class_exists(CLASS) and OS.get_environment("NO_NATIVE") == ""
	return ready


static func run(method: String, args: Array) -> Variant:
	return ClassDB.class_call_static.callv([CLASS, method] + args)


static func keys(d: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k: int in d:
		out.append(k)
	return out
