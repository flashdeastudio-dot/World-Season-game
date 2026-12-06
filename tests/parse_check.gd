extends Node

const DIRS := ["res://sim", "res://view", "res://scenes", "res://tests", "res://globals"]

var failures := 0
var checked := 0


func _ready() -> void:
	for dir in DIRS:
		_check_dir(dir)
	var scene := load("res://scenes/main.tscn") as PackedScene
	if scene == null or not scene.can_instantiate():
		failures += 1
		print("PARSE_FAIL res://scenes/main.tscn")
	print("PARSE_CHECK %s checked=%d" % ["FAIL" if failures > 0 else "OK", checked])
	get_tree().quit(1 if failures > 0 else 0)


func _check_dir(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_check_dir(dir + "/" + sub)
	for file in DirAccess.get_files_at(dir):
		var path: String = dir + "/" + file
		if file.ends_with(".gd"):
			checked += 1
			var script := load(path) as Script
			if script == null or not script.can_instantiate():
				failures += 1
				print("PARSE_FAIL %s" % path)
		elif file.ends_with(".gdshader"):
			checked += 1
			var shader := load(path) as Shader
			if shader == null or shader.code.is_empty():
				failures += 1
				print("PARSE_FAIL %s" % path)
