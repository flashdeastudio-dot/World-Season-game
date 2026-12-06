#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/vector2i.hpp>

namespace godot {

class GridNative : public RefCounted {
	GDCLASS(GridNative, RefCounted)

protected:
	static void _bind_methods();

public:
	static PackedByteArray walk_mask(const PackedByteArray &terrain, const PackedByteArray &season, const PackedByteArray &biome, const PackedFloat32Array &height, const PackedInt32Array &bridges, bool winter_part, int w, int h, const PackedInt32Array &codes, double ice_height);
	static PackedInt32Array grid_path(const PackedByteArray &open, int w, int h, int start, int goal, const PackedInt32Array &targets, int max_depth, int limit);
	static PackedInt32Array label_land(const PackedByteArray &terrain, const PackedInt32Array &bridges, int w, int h, int land);
	static PackedInt32Array road_search(const PackedByteArray &terrain, const PackedFloat32Array &height, const PackedInt32Array &bridges, int w, int h, Vector2i a, Vector2i b, int margin, const PackedInt32Array &codes, double slope, int mountain_cost);
};

}
