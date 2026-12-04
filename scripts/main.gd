extends Node3D

const SENS := 0.0032
var camera: Camera3D
var player: CharacterBody3D
var weapon: Node3D
var yaw := 0.0
var pitch := 0.0
var move_axis := Vector2.ZERO
var look_touch := -1
var move_touch := -1
var move_origin := Vector2.ZERO
var fire_held := false
var ammo := 30
var reserve := 120
var fire_clock := 0.0
var recoil := 0.0
var reload_clock := 0.0
var sprinting := false
var hud: Label
var ammo_label: Label
var crosshair: Label
var joystick: ColorRect
var touch_controls: CanvasLayer
var quality_scale := 1.0
var targets: Array[Node3D] = []

func _ready() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	quality_scale = 0.75 if OS.get_processor_count() <= 6 else 1.0
	_build_world()
	_build_player()
	_build_hud()
	_update_ammo()

func _mat(color: Color, metallic := 0.0, rough := 0.65, emission := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, name := "Mesh") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = material
	mesh.position = pos
	parent.add_child(mesh)
	return mesh

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.025, 0.07, 0.13)
	sky_mat.sky_horizon_color = Color(0.38, 0.49, 0.57)
	sky_mat.ground_bottom_color = Color(0.035, 0.05, 0.065)
	sky_mat.ground_horizon_color = Color(0.24, 0.31, 0.36)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.49, 0.61, 0.76)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 0.55
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.47, 0.58, 0.68)
	env.fog_density = 0.009
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.volumetric_fog_enabled = false
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43, -28, 0)
	sun.light_color = Color(0.72, 0.83, 1.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

	var ground_mat := _mat(Color(0.62, 0.72, 0.78), 0.05, 0.92)
	var floor_body := StaticBody3D.new()
	floor_body.position = Vector3(0, -0.35, -16)
	add_child(floor_body)
	var ground := _box(floor_body, Vector3.ZERO, Vector3(90, 0.6, 100), ground_mat, "Snowfield")
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(90, 0.6, 100)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	var concrete := _mat(Color(0.19, 0.25, 0.29), 0.22, 0.78)
	var dark_metal := _mat(Color(0.055, 0.075, 0.085), 0.82, 0.28)
	var ice := _mat(Color(0.24, 0.49, 0.59), 0.48, 0.2)
	var hazard := _mat(Color(0.9, 0.48, 0.12), 0.38, 0.38)
	for i in range(9):
		var z := -7.0 - float(i) * 8.0
		_box(self, Vector3(-8, 1.0, z), Vector3(1.2, 2.0, 5.5), concrete, "Concrete barricade")
		_box(self, Vector3(8, 1.0, z - 2.5), Vector3(1.2, 2.0, 5.5), concrete, "Concrete barricade")
		_box(self, Vector3(-8, 2.08, z), Vector3(1.28, 0.12, 5.55), ice, "Icy edge")
		_box(self, Vector3(8, 2.08, z - 2.5), Vector3(1.28, 0.12, 5.55), ice, "Icy edge")
	for i in range(6):
		var x := -12.0 + float(i) * 4.8
		_box(self, Vector3(x, 0.05, -36), Vector3(0.16, 0.08, 0.8), hazard, "Range marking")
		_box(self, Vector3(x, 0.05, -4), Vector3(0.16, 0.08, 0.8), hazard, "Range marking")
	for i in range(4):
		var target := StaticBody3D.new()
		target.position = Vector3(-5.0 + float(i) * 3.3, 0.0, -24.0 - float(i % 2) * 7.0)
		add_child(target)
		_box(target, Vector3(0, 1.1, 0), Vector3(0.75, 1.35, 0.18), dark_metal, "Target plate")
		_box(target, Vector3(0, 1.1, -0.11), Vector3(0.25, 0.65, 0.04), hazard, "Target center")
		var target_collision := CollisionShape3D.new()
		var target_shape := BoxShape3D.new()
		target_shape.size = Vector3(0.75, 1.35, 0.2)
		target_collision.shape = target_shape
		target_collision.position.y = 1.1
		target.add_child(target_collision)
		targets.append(target)
	for i in range(12):
		var crate := _box(self, Vector3(-13 + float(i % 4) * 8.5, 0.65, -12 - float(i / 4) * 13), Vector3(2.0, 1.3, 1.7), concrete, "Supply crate")
		crate.rotation.y = float(i % 3) * 0.12
	_add_snow()

func _add_snow() -> void:
	var particles := GPUParticles3D.new()
	particles.amount = 550 if quality_scale > 0.8 else 260
	particles.lifetime = 9.0
	particles.visibility_aabb = AABB(Vector3(-30, -2, -45), Vector3(60, 35, 65))
	particles.position = Vector3(0, 10, -15)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.1, -1, -0.15)
	process.spread = 18.0
	process.initial_velocity_min = 0.35
	process.initial_velocity_max = 1.25
	process.gravity = Vector3(0, -0.1, 0)
	process.scale_min = 0.025
	process.scale_max = 0.075
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(24, 12, 30)
	particles.process_material = process
	var sphere := SphereMesh.new()
	sphere.radius = 0.035
	sphere.height = 0.07
	sphere.material = _mat(Color(0.86, 0.94, 1.0), 0, 0.3)
	particles.draw_passes = 1
	particles.draw_pass_1 = sphere
	particles.emitting = true
	add_child(particles)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.1, 2)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.58, 0)
	camera.fov = 82
	player.add_child(camera)
	_build_weapon()

