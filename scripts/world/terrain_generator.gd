class_name TerrainGenerator
extends RefCounted
## Yükseklik fonksiyonu, arazi parçaları ve yol renkleri.
## Aynı yükseklik fonksiyonu hem mesh hem de nesne yerleşimi için kullanılır.

const ISLAND_RADIUS := 58.0
const SPAWN_CENTER := Vector2(0.0, 27.0)
const SPAWN_HEIGHT := 3.3
const RUIN_CENTER := Vector2(20.0, -7.0)
const RUIN_HEIGHT := 5.4
const LAKE_CENTER := Vector2(-13.0, 7.0)
const LAKE_LEVEL := 3.8
const LAKE_RADIUS := 8.5
const WATERFALL_CENTER := Vector2(-13.0, -2.5)
const WATERFALL_TOP := 10.0

const PATH_MAIN: Array[Vector2] = [
	Vector2(0.0, 29.0), Vector2(4.0, 22.0), Vector2(9.0, 13.0),
	Vector2(14.0, 3.0), Vector2(20.0, -7.0),
]
const PATH_LAKE: Array[Vector2] = [
	Vector2(0.0, 27.0), Vector2(-6.0, 20.0), Vector2(-11.0, 13.0), Vector2(-13.0, 8.0),
]

var noise_a := FastNoiseLite.new()
var noise_b := FastNoiseLite.new()
var noise_detail := FastNoiseLite.new()
var forest_noise := FastNoiseLite.new()


func _init() -> void:
	noise_a.seed = 4242
	noise_a.frequency = 0.035
	noise_a.fractal_octaves = 3

	noise_b.seed = 777
	noise_b.frequency = 0.085
	noise_b.fractal_octaves = 2

	noise_detail.seed = 9012
	noise_detail.frequency = 1.4
	noise_detail.fractal_octaves = 1

	forest_noise.seed = 3131
	forest_noise.frequency = 0.042
	forest_noise.fractal_octaves = 2


func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var r := p.length()
	var falloff := 1.0 - smoothstep(0.48, 1.0, r / ISLAND_RADIUS)

	var base := -3.0 + falloff * 8.6
	var n1 := noise_a.get_noise_2d(x, z)
	var n2 := noise_b.get_noise_2d(x, z)
	var hills := (n1 * 0.5 + 0.5) * 7.4 * pow(falloff, 1.15) + n2 * 1.35 * falloff
	var h := base + hills

	# Adanın ana siluetini oluşturan geniş tepeler.
	h += 6.4 * _gauss(p, Vector2(-18.0, -21.0), 19.0)
	h += 4.2 * _gauss(p, Vector2(27.0, -17.0), 14.0)
	h += 3.0 * _gauss(p, Vector2(-32.0, 5.0), 15.0)
	h += 2.1 * _gauss(p, Vector2(5.0, 17.0), 17.0)

	# Göl çukuru (sığ: oyuncu içinde yürüyebilir).
	var lake_d := p.distance_to(LAKE_CENTER)
	if lake_d < 15.0:
		var t := 1.0 - smoothstep(LAKE_RADIUS * 0.45, LAKE_RADIUS * 1.75, lake_d)
		var bed := LAKE_LEVEL - 1.1
		if h > bed:
			h = lerpf(h, bed, t)

	# Şelalenin döküldüğü kaya bloğu.
	var fall_d := p.distance_to(WATERFALL_CENTER)
	if fall_d < 8.5:
		var t := 1.0 - smoothstep(3.4, 8.5, fall_d)
		h = lerpf(h, WATERFALL_TOP, t)

	# Antik kalıntıların düz platformu.
	var ruin_d := p.distance_to(RUIN_CENTER)
	if ruin_d < 14.0:
		var t := 1.0 - smoothstep(6.5, 14.0, ruin_d)
		h = lerpf(h, RUIN_HEIGHT, t)

	# Başlangıç açıklığı.
	var spawn_d := p.distance_to(SPAWN_CENTER)
	if spawn_d < 16.0:
		var t := 1.0 - smoothstep(6.0, 16.0, spawn_d)
		h = lerpf(h, SPAWN_HEIGHT, t)

	return h


func slope_at(x: float, z: float) -> float:
	var e := 0.7
	var dx := height_at(x + e, z) - height_at(x - e, z)
	var dz := height_at(x, z + e) - height_at(x, z - e)
	return sqrt(dx * dx + dz * dz) / (2.0 * e)


