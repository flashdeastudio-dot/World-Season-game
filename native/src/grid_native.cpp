#include "grid_native.h"

#include <godot_cpp/core/class_db.hpp>

#include <cmath>
#include <vector>

using namespace godot;

void GridNative::_bind_methods() {
	ClassDB::bind_static_method("GridNative", D_METHOD("walk_mask", "terrain", "season", "biome", "height", "bridges", "winter_part", "w", "h", "codes", "ice_height"), &GridNative::walk_mask);
	ClassDB::bind_static_method("GridNative", D_METHOD("grid_path", "open", "w", "h", "start", "goal", "targets", "max_depth", "limit"), &GridNative::grid_path);
	ClassDB::bind_static_method("GridNative", D_METHOD("label_land", "terrain", "bridges", "w", "h", "land"), &GridNative::label_land);
	ClassDB::bind_static_method("GridNative", D_METHOD("road_search", "terrain", "height", "bridges", "w", "h", "a", "b", "margin", "codes", "slope", "mountain_cost"), &GridNative::road_search);
}

PackedByteArray GridNative::walk_mask(const PackedByteArray &terrain, const PackedByteArray &season, const PackedByteArray &biome, const PackedFloat32Array &height, const PackedInt32Array &bridges, bool winter_part, int w, int h, const PackedInt32Array &codes, double ice_height) {
	const int n = w * h;
	const int water = codes[0];
	const int void_s = codes[1];
	const int winter = codes[2];
	const int cold_sea = codes[3];
	PackedByteArray out;
	out.resize(n);
	if (terrain.size() < n || season.size() < n || height.size() < n) {
		out.fill(0);
		return out;
	}
	std::vector<uint8_t> bridge(n, 0);
	for (int k = 0; k < bridges.size(); k++) {
		const int i = bridges[k];
		if (i >= 0 && i < n) {
			bridge[i] = 1;
		}
	}
	const uint8_t *ter = terrain.ptr();
	const uint8_t *sea = season.ptr();
	const float *hgt = height.ptr();
	const bool has_biome = biome.size() == n;
	const uint8_t *bio = has_biome ? biome.ptr() : nullptr;
	uint8_t *o = out.ptrw();
	auto dry = [&](int x, int y) -> bool {
		return x >= 0 && y >= 0 && x < w && y < h && ter[y * w + x] != water;
	};
	for (int i = 0; i < n; i++) {
		if (sea[i] == void_s) {
			o[i] = 0;
			continue;
		}
		if (ter[i] != water) {
			o[i] = 1;
			continue;
		}
		bool frozen = sea[i] == winter;
		if (!frozen && winter_part) {
			const int b = has_biome ? bio[i] : -1;
			frozen = b == cold_sea && (double)hgt[i] > ice_height;
		}
		if (frozen || bridge[i]) {
			o[i] = 1;
			continue;
		}
		const int x = i % w;
		const int y = i / w;
		o[i] = ((dry(x - 1, y) && dry(x + 1, y)) || (dry(x, y - 1) && dry(x, y + 1))) ? 1 : 0;
	}
	return out;
}