func _build_weapon() -> void:
	weapon = Node3D.new()
	weapon.position = Vector3(0.34, -0.3, -0.62)
	camera.add_child(weapon)
	var black := _mat(Color(0.045, 0.06, 0.07), 0.86, 0.26)
	var polymer := _mat(Color(0.12, 0.15, 0.16), 0.18, 0.72)
	var steel := _mat(Color(0.22, 0.28, 0.31), 0.9, 0.24)
	var optic := _mat(Color(0.02, 0.12, 0.15), 0.45, 0.12, Color(0.02, 0.32, 0.42))
	_box(weapon, Vector3(0, 0, 0), Vector3(0.16, 0.17, 0.62), black, "Rifle receiver")
	_box(weapon, Vector3(0, 0.055, -0.38), Vector3(0.13, 0.13, 0.62), polymer, "Free float handguard")
	_box(weapon, Vector3(0, 0.025, -0.82), Vector3(0.055, 0.055, 0.42), steel, "Precision barrel")
	_box(weapon, Vector3(0, 0.025, -1.05), Vector3(0.095, 0.09, 0.12), black, "Muzzle brake")
	_box(weapon, Vector3(0, -0.01, 0.31), Vector3(0.14, 0.12, 0.42), polymer, "Adjustable stock")
	_box(weapon, Vector3(0, -0.2, -0.05), Vector3(0.12, 0.32, 0.16), black, "Magazine")
	_box(weapon, Vector3(0, 0.17, -0.13), Vector3(0.2, 0.1, 0.24), black, "Optic housing")
	_box(weapon, Vector3(0, 0.18, -0.255), Vector3(0.14, 0.055, 0.018), optic, "Optic glass")
	_box(weapon, Vector3(0, -0.15, 0.02), Vector3(0.095, 0.2, 0.11), polymer, "Pistol grip")
	for side in [-1.0, 1.0]:
		_box(weapon, Vector3(side * 0.095, 0.04, -0.4), Vector3(0.025, 0.07, 0.48), steel, "Accessory rail")
	_box(weapon, Vector3(0, 0.13, -0.45), Vector3(0.045, 0.06, 0.08), black, "Front sight")

func _build_hud() -> void:
	touch_controls = CanvasLayer.new()
	add_child(touch_controls)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls.add_child(root)
	hud = Label.new()
	hud.text = "MERCENARY  /  WINTER RANGE     •     MOBILE BUILD"
	hud.position = Vector2(28, 20)
	hud.add_theme_font_size_override("font_size", 17)
	hud.add_theme_color_override("font_color", Color(0.7, 0.88, 0.98))
	root.add_child(hud)
	ammo_label = Label.new()
	ammo_label.position = Vector2(1050, 625)
	ammo_label.add_theme_font_size_override("font_size", 28)
	ammo_label.add_theme_color_override("font_color", Color(0.93, 0.96, 1))
	root.add_child(ammo_label)
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 30)
	crosshair.add_theme_color_override("font_color", Color(0.8, 0.94, 1, 0.9))
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8, -18)
	root.add_child(crosshair)
	_button(root, "FIRE", Vector2(-160, -150), Vector2(112, 92), "fire")
	_button(root, "AIM", Vector2(-286, -150), Vector2(96, 76), "aim")
	_button(root, "RELOAD", Vector2(-160, -48), Vector2(112, 52), "reload")
	_button(root, "SPRINT", Vector2(34, -125), Vector2(104, 62), "sprint")
	_button(root, "JUMP", Vector2(-290, -54), Vector2(88, 58), "jump")
	var hint := Label.new()
	hint.text = "LEFT: MOVE     RIGHT: LOOK"
	hint.position = Vector2(28, 670)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.7, 0.82, 0.9, 0.72))
	root.add_child(hint)

