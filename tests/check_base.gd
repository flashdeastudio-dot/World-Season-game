class_name CheckBase
extends RefCounted

var fc: Node


func _init(owner: Node) -> void:
	fc = owner


func check(ok: bool, what: String) -> void:
	fc.call("check", ok, what)


func fresh() -> World:
	return fc.call("fresh")