func path_factor(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := _polyline_distance(p, PATH_MAIN)
	d = minf(d, _polyline_distance(p, PATH_LAKE))
	return 1.0 - smoothstep(1.5, 3.1, d)


func is_near_landmarks(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var nearest := p.distance_to(SPAWN_CENTER) - 9.0
	nearest = minf(nearest, p.distance_to(LAKE_CENTER) - (LAKE_RADIUS + 2.0))
	nearest = minf(nearest, p.distance_to(RUIN_CENTER) - 11.0)
	nearest = minf(nearest, p.distance_to(WATERFALL_CENTER) - 9.5)
	return nearest


func build_chunk_mesh(rect: Rect2, cells: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step_x := rect.size.x / float(cells)
	var step_z := rect.size.y / float(cells)
	var heights: Array[PackedFloat32Array] = []
	for iz in cells + 1:
		var row := PackedFloat32Array()
		row.resize(cells + 1)
		for ix in cells + 1:
			row[ix] = height_at(rect.position.x + float(ix) * step_x, rect.position.y + float(iz) * step_z)
		heights.append(row)

	for iz in cells:
		for ix in cells:
			var x0 := rect.position.x + float(ix) * step_x
			var z0 := rect.position.y + float(iz) * step_z
			var x1 := x0 + step_x
			var z1 := z0 + step_z
			var p00 := Vector3(x0, heights[iz][ix], z0)
			var p10 := Vector3(x1, heights[iz][ix + 1], z0)
			var p01 := Vector3(x0, heights[iz + 1][ix], z1)
			var p11 := Vector3(x1, heights[iz + 1][ix + 1], z1)

			var slope := _slope_from_heights(heights, ix, iz, step_x, step_z)
			var color_a := _terrain_color((x0 + x1) * 0.5, (z0 + p01.z) * 0.5, (p00.y + p11.y + p01.y) / 3.0, slope)
			var color_b := _terrain_color((x0 + x1) * 0.5, (p11.z + z0) * 0.5, (p10.y + p11.y + p00.y) / 3.0, slope)

			MeshFactory.add_triangle(st, p00, p10, p11, color_a, Vector3.UP)
			MeshFactory.add_triangle(st, p00, p11, p01, color_b, Vector3.UP)

	var mesh := st.commit()
	mesh.surface_set_material(0, MeshFactory.vertex_color_material())
	return mesh


func _slope_from_heights(
	heights: Array[PackedFloat32Array], ix: int, iz: int, step_x: float, step_z: float
) -> float:
	var rows := heights.size()
	var cols := heights[0].size()
	var left := heights[iz][maxi(ix - 1, 0)]
	var right := heights[iz][mini(ix + 1, cols - 1)]
	var down := heights[maxi(iz - 1, 0)][ix]
	var up := heights[mini(iz + 1, rows - 1)][ix]
	var dx := (right - left) / (2.0 * step_x)
	var dz := (up - down) / (2.0 * step_z)
	return sqrt(dx * dx + dz * dz)


func _terrain_color(x: float, z: float, h: float, slope: float) -> Color:
	var detail := noise_detail.get_noise_2d(x * 3.0, z * 3.0)
	var broad := noise_a.get_noise_2d(x * 0.6, z * 0.6)

	if h < -0.35:
		# Su altındaki kum; deniz yüzeyinin altında kalır.
		return Color(0.4, 0.5, 0.42).lerp(Color(0.3, 0.4, 0.38), clampf(-h * 0.2, 0.0, 1.0))

	# Göl yatağı: suyun altında kalan kumlu/çakıllı zemin.
	var lake_d := Vector2(x, z).distance_to(LAKE_CENTER)
	if lake_d < LAKE_RADIUS + 1.2 and h < LAKE_LEVEL + 0.15:
		var depth := clampf((LAKE_LEVEL - h) / 1.4, 0.0, 1.0)
		return Color(0.72, 0.66, 0.47).lerp(Color(0.4, 0.48, 0.4), depth)

	var grass := Color(0.3, 0.56, 0.26).lerp(Color(0.45, 0.7, 0.32), clampf(broad * 0.5 + 0.5, 0.0, 1.0))
	grass = grass.lerp(Color(0.36, 0.64, 0.29), clampf(detail * 0.5 + 0.1, 0.0, 1.0))
	var sand := Color(0.86, 0.77, 0.55).lerp(Color(0.76, 0.68, 0.48), clampf(detail * 0.3 + 0.3, 0.0, 1.0))
	var rock := Color(0.52, 0.52, 0.49).lerp(Color(0.63, 0.61, 0.55), clampf(detail * 0.5 + 0.5, 0.0, 1.0))

	var color := grass
	var shore_t := 1.0 - smoothstep(1.0, 2.2, h)
	color = color.lerp(sand, shore_t)

	var rock_t := smoothstep(0.62, 1.05, slope)
	if h > 12.0:
		rock_t = maxf(rock_t, smoothstep(12.0, 17.5, h) * 0.65)
	color = color.lerp(rock, rock_t)

	var path := path_factor(x, z)
	if path > 0.0 and slope < 0.8:
		var dirt := Color(0.61, 0.5, 0.34).lerp(Color(0.69, 0.58, 0.4), clampf(detail * 0.5 + 0.5, 0.0, 1.0))
		color = color.lerp(dirt, path * 0.88)

	return color


func _gauss(p: Vector2, center: Vector2, sigma: float) -> float:
	var d := p.distance_squared_to(center)
	return exp(-d / (2.0 * sigma * sigma))


func _polyline_distance(p: Vector2, points: Array[Vector2]) -> float:
	var best := 100000.0
	for i in points.size() - 1:
		best = minf(best, _segment_distance(p, points[i], points[i + 1]))
	return best


func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var length_sq := ab.length_squared()
	if length_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / length_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)