PackedInt32Array GridNative::grid_path(const PackedByteArray &open, int w, int h, int start, int goal, const PackedInt32Array &targets, int max_depth, int limit) {
	const int n = w * h;
	PackedInt32Array out;
	if (open.size() < n || start < 0 || start >= n) {
		return out;
	}
	std::vector<int32_t> came(n, -1);
	std::vector<int32_t> depth(n, 0);
	std::vector<int32_t> queue(n, 0);
	std::vector<uint8_t> wanted;
	if (goal < 0) {
		wanted.assign(n, 0);
		for (int k = 0; k < targets.size(); k++) {
			const int t = targets[k];
			if (t >= 0 && t < n) {
				wanted[t] = 1;
			}
		}
	}
	const uint8_t *ok = open.ptr();
	const int last = n - w;
	const int step[4] = { -1, 1, -w, w };
	came[start] = start;
	queue[0] = start;
	int tail = 1;
	int head = 0;
	int found = -1;
	while (head < tail && head < limit) {
		const int i = queue[head];
		head++;
		if (i != start && (goal >= 0 ? i == goal : wanted[i] != 0)) {
			found = i;
			break;
		}
		if (max_depth > 0 && depth[i] >= max_depth) {
			continue;
		}
		const int x = i % w;
		for (int k = 0; k < 4; k++) {
			if ((k == 0 && x == 0) || (k == 1 && x == w - 1) || (k == 2 && i < w) || (k == 3 && i >= last)) {
				continue;
			}
			const int j = i + step[k];
			if (came[j] < 0 && ok[j]) {
				came[j] = i;
				depth[j] = depth[i] + 1;
				queue[tail] = j;
				tail++;
			}
		}
	}
	if (found < 0) {
		return out;
	}
	std::vector<int32_t> back;
	for (int k = found; k != start; k = came[k]) {
		back.push_back(k);
	}
	out.resize((int64_t)back.size());
	int32_t *o = out.ptrw();
	for (size_t k = 0; k < back.size(); k++) {
		o[k] = back[back.size() - 1 - k];
	}
	return out;
}

PackedInt32Array GridNative::label_land(const PackedByteArray &terrain, const PackedInt32Array &bridges, int w, int h, int land) {
	const int n = w * h;
	PackedInt32Array out;
	out.resize(n);
	out.fill(-1);
	if (terrain.size() < n) {
		return out;
	}
	std::vector<uint8_t> open(n, 0);
	const uint8_t *ter = terrain.ptr();
	for (int i = 0; i < n; i++) {
		open[i] = ter[i] == land ? 1 : 0;
	}
	for (int k = 0; k < bridges.size(); k++) {
		const int i = bridges[k];
		if (i >= 0 && i < n) {
			open[i] = 1;
		}
	}
	int32_t *lab = out.ptrw();
	std::vector<int32_t> stack(n, 0);
	int mark = 0;
	for (int i = 0; i < n; i++) {
		if (lab[i] >= 0 || !open[i]) {
			continue;
		}
		lab[i] = mark;
		stack[0] = i;
		int top = 1;
		while (top > 0) {
			top--;
			const int cur = stack[top];
			const int x = cur % w;
			const bool left = x > 0;
			const bool right = x < w - 1;
			const bool up = cur >= w;
			const bool down = cur < n - w;
			const int around[8] = {
				left ? cur - 1 : -1,
				right ? cur + 1 : -1,
				up ? cur - w : -1,
				down ? cur + w : -1,
				up && left ? cur - w - 1 : -1,
				up && right ? cur - w + 1 : -1,
				down && left ? cur + w - 1 : -1,
				down && right ? cur + w + 1 : -1,
			};
			for (int k = 0; k < 8; k++) {
				const int j = around[k];
				if (j >= 0 && lab[j] < 0 && open[j]) {
					lab[j] = mark;
					stack[top] = j;
					top++;
				}
			}
		}
		mark++;
	}
	return out;
}

static void heap_swap(std::vector<int32_t> &heap, int i, int j) {
	const int32_t k0 = heap[i * 2];
	const int32_t v0 = heap[i * 2 + 1];
	heap[i * 2] = heap[j * 2];
	heap[i * 2 + 1] = heap[j * 2 + 1];
	heap[j * 2] = k0;
	heap[j * 2 + 1] = v0;
}

static void heap_push(std::vector<int32_t> &heap, int32_t key, int32_t value) {
	heap.push_back(key);
	heap.push_back(value);
	int k = (int)heap.size() / 2 - 1;
	while (k > 0) {
		const int up = (k - 1) / 2;
		if (heap[up * 2] <= heap[k * 2]) {
			break;
		}
		heap_swap(heap, k, up);
		k = up;
	}
}