func _button(parent: Control, title: String, offset: Vector2, size: Vector2, action: String) -> void:
	var b := Button.new()
	b.text = title
	b.size = size
	b.position = Vector2(get_viewport().get_visible_rect().size.x + offset.x, get_viewport().get_visible_rect().size.y + offset.y)
	b.anchor_left = 1
	b.anchor_top = 1
	b.anchor_right = 1
	b.anchor_bottom = 1
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size.x
	b.offset_bottom = offset.y + size.y
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(0.9, 0.96, 1))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.025, 0.07, 0.1, 0.72)
	sb.border_color = Color(0.27, 0.65, 0.82, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.12, 0.38, 0.48, 0.9)
	pressed.set_corner_radius_all(12)
	b.add_theme_stylebox_override("pressed", pressed)
	parent.add_child(b)
	match action:
		"fire":
			b.button_down.connect(func(): fire_held = true)
			b.button_up.connect(func(): fire_held = false)
		"aim":
			b.button_down.connect(func(): camera.fov = 56.0)
			b.button_up.connect(func(): camera.fov = 82.0)
		"reload":
			b.pressed.connect(_reload)
		"sprint":
			b.button_down.connect(func(): sprinting = true)
			b.button_up.connect(func(): sprinting = false)
		"jump":
			b.pressed.connect(_jump)

func _update_ammo() -> void:
	if is_instance_valid(ammo_label):
		ammo_label.text = "%02d  /  %03d" % [ammo, reserve]

func _jump() -> void:
	if player.is_on_floor():
		player.velocity.y = 5.2

func _reload() -> void:
	if reload_clock <= 0 and ammo < 30 and reserve > 0:
		reload_clock = 1.45
		weapon.rotation.z = -0.18

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.42 and move_touch == -1:
				move_touch = event.index
				move_origin = event.position
				move_axis = Vector2.ZERO
			elif look_touch == -1:
				look_touch = event.index
		else:
			if event.index == move_touch:
				move_touch = -1
				move_axis = Vector2.ZERO
			if event.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == move_touch:
			move_axis = (event.position - move_origin).limit_length(90.0) / 90.0
		elif event.index == look_touch:
			yaw -= event.relative.x * SENS
			pitch = clampf(pitch - event.relative.y * SENS, -1.25, 1.25)
			player.rotation.y = yaw
			camera.rotation.x = pitch
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		yaw -= event.relative.x * SENS
		pitch = clampf(pitch - event.relative.y * SENS, -1.25, 1.25)
		player.rotation.y = yaw
		camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	var speed := 7.4 if sprinting else 4.4
	var input_vec := move_axis
	if Input.is_key_pressed(KEY_W): input_vec.y = -1
	if Input.is_key_pressed(KEY_S): input_vec.y = 1
	if Input.is_key_pressed(KEY_A): input_vec.x = -1
	if Input.is_key_pressed(KEY_D): input_vec.x = 1
	var direction := (player.transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	elif player.velocity.y < 0:
		player.velocity.y = -0.5
	player.move_and_slide()
	if fire_held:
		fire_clock -= delta
		if fire_clock <= 0 and reload_clock <= 0:
			_fire()
			fire_clock = 60.0 / 560.0
	if reload_clock > 0:
		reload_clock -= delta
		weapon.rotation.z = lerpf(weapon.rotation.z, -0.18, delta * 8.0)
		if reload_clock <= 0:
			var amount := mini(30 - ammo, reserve)
			ammo += amount
			reserve -= amount
			weapon.rotation.z = 0
			_update_ammo()
	recoil = move_toward(recoil, 0.0, delta * 3.2)
	var bob := sin(Time.get_ticks_msec() * 0.009) * 0.009 if direction.length() > 0.1 else 0.0
	weapon.position.y = lerpf(weapon.position.y, -0.3 + bob - recoil * 0.08, delta * 12.0)
	weapon.rotation.x = lerpf(weapon.rotation.x, recoil * 0.12, delta * 12.0)

func _fire() -> void:
	if ammo <= 0:
		_reload()
		return
	ammo -= 1
	_update_ammo()
	recoil = minf(recoil + 0.8, 1.7)
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_transform.basis.z * 120.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var node: Object = hit.collider
		for t in targets:
			if node == t or (node is Node and t.is_ancestor_of(node)):
				t.scale *= 0.82
				break
