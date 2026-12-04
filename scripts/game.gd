extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var joystick_origin := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var move_touch := -1
var sprinting := false
var ammo := 30
var reserve_ammo := 150
var fire_timer := 0.0
var kills := 0
var health := 100.0
var status_label: Label
var ammo_label: Label
var fire_button: Button
var reload_button: Button
var sprint_button: Button
var joy_pad: Control

func _ready() -> void:
	_build_world()
	_build_player()
	_build_enemies()
	_build_hud()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var world_env := Environment.new()
	world_env.background_mode = Environment.BG_SKY
	world_env.sky = Sky.new()
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color(0.64, 0.73, 0.82)
	world_env.ambient_light_energy = 0.8
	world_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = world_env
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	_box("Snowfield", Vector3(0, -0.5, 0), Vector3(90, 1, 90), Color(0.77, 0.84, 0.89))
	for i in range(22):
		var x := randf_range(-34, 34)
		var z := randf_range(-34, 34)
		if Vector2(x, z).length() < 8:
			continue
		var h := randf_range(2.0, 5.5)
		_box("Ruined wall", Vector3(x, h * 0.5, z), Vector3(randf_range(2, 6), h, 0.7), Color(0.30, 0.37, 0.42), true)
	for i in range(30):
		var x := randf_range(-38, 38)
		var z := randf_range(-38, 38)
		var trunk := _cylinder("Pine trunk", Vector3(x, 1.2, z), 0.22, 2.4, Color(0.20, 0.16, 0.13))
		var crown := _cone("Snow pine", Vector3(x, 3.0, z), 1.45, 3.8, Color(0.48, 0.62, 0.66))
	# distant fog through environment
	world_env.fog_enabled = true
	world_env.fog_light_color = Color(0.72, 0.81, 0.88)
	world_env.fog_density = 0.008

func _box(label: String, pos: Vector3, size: Vector3, color: Color, solid := true) -> MeshInstance3D:
	var body: StaticBody3D
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.name = label
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	mesh.material_override = mat
	if solid:
		body = StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var collision := BoxShape3D.new()
		collision.size = size
		shape.shape = collision
		body.add_child(shape)
		add_child(body)
	add_child(mesh)
	return mesh

func _cylinder(label: String, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	mesh.mesh = cyl
	mesh.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	add_child(mesh)
	return mesh

func _cone(label: String, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	mesh.mesh = cone
	mesh.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	add_child(mesh)
	return mesh

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 1.0, 8)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position.y = 0.62
	player.add_child(pivot)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 82
	pivot.add_child(camera)
	_add_weapon(pivot)
	add_child(player)

func _add_weapon(pivot: Node3D) -> void:
	var gun := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.18, 0.16, 0.72)
	gun.mesh = mesh
	gun.position = Vector3(0.32, -0.25, -0.62)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.13, 0.15)
	mat.metallic = 0.72
	mat.roughness = 0.3
	gun.material_override = mat
	pivot.add_child(gun)
	var barrel := MeshInstance3D.new()
	var barrel_mesh := CylinderMesh.new()
	barrel_mesh.top_radius = 0.035
	barrel_mesh.bottom_radius = 0.035
	barrel_mesh.height = 0.38
	barrel.mesh = barrel_mesh
	barrel.rotation.x = PI / 2
	barrel.position = Vector3(0.32, -0.20, -1.12)
	barrel.material_override = mat
	pivot.add_child(barrel)