static void heap_pop(std::vector<int32_t> &heap, int32_t &key, int32_t &value) {
	key = heap[0];
	value = heap[1];
	const int last = (int)heap.size() / 2 - 1;
	heap_swap(heap, 0, last);
	heap.resize(last * 2);
	int k = 0;
	const int size = last;
	while (true) {
		const int l = k * 2 + 1;
		const int r = l + 1;
		int best = k;
		if (l < size && heap[l * 2] < heap[best * 2]) {
			best = l;
		}
		if (r < size && heap[r * 2] < heap[best * 2]) {
			best = r;
		}
		if (best == k) {
			break;
		}
		heap_swap(heap, k, best);
		k = best;
	}
}

PackedInt32Array GridNative::road_search(const PackedByteArray &terrain, const PackedFloat32Array &height, const PackedInt32Array &bridges, int w, int h, Vector2i a, Vector2i b, int margin, const PackedInt32Array &codes, double slope, int mountain_cost) {
	PackedInt32Array out;
	const int n_all = w * h;
	if (terrain.size() < n_all || height.size() < n_all) {
		return out;
	}
	const int land = codes[0];
	const int mountain = codes[1];
	std::vector<uint8_t> bridge(n_all, 0);
	for (int k = 0; k < bridges.size(); k++) {
		const int i = bridges[k];
		if (i >= 0 && i < n_all) {
			bridge[i] = 1;
		}
	}
	const uint8_t *ter = terrain.ptr();
	const float *hgt = height.ptr();
	auto clampi = [](int v, int lo, int hi) { return v < lo ? lo : (v > hi ? hi : v); };
	const int lox = clampi((a.x < b.x ? a.x : b.x) - margin, 0, w - 1);
	const int loy = clampi((a.y < b.y ? a.y : b.y) - margin, 0, h - 1);
	const int hix = clampi((a.x > b.x ? a.x : b.x) + margin, 0, w - 1);
	const int hiy = clampi((a.y > b.y ? a.y : b.y) + margin, 0, h - 1);
	const int bw = hix - lox + 1;
	const int n = bw * (hiy - loy + 1);
	std::vector<int32_t> came(n, -1);
	std::vector<int32_t> cost(n, 1 << 30);
	const int start = (a.y - loy) * bw + (a.x - lox);
	const int goal = (b.y - loy) * bw + (b.x - lox);
	if (start < 0 || start >= n || goal < 0 || goal >= n) {
		return out;
	}
	came[start] = start;
	cost[start] = 0;
	std::vector<int32_t> heap = { 0, start };
	const int steps[8][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } };
	while (!heap.empty()) {
		int32_t key = 0;
		int32_t cur = 0;
		heap_pop(heap, key, cur);
		if (key > cost[cur]) {
			continue;
		}
		if (cur == goal) {
			break;
		}
		const int cx = cur % bw;
		const int cy = cur / bw;
		const double hc = (double)hgt[(cy + loy) * w + (cx + lox)];
		for (int s = 0; s < 8; s++) {
			const int dx = steps[s][0];
			const int dy = steps[s][1];
			const int nx = cx + dx;
			const int ny = cy + dy;
			if (nx < 0 || ny < 0 || nx >= bw || ny > hiy - loy) {
				continue;
			}
			const int j = ny * bw + nx;
			const int wi = (ny + loy) * w + (nx + lox);
			if (j != goal && !(ter[wi] == land || bridge[wi])) {
				continue;
			}
			int step = (dx != 0 && dy != 0 ? 14 : 10) + (int)(std::fabs((double)hgt[wi] - hc) * slope);
			if (ter[wi] == mountain) {
				step += mountain_cost;
			}
			const int total = cost[cur] + step;
			if (total < cost[j]) {
				cost[j] = total;
				came[j] = cur;
				heap_push(heap, total, j);
			}
		}
	}
	if (came[goal] < 0) {
		return out;
	}
	std::vector<int32_t> back;
	for (int at = goal; at != start; at = came[at]) {
		back.push_back((at / bw + loy) * w + (at % bw + lox));
	}
	back.push_back(a.y * w + a.x);
	out.resize((int64_t)back.size());
	int32_t *o = out.ptrw();
	for (size_t k = 0; k < back.size(); k++) {
		o[k] = back[back.size() - 1 - k];
	}
	return out;
}
