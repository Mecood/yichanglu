extends SceneTree

const Art := preload("res://scripts/art.gd")
var failures := 0
var checks := 0

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(label)

func _initialize() -> void:
	var samples := [Vector2(280, 925), Vector2(965, 975), Vector2(1010, 795), Vector2(1360, 925)]
	for point: Vector2 in samples:
		var opacity := 0.0
		for step in 15:
			var alpha := Art.terrain_edge_alpha(point, step)
			_check(is_finite(alpha) and alpha >= 0.0 and alpha <= 1.0, "边缘透明度有限且在有效范围内")
			_check(alpha == Art.terrain_edge_alpha(point, step), "同一世界坐标边缘确定，不随重绘变化")
			opacity += (1.0 - opacity) * alpha
			if step == 7:
				_check(opacity > 0.2 and opacity < 0.8, "中段是渐变，不是跳到不透明描边")
		_check(is_equal_approx(opacity, 1.0), "路中心保持完全磨实的土纹理")
	var boundaries: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(280, 925), Vector2(385, 915), Vector2(595, 925), Vector2(660, 955), Vector2(715, 1015), Vector2(690, 1090), Vector2(575, 1120), Vector2(420, 1105), Vector2(310, 1060), Vector2(275, 1000)]),
		PackedVector2Array([Vector2(1155, 910), Vector2(1220, 915), Vector2(1360, 925), Vector2(1385, 970), Vector2(1335, 1020), Vector2(1210, 1040), Vector2(1135, 1010), Vector2(1110, 975)])
	]
	var routes := [
		[PackedVector2Array(preload("res://scripts/world.gd").ROAD), 68.0],
		[PackedVector2Array([Vector2(635, 1040), Vector2(710, 950), Vector2(720, 835), Vector2(730, 735), Vector2(665, 675), Vector2(475, 660), Vector2(340, 670), Vector2(340, 610)]), 62.0],
		[PackedVector2Array([Vector2(965, 975), Vector2(1085, 1010), Vector2(1160, 1010), Vector2(1250, 980)]), 70.0],
		[PackedVector2Array([Vector2(600, 1060), Vector2(645, 1125), Vector2(700, 1200)]), 62.0]
	]
	for route: Array in routes:
		var points: PackedVector2Array = route[0]
		var curve := Curve2D.new()
		for index in points.size():
			var tangent := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]) / 6.0
			curve.add_point(points[index], -tangent.limit_length(60.0), tangent.limit_length(60.0))
		boundaries.append_array(Geometry2D.offset_polyline(curve.get_baked_points(), route[1] * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND))
	for boundary: PackedVector2Array in boundaries:
		for step in 15:
			var rings := Art.terrain_edge_polygons(boundary, step)
			_check(not rings.is_empty(), "当前前院/主路/支路边缘带有有效几何")
			for polygon: PackedVector2Array in rings:
				_check(not Geometry2D.triangulate_polygon(polygon).is_empty(), "实际路段内缩边缘可三角化，包括主路重复顶点回归")
				var finite := true
				for point: Vector2 in polygon:
					finite = finite and point.is_finite()
				_check(finite, "边缘顶点无非有限坐标")
	print("Ground blend: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