func _build_enemies() -> void:
	for i in range(8):
		var enemy := CharacterBody3D.new()
		enemy.set_script(ENEMY_SCRIPT)
		enemy.position = Vector3(randf_range(-22, 22), 1.0, randf_range(-25, -8))
		enemy.target = player
		var col := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.38
		shape.height = 1.8
		col.shape = shape
		enemy.add_child(col)
		var visual := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.38
		capsule.height = 1.8
		visual.mesh = capsule
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.19, 0.24, 0.28)
		visual.material_override = mat
		enemy.add_child(visual)
		enemy.eliminated.connect(_on_enemy_eliminated)
		add_child(enemy)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	status_label = Label.new()
	status_label.text = "MERCENARY  /  WINTER OPERATION     KILLS 0"
	status_label.position = Vector2(24, 18)
	status_label.add_theme_font_size_override("font_size", 20)
	status_label.add_theme_color_override("font_color", Color(0.91, 0.96, 1))
	root.add_child(status_label)
	ammo_label = Label.new()
	ammo_label.text = "30  /  150"
	ammo_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ammo_label.position = Vector2(-210, -90)
	ammo_label.add_theme_font_size_override("font_size", 28)
	ammo_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(ammo_label)
	joy_pad = Control.new()
	joy_pad.position = Vector2(35, -205)
	joy_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_pad.custom_minimum_size = Vector2(160, 160)
	root.add_child(joy_pad)
	var joy_bg := ColorRect.new()
	joy_bg.size = Vector2(150, 150)
	joy_bg.position = Vector2(5, 5)
	joy_bg.color = Color(0.12, 0.18, 0.22, 0.38)
	joy_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_pad.add_child(joy_bg)
	var joy_knob := ColorRect.new()
	joy_knob.name = "Knob"
	joy_knob.size = Vector2(58, 58)
	joy_knob.position = Vector2(51, 51)
	joy_knob.color = Color(0.72, 0.83, 0.9, 0.72)
	joy_pad.add_child(joy_knob)
	var fire := _button(root, "FIRE", Vector2(-145, -185), Vector2(112, 112))
	fire.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fire.button_down.connect(_fire)
	var reload := _button(root, "RELOAD", Vector2(-275, -78), Vector2(105, 54))
	reload.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	reload.pressed.connect(_reload)
	var sprint := _button(root, "SPRINT", Vector2(35, -75), Vector2(100, 54))
	sprint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sprint.button_down.connect(func(): sprinting = true)
	sprint.button_up.connect(func(): sprinting = false)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-7, -18)
	crosshair.add_theme_font_size_override("font_size", 30)
	crosshair.add_theme_color_override("font_color", Color(0.9, 0.96, 1, 0.8))
	root.add_child(crosshair)
	joy_pad.gui_input.connect(_on_joystick_input)

func _button(parent: Control, title: String, pos: Vector2, size: Vector2) -> Button:
	var b := Button.new()
	b.text = title
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.13, 0.17, 0.62)
	style.border_color = Color(0.72, 0.83, 0.9, 0.65)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", style)
	parent.add_child(b)
	return b

func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			move_touch = event.index
			_update_joystick(event.position)
		elif event.index == move_touch:
			move_touch = -1
			joystick_vector = Vector2.ZERO
			joy_pad.get_node("Knob").position = Vector2(51, 51)
	elif event is InputEventScreenDrag and event.index == move_touch:
		_update_joystick(event.position)

func _update_joystick(local_pos: Vector2) -> void:
	var center := joy_pad.size * 0.5
	joystick_vector = ((local_pos - center) / 58.0).limit_length(1.0)
	joy_pad.get_node("Knob").position = center - Vector2(29, 29) + joystick_vector * 43.0
	player.set_mobile_input(joystick_vector, sprinting)

func _process(delta: float) -> void:
	fire_timer = maxf(0.0, fire_timer - delta)
	player.set_mobile_input(joystick_vector, sprinting)
	if ammo_label:
		ammo_label.text = "%02d  /  %03d" % [ammo, reserve_ammo]

func _fire() -> void:
	if fire_timer > 0 or ammo <= 0:
		if ammo <= 0:
			_reload()
		return
	fire_timer = 0.105
	ammo -= 1
	var origin := player.get_aim_origin()
	var direction := player.get_aim_direction()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 85.0)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(34.0)
	var pivot := player.get_node("Pivot")
	pivot.position.z = 0.045
	var tween := create_tween()
	tween.tween_property(pivot, "position:z", 0.0, 0.12).set_trans(Tween.TRANS_BACK)

func _reload() -> void:
	if ammo < 30 and reserve_ammo > 0:
		var needed := 30 - ammo
		var loaded := mini(needed, reserve_ammo)
		ammo += loaded
		reserve_ammo -= loaded

func _on_enemy_eliminated(_enemy: Node3D) -> void:
	kills += 1
	status_label.text = "MERCENARY  /  WINTER OPERATION     KILLS %d" % kills
