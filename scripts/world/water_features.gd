class_name WaterFeatures
extends RefCounted
## Deniz, göl, üst havuz ve şelale. Su yüzeyleri düşük poligonlu mesh'lerdir.

const WATER_SHADER: Shader = preload("res://assets/shaders/water.gdshader")
const WATERFALL_SHADER: Shader = preload("res://assets/shaders/waterfall.gdshader")

const LAKE_CENTER := Vector2(-13.0, 7.0)
const LAKE_LEVEL := 3.8
const FALL_TOP := 10.08
const FALL_BASE_Z := 6.02
const FALL_BOTTOM := 3.86


func build(parent: Node3D, rng: RandomNumberGenerator) -> void:
	_build_sea(parent)
	_build_lake(parent)
	_build_waterfall(parent, rng)


func _build_sea(parent: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(520.0, 520.0)
	plane.subdivide_width = 40
	plane.subdivide_depth = 40
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("shallow_color", Color(0.38, 0.78, 0.76))
	mat.set_shader_parameter("deep_color", Color(0.07, 0.3, 0.43))
	mat.set_shader_parameter("opacity", 0.88)
	mat.set_shader_parameter("shore_center", Vector2.ZERO)
	mat.set_shader_parameter("shore_radius", 57.0)
	mat.set_shader_parameter("wave_strength", 0.2)
	mat.set_shader_parameter("wave_speed", 0.75)
	mat.set_shader_parameter("fresnel_strength", 0.55)
	mat.set_shader_parameter("depth_mode", 0.0)
	plane.material = mat
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = plane
	sea.position = Vector3(0.0, 0.02, 0.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sea)


func _build_lake(parent: Node3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("shallow_color", Color(0.34, 0.72, 0.68))
	mat.set_shader_parameter("deep_color", Color(0.08, 0.29, 0.36))
	mat.set_shader_parameter("opacity", 0.83)
	mat.set_shader_parameter("shore_center", LAKE_CENTER)
	mat.set_shader_parameter("shore_radius", 7.5)
	mat.set_shader_parameter("wave_strength", 0.06)
	mat.set_shader_parameter("wave_speed", 1.25)
	mat.set_shader_parameter("fresnel_strength", 0.35)
	mat.set_shader_parameter("depth_mode", 1.0)

	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	lake.mesh = _disc_mesh(10.6, 56)
	lake.material_override = mat
	lake.position = Vector3(LAKE_CENTER.x, LAKE_LEVEL, LAKE_CENTER.y)
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(lake)


func _build_waterfall(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var water_root := Node3D.new()
	water_root.name = "WaterfallRock"
	parent.add_child(water_root)

	var platform := CylinderMesh.new()
	platform.top_radius = 6.1
	platform.bottom_radius = 6.55
	platform.height = 0.9
	platform.radial_segments = 14
	platform.rings = 1
	platform.material = MeshFactory.stone_material()
	var platform_instance := MeshInstance3D.new()
	platform_instance.name = "RockShelf"
	platform_instance.mesh = platform
	platform_instance.position = Vector3(LAKE_CENTER.x, 9.55, 0.2)
	platform_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	water_root.add_child(platform_instance)

	# Platformun güney yüzünü destekleyen iri kayalar.
	var rock_meshes: Array[ArrayMesh] = [
		MeshFactory.make_rock(61), MeshFactory.make_rock(62), MeshFactory.make_rock(63),
	]
	var collider_body := StaticBody3D.new()
	collider_body.name = "WaterfallCollision"
	collider_body.collision_layer = 1
	collider_body.collision_mask = 0
	water_root.add_child(collider_body)

	for i in 16:
		var angle := lerpf(-0.35, PI + 0.35, float(i) / 15.0)
		var radius := rng.randf_range(4.4, 6.3)
		var x := LAKE_CENTER.x + cos(angle) * radius
		var z := 0.2 + sin(angle) * radius
		var near_center := absf(x - LAKE_CENTER.x) < 3.0
		if near_center:
			# Şelale perdesinin önünü kapatmamaları için merkezdeki kayaları geri çek.
			z = minf(z, 2.0 + rng.randf_range(0.0, 0.8))
		var base_y := rng.randf_range(4.1, 8.9)
		var scale := rng.randf_range(1.4, 3.0)
		if near_center:
			scale = rng.randf_range(1.2, 2.0)
		var rock := MeshInstance3D.new()
		rock.name = "WaterfallRock_%d" % i
		rock.mesh = rock_meshes[i % 3]
		rock.position = Vector3(x, base_y, z)
		var basis := Basis.from_euler(Vector3(
			rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3)
		)).scaled(Vector3(scale, scale * rng.randf_range(0.8, 1.3), scale))
		rock.basis = basis
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		water_root.add_child(rock)
		if i % 3 == 0:
			var collider := CollisionShape3D.new()
			var sphere := SphereShape3D.new()
			sphere.radius = 1.0
			collider.shape = sphere
			collider.position = rock.position
			collider.scale = Vector3.ONE * scale
			collider_body.add_child(collider)

	# Üst havuz.
	var upper_mat := ShaderMaterial.new()
	upper_mat.shader = WATER_SHADER
	upper_mat.set_shader_parameter("shallow_color", Color(0.48, 0.84, 0.82))
	upper_mat.set_shader_parameter("deep_color", Color(0.16, 0.45, 0.5))
	upper_mat.set_shader_parameter("opacity", 0.86)
	upper_mat.set_shader_parameter("shore_center", Vector2(LAKE_CENTER.x, 0.2))
	upper_mat.set_shader_parameter("shore_radius", 4.2)
	upper_mat.set_shader_parameter("wave_strength", 0.035)
	upper_mat.set_shader_parameter("wave_speed", 1.6)
	upper_mat.set_shader_parameter("fresnel_strength", 0.25)
	upper_mat.set_shader_parameter("depth_mode", 1.0)

	var upper := MeshInstance3D.new()
	upper.name = "UpperPool"
	upper.mesh = _disc_mesh(5.75, 40)
	upper.material_override = upper_mat
	upper.position = Vector3(LAKE_CENTER.x, FALL_TOP, 0.2)
	upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_root.add_child(upper)

	# Üst havuzun taş bileziği.
	var rim := TorusMesh.new()
	rim.inner_radius = 5.7
	rim.outer_radius = 6.15
	rim.rings = 14
	rim.ring_segments = 6
	rim.material = MeshFactory.stone_dark_material()
	var rim_instance := MeshInstance3D.new()
	rim_instance.mesh = rim
	rim_instance.position = Vector3(LAKE_CENTER.x, FALL_TOP - 0.04, 0.2)
	rim_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	water_root.add_child(rim_instance)

	# Şelale perdeleri.
	var waterfall_mat := ShaderMaterial.new()
	waterfall_mat.shader = WATERFALL_SHADER
	waterfall_mat.set_shader_parameter("water_color", Color(0.7, 0.92, 0.95))
	waterfall_mat.set_shader_parameter("foam_color", Color(1.0, 1.0, 1.0))
	waterfall_mat.set_shader_parameter("opacity", 0.82)
	waterfall_mat.set_shader_parameter("flow_speed", 1.55)

	var height := FALL_TOP - FALL_BOTTOM
	var fall_mesh := QuadMesh.new()
	fall_mesh.size = Vector2(3.8, height)
	fall_mesh.subdivide_width = 1
	fall_mesh.subdivide_depth = 6
	var fall := MeshInstance3D.new()
	fall.name = "Waterfall"
	fall.mesh = fall_mesh
	fall.material_override = waterfall_mat
	fall.position = Vector3(LAKE_CENTER.x, (FALL_TOP + FALL_BOTTOM) * 0.5, FALL_BASE_Z)
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_root.add_child(fall)

	var inner_mat := waterfall_mat.duplicate() as ShaderMaterial
	inner_mat.set_shader_parameter("flow_speed", 2.2)
	inner_mat.set_shader_parameter("opacity", 0.55)
	var inner_mesh := QuadMesh.new()
	inner_mesh.size = Vector2(2.1, height - 0.4)
	inner_mesh.subdivide_width = 1
	inner_mesh.subdivide_depth = 6
	var inner := MeshInstance3D.new()
	inner.mesh = inner_mesh
	inner.material_override = inner_mat
	inner.position = Vector3(LAKE_CENTER.x + 0.25, (FALL_TOP + FALL_BOTTOM) * 0.5 - 0.1, FALL_BASE_Z + 0.09)
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_root.add_child(inner)

	# Köpük.
	var foam_mat := StandardMaterial3D.new()
	foam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_mat.albedo_color = Color(0.92, 1.0, 1.0, 0.42)
	foam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var foam := MeshInstance3D.new()
	foam.name = "WaterfallFoam"
	foam.mesh = _disc_mesh(2.3, 22)
	foam.material_override = foam_mat
	foam.position = Vector3(LAKE_CENTER.x, FALL_BOTTOM + 0.02, FALL_BASE_Z + 0.5)
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_root.add_child(foam)

	# Serpinti.
	var mist_mesh := QuadMesh.new()
	mist_mesh.size = Vector2(0.8, 0.8)
	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.albedo_color = Color(0.9, 0.97, 1.0, 0.35)
	mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_mesh.material = mist_mat
	var particles := CPUParticles3D.new()
	particles.name = "Mist"
	particles.amount = 22
	particles.lifetime = 1.5
	particles.mesh = mist_mesh
	particles.emitting = true
	particles.direction = Vector3(0.0, 1.0, 0.0)
	particles.spread = 55.0
	particles.gravity = Vector3(0.0, 0.6, 0.0)
	particles.initial_velocity_min = 0.4
	particles.initial_velocity_max = 1.3
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.5
	particles.color = Color(0.9, 0.98, 1.0, 0.4)
	particles.position = Vector3(LAKE_CENTER.x, FALL_BOTTOM + 0.5, FALL_BASE_Z + 0.5)
	water_root.add_child(particles)

	# Havuz kenarındaki iri kayalar.
	var shore_rocks := StaticBody3D.new()
	shore_rocks.name = "LakeShoreCollision"
	shore_rocks.collision_layer = 1
	shore_rocks.collision_mask = 0
	water_root.add_child(shore_rocks)
	for i in 10:
		var angle := TAU * float(i) / 10.0 + 0.3
		var radius := rng.randf_range(8.0, 10.0)
		var rock := MeshInstance3D.new()
		rock.mesh = rock_meshes[i % 3]
		rock.position = Vector3(
			LAKE_CENTER.x + cos(angle) * radius,
			LAKE_LEVEL + rng.randf_range(-0.15, 0.25),
			LAKE_CENTER.y + sin(angle) * radius
		)
		var s := rng.randf_range(0.8, 1.7)
		rock.basis = Basis.from_euler(Vector3(
			rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2)
		)).scaled(Vector3(s, s, s))
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		water_root.add_child(rock)


func _disc_mesh(radius: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in segments:
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(p0)
		st.add_vertex(p1)
	return st.commit()
