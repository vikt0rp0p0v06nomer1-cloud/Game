extends Node3D

const MOVE_SPEED := 5.2
const SPRINT_SPEED := 8.0
const LOOK_SENS := 0.003
var yaw := 0.0
var pitch := 0.0
var ammo := 30
var reserve := 120
var reloading := false
var aiming := false
var sprinting := false
var touch_look := -1
var touch_move := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var look_last_position := Vector2.ZERO
var weapon_idle_position := Vector3(0.32,-0.28,-0.58)
var weapon_sway := Vector2.ZERO
var walk_phase := 0.0
var fire_held := false
var last_fire := 0.0
var fire_rate := 0.105
var camera: Camera3D
var player_body: CharacterBody3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var recoil_kick := 0.0
var weapon_root: Node3D
var hud: CanvasLayer
var ammo_label: Label
var joystick_base: Panel
var joystick_knob: Panel
var targets: Array[Node3D] = []
var quality_scale := 0.82
var quality_tier := 1
var move_velocity := Vector3.ZERO
var camera_base_position := Vector3(0,1.62,0)
var footstep_clock := 0.0
var footstep_player: AudioStreamPlayer
var weapon_audio: AudioStreamPlayer
var reload_audio: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var sound_rng := RandomNumberGenerator.new()

func _ready() -> void:
    _configure_quality()
    _build_world()
    _build_player()
    _build_weapon()
    _build_hud()
    _setup_audio()

func _configure_quality() -> void:
    # Conservative mobile tiers; process memory is not a device RAM estimate.
    var cores: int = OS.get_processor_count()
    quality_tier = 2 if cores >= 8 else (1 if cores >= 6 else 0)
    quality_scale = 0.90 if quality_tier == 2 else (0.82 if quality_tier == 1 else 0.72)
    var viewport := get_viewport()
    viewport.scaling_3d_scale = quality_scale
    viewport.msaa_3d = Viewport.MSAA_2X if quality_tier == 2 else Viewport.MSAA_DISABLED
    viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA

func _detail_mat(base: Color, scale: float, rough: float, metal: float = 0.0, snow_mode: float = 0.0) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = preload("res://shaders/surface_detail.gdshader")
    material.set_shader_parameter("base_color", base)
    material.set_shader_parameter("noise_scale", scale)
    material.set_shader_parameter("roughness_value", rough)
    material.set_shader_parameter("metallic_value", metal)
    material.set_shader_parameter("snow_layer", snow_mode)
    material.set_shader_parameter("detail_strength", 0.78 if quality_tier >= 1 else 0.58)
    material.set_shader_parameter("bump_strength", 0.035 if quality_tier >= 1 else 0.018)
    return material

func _mat(color: Color, rough := 0.8, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metallic
    return m

func _textured_mat(base: Color, frequency: float, rough: float, metal: float = 0.0) -> StandardMaterial3D:
    var noise := FastNoiseLite.new()
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = frequency
    noise.fractal_octaves = 3
    noise.fractal_gain = 0.48
    var tex := NoiseTexture2D.new()
    tex.width = 128
    tex.height = 128
    tex.seamless = true
    tex.noise = noise
    var m := StandardMaterial3D.new()
    m.albedo_color = base
    m.albedo_texture = tex
    m.roughness = rough
    m.metallic = metal
    m.uv1_scale = Vector3(3.0, 3.0, 3.0)
    return m

func _cylinder(parent: Node3D, name: String, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.name = name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 16
    n.mesh = mesh
    n.material_override = material
    n.position = pos
    parent.add_child(n)
    return n

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    n.mesh = mesh
    n.material_override = material
    n.position = pos
    parent.add_child(n)
    return n

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.025, 0.09, 0.18)
    sky_mat.sky_horizon_color = Color(0.48, 0.62, 0.72)
    sky_mat.ground_bottom_color = Color(0.035, 0.055, 0.075)
    sky_mat.ground_horizon_color = Color(0.42, 0.52, 0.58)
    sky.sky_material = sky_mat
    e.sky = sky
    e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    e.ambient_light_energy = 0.65
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.tonemap_exposure = 1.05
    e.fog_enabled = true
    e.fog_light_color = Color(0.58, 0.69, 0.76)
    e.fog_density = 0.008
    e.glow_enabled = quality_tier >= 1
    e.glow_intensity = 0.28
    e.glow_strength = 0.48
    e.glow_bloom = 0.08
    e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
    e.tonemap_white = 6.0
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -28, 0)
    sun.light_color = Color(0.78, 0.88, 1.0)
    sun.light_energy = 1.35
    sun.shadow_enabled = quality_tier >= 1
    sun.directional_shadow_max_distance = 38.0 if quality_tier == 1 else 48.0
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.light_angular_distance = 0.8
    add_child(sun)

    # Low-cost volumetric-feel snowfall: GPU particles, no CPU-per-flake updates.
    var flakes := GPUParticles3D.new()
    flakes.amount = 220 if quality_tier == 2 else (140 if quality_tier == 1 else 72)
    flakes.lifetime = 9.0
    flakes.position = Vector3(0, 7, -10)
    flakes.visibility_aabb = AABB(Vector3(-35,-8,-35), Vector3(70,20,70))
    var particle_material := ParticleProcessMaterial.new()
    particle_material.direction = Vector3(0.1,-1.0,0.05)
    particle_material.spread = 12.0
    particle_material.initial_velocity_min = 0.8
    particle_material.initial_velocity_max = 1.8
    particle_material.gravity = Vector3(0,-0.25,0)
    particle_material.scale_min = 0.025
    particle_material.scale_max = 0.055
    flakes.process_material = particle_material
    var flake_mesh := SphereMesh.new()
    flake_mesh.radius = 0.025
    flake_mesh.height = 0.05
    var flake_mat := StandardMaterial3D.new()
    flake_mat.albedo_color = Color(0.82,0.92,1.0,0.72)
    flake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    flake_mesh.material = flake_mat
    flakes.draw_pass_1 = flake_mesh
    add_child(flakes)

    var snow := _detail_mat(Color(0.72, 0.82, 0.88), 0.42, 0.96, 0.0, 1.0)
    var ice := _detail_mat(Color(0.18, 0.31, 0.38), 1.8, 0.24, 0.28)
    var concrete := _detail_mat(Color(0.19, 0.25, 0.29), 1.35, 0.9, 0.0)
    var hazard := _detail_mat(Color(0.34, 0.39, 0.36), 2.4, 0.78, 0.0)
    _box(self, "Snowfield", Vector3(0,-0.35,0), Vector3(100,0.5,100), snow)
    _add_collision_box(Vector3(0,-0.35,0),Vector3(100,0.5,100))
    var drift_mat := _detail_mat(Color(0.52, 0.66, 0.74), 0.72, 0.98, 0.0, 1.0)
    for i in range(7):
        var drift := _box(self, "SnowDrift_%02d" % i, Vector3(-24.0 + i * 7.8, -0.04, -7.0 - float(i % 3) * 9.0), Vector3(5.8, 0.42, 1.25), drift_mat)
        drift.rotation_degrees.y = -8.0 + float(i % 4) * 5.0
    for i in range(9):
        var x := -18.0 + float(i) * 4.5
        _box(self, "Barrier_%02d" % i, Vector3(x,0.45,-12.0), Vector3(3.8,1.3,0.65), concrete)
        _add_collision_box(Vector3(x,0.45,-12.0),Vector3(3.8,1.3,0.65))
        _box(self, "IceTrim_%02d" % i, Vector3(x,1.13,-12.0), Vector3(3.8,0.08,0.72), ice)
    for i in range(6):
        var z := -22.0 - float(i) * 5.0
        _box(self, "Warehouse_%02d" % i, Vector3(22,2.8,z), Vector3(5.0,5.6,4.2), concrete)
        _add_collision_box(Vector3(22,2.8,z),Vector3(5.0,5.6,4.2))
        _box(self, "WarehousePanel_%02d" % i, Vector3(19.46,2.9,z), Vector3(0.045,4.7,3.35), ice)
        _box(self, "WarehouseLintel_%02d" % i, Vector3(19.42,5.45,z), Vector3(0.12,0.18,4.0), hazard)
    for i in range(5):
        var x := -16.0 + i * 8.0
        var crate := Node3D.new()
        crate.position = Vector3(x,0.8,-28)
        add_child(crate)
        _box(crate, "CrateBody_%02d" % i, Vector3.ZERO, Vector3(2.1,1.6,2.1), hazard)
        _add_collision_box(Vector3(x,0.8,-28),Vector3(2.1,1.6,2.1))
        for rail in range(4):
            _box(crate, "CrateBand_%d" % rail, Vector3(-0.54 + rail * 0.36,0,1.06), Vector3(0.055,1.55,0.035), ice)
        _box(crate, "CrateTopSeam", Vector3(0,0.82,0), Vector3(2.0,0.035,2.0), concrete)
    for i in range(5):
        var target := _make_target(Vector3(-10 + i * 5.0, 1.0, -18.0 - (i % 2) * 5.0))
        targets.append(target)

func _add_collision_box(pos: Vector3, dimensions: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _make_target(pos: Vector3) -> Node3D:
    var root := StaticBody3D.new()
    root.position = pos
    add_child(root)
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.34
    capsule.height = 1.8
    body.mesh = capsule
    body.material_override = _mat(Color(0.32,0.39,0.43),0.48,0.25)
    root.add_child(body)
    var shape := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.34
    capsule_shape.height = 1.8
    shape.shape = capsule_shape
    root.add_child(shape)
    var plate := MeshInstance3D.new()
    var pm := BoxMesh.new()
    pm.size = Vector3(0.62,0.42,0.12)
    plate.mesh = pm
    plate.position = Vector3(0,0.15,-0.3)
    plate.material_override = _mat(Color(0.72,0.19,0.12),0.35,0.2)
    root.add_child(plate)
    return root

func _build_player() -> void:
    player_body = CharacterBody3D.new()
    player_body.name = "PlayerBody"
    player_body.position = Vector3(0,-0.08,0)
    player_body.floor_snap_length = 0.25
    add_child(player_body)
    var body_collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.34
    capsule.height = 1.82
    body_collision.shape = capsule
    body_collision.position.y = 0.91
    player_body.add_child(body_collision)
    camera = Camera3D.new()
    camera.name = "PlayerCamera"
    camera.current = true
    camera.fov = 78
    camera_base_position = Vector3(0,1.62,0)
    camera.position = camera_base_position
    camera.near = 0.06
    camera.far = 135.0
    player_body.add_child(camera)

func _build_weapon() -> void:
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.32,-0.28,-0.58)
    camera.add_child(weapon_root)
    var dark := _textured_mat(Color(0.045,0.058,0.066),0.19,0.27,0.78)
    var polymer := _textured_mat(Color(0.105,0.125,0.12),0.11,0.82,0.05)
    var steel := _mat(Color(0.19,0.22,0.23),0.22,0.92)
    var glass := _mat(Color(0.12,0.34,0.42,0.78),0.12,0.65)
    _box(weapon_root,"UpperReceiver",Vector3(0,0,0),Vector3(0.16,0.17,0.48),dark)
    _box(weapon_root,"LowerReceiver",Vector3(0,-0.105,0.045),Vector3(0.15,0.09,0.34),polymer)
    _box(weapon_root,"Handguard",Vector3(0,-0.015,-0.34),Vector3(0.145,0.145,0.43),polymer)
    _cylinder(weapon_root,"Barrel",Vector3(0,0.015,-0.68),0.033,0.48,steel).rotation_degrees.x = 90
    _cylinder(weapon_root,"MuzzleBrake",Vector3(0,0.015,-0.94),0.052,0.12,dark).rotation_degrees.x = 90
    _box(weapon_root,"StockTube",Vector3(0,-0.025,0.28),Vector3(0.075,0.075,0.25),steel)
    _box(weapon_root,"AdjustableStock",Vector3(0,-0.055,0.43),Vector3(0.14,0.16,0.25),polymer)
    _box(weapon_root,"PistolGrip",Vector3(0,-0.22,0.12),Vector3(0.105,0.22,0.13),polymer).rotation_degrees.x = -12
    _box(weapon_root,"Magazine",Vector3(0,-0.205,-0.015),Vector3(0.12,0.29,0.17),dark).rotation_degrees.x = -7
    _box(weapon_root,"MagazineBase",Vector3(0,-0.36,-0.015),Vector3(0.13,0.035,0.18),steel)
    _box(weapon_root,"TopRail",Vector3(0,0.105,-0.18),Vector3(0.075,0.035,0.56),steel)
    for i in range(7):
        _box(weapon_root,"RailSlot_%02d" % i,Vector3(0,0.126,-0.40+i*0.075),Vector3(0.085,0.012,0.018),dark)
    _box(weapon_root,"OpticMount",Vector3(0,0.15,-0.12),Vector3(0.11,0.055,0.17),steel)
    _box(weapon_root,"OpticHousing",Vector3(0,0.235,-0.12),Vector3(0.14,0.12,0.19),dark)
    _box(weapon_root,"OpticLens",Vector3(0,0.235,-0.222),Vector3(0.105,0.075,0.012),glass)
    _box(weapon_root,"FrontSight",Vector3(0,0.12,-0.65),Vector3(0.025,0.075,0.035),steel)
    _box(weapon_root,"ChargingHandle",Vector3(0.105,0.02,0.12),Vector3(0.045,0.045,0.12),steel)
    _box(weapon_root,"EjectionPort",Vector3(0.083,0.015,-0.015),Vector3(0.012,0.055,0.14),steel)
    for side in [-1.0,1.0]:
        _box(weapon_root,"HandguardRail",Vector3(side*0.085,-0.01,-0.35),Vector3(0.025,0.065,0.34),steel)
        for i in range(4):
            _cylinder(weapon_root,"Bolt_%d_%d" % [int(side),i],Vector3(side*0.099,-0.01,-0.48+i*0.085),0.012,0.012,dark)
        for i in range(6):
            _box(weapon_root,"Vent_%d_%d" % [int(side),i],Vector3(side*0.074,0.055,-0.48+i*0.052),Vector3(0.012,0.018,0.027),dark)
    _box(weapon_root,"TriggerGuardTop",Vector3(0,-0.19,0.075),Vector3(0.105,0.025,0.16),steel)
    _box(weapon_root,"TriggerGuardFront",Vector3(0,-0.235,0.145),Vector3(0.105,0.075,0.025),steel)
    _box(weapon_root,"Trigger",Vector3(0,-0.205,0.105),Vector3(0.018,0.065,0.018),dark).rotation_degrees.x = -18
    _cylinder(weapon_root,"SelectorPin",Vector3(0.086,-0.105,0.13),0.025,0.012,steel).rotation_degrees.z = 90
    _cylinder(weapon_root,"ReceiverPinFront",Vector3(0.086,-0.035,-0.12),0.018,0.012,steel).rotation_degrees.z = 90
    _cylinder(weapon_root,"ReceiverPinRear",Vector3(0.086,-0.035,0.16),0.018,0.012,steel).rotation_degrees.z = 90
    _box(weapon_root,"GasBlock",Vector3(0,0.035,-0.58),Vector3(0.11,0.085,0.11),dark)
    _box(weapon_root,"SlingMount",Vector3(0.09,-0.08,0.34),Vector3(0.045,0.06,0.07),steel)
    _cylinder(weapon_root,"OpticFrontRing",Vector3(0,0.235,-0.035),0.075,0.018,steel).rotation_degrees.x = 90
    _cylinder(weapon_root,"OpticRearRing",Vector3(0,0.235,-0.205),0.075,0.018,steel).rotation_degrees.x = 90
    for port in range(3):
        _box(weapon_root,"MuzzlePort_%d" % port,Vector3(0.051,0.015,-0.91+port*0.035),Vector3(0.008,0.025,0.012),steel)
    var sleeve := _mat(Color(0.105,0.14,0.15),0.92)
    var glove := _textured_mat(Color(0.055,0.067,0.065),0.22,0.88)
    var arm_mesh := CapsuleMesh.new()
    arm_mesh.radius = 0.075
    arm_mesh.height = 0.42
    var left_arm := MeshInstance3D.new()
    left_arm.name = "LeftSleeve"
    left_arm.mesh = arm_mesh
    left_arm.material_override = sleeve
    left_arm.position = Vector3(-0.18,-0.31,-0.31)
    left_arm.rotation_degrees = Vector3(0,0,-34)
    weapon_root.add_child(left_arm)
    var right_arm := MeshInstance3D.new()
    right_arm.name = "RightSleeve"
    right_arm.mesh = arm_mesh
    right_arm.material_override = sleeve
    right_arm.position = Vector3(0.19,-0.34,0.16)
    right_arm.rotation_degrees = Vector3(0,0,30)
    weapon_root.add_child(right_arm)
    _box(weapon_root,"SupportGlove",Vector3(-0.12,-0.17,-0.36),Vector3(0.14,0.09,0.16),glove)
    _box(weapon_root,"GripGlove",Vector3(0.11,-0.19,0.10),Vector3(0.12,0.10,0.13),glove)
    muzzle_flash = MeshInstance3D.new()
    muzzle_flash.name = "MuzzleFlash"
    var flash_mesh := SphereMesh.new()
    flash_mesh.radius = 0.075
    flash_mesh.height = 0.19
    muzzle_flash.mesh = flash_mesh
    var flash_material := StandardMaterial3D.new()
    flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    flash_material.albedo_color = Color(1.0,0.62,0.18,0.92)
    flash_material.emission_enabled = true
    flash_material.emission = Color(1.0,0.34,0.06)
    flash_material.emission_energy_multiplier = 3.0
    muzzle_flash.material_override = flash_material
    muzzle_flash.position = Vector3(0,0.015,-1.02)
    muzzle_flash.visible = false
    weapon_root.add_child(muzzle_flash)
    muzzle_light = OmniLight3D.new()
    muzzle_light.name = "MuzzleLight"
    muzzle_light.position = muzzle_flash.position
    muzzle_light.light_color = Color(1.0,0.48,0.16)
    muzzle_light.light_energy = 0.0
    muzzle_light.omni_range = 5.0
    weapon_root.add_child(muzzle_light)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var cross := Label.new()
    cross.text = "+"
    cross.add_theme_font_size_override("font_size",28)
    cross.add_theme_color_override("font_color",Color(0.8,0.95,1,0.9))
    cross.anchor_left = 0.5
    cross.anchor_top = 0.5
    cross.anchor_right = 0.5
    cross.anchor_bottom = 0.5
    cross.position = Vector2(-8,-18)
    hud.add_child(cross)
    ammo_label = Label.new()
    ammo_label.position = Vector2(24,20)
    ammo_label.add_theme_font_size_override("font_size",24)
    hud.add_child(ammo_label)
    _refresh_ammo()
    _build_joystick()
    var fire_button := _button("FIRE",Vector2(0.86,0.76),Vector2(96,96),Callable(self,"_fire"))
    fire_button.button_down.connect(func(): fire_held = true)
    fire_button.button_up.connect(func(): fire_held = false)
    _button("AIM",Vector2(0.75,0.82),Vector2(68,68),Callable(self,"_aim"))
    _button("RELOAD",Vector2(0.89,0.91),Vector2(86,48),Callable(self,"_reload"))
    _button("SPRINT",Vector2(0.16,0.91),Vector2(86,48),Callable(self,"_sprint"))
    var hint := Label.new()
    hint.text = "MERCENARY  /  FROSTLINE"
    hint.position = Vector2(24,58)
    hint.add_theme_font_size_override("font_size",13)
    hint.add_theme_color_override("font_color",Color(0.63,0.78,0.86,0.8))
    hud.add_child(hint)

func _circle_panel(size: Vector2, color: Color) -> Panel:
    var panel := Panel.new()
    panel.size = size
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = int(size.x * 0.5)
    style.corner_radius_top_right = int(size.x * 0.5)
    style.corner_radius_bottom_left = int(size.x * 0.5)
    style.corner_radius_bottom_right = int(size.x * 0.5)
    style.border_width_left = 2
    style.border_width_top = 2
    style.border_width_right = 2
    style.border_width_bottom = 2
    style.border_color = Color(0.72,0.86,0.94,0.48)
    panel.add_theme_stylebox_override("panel",style)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return panel

func _build_joystick() -> void:
    joystick_base = _circle_panel(Vector2(150,150),Color(0.08,0.14,0.19,0.34))
    joystick_base.anchor_left = 0.17
    joystick_base.anchor_top = 0.78
    joystick_base.anchor_right = 0.17
    joystick_base.anchor_bottom = 0.78
    joystick_base.position = Vector2(-75,-75)
    hud.add_child(joystick_base)
    joystick_knob = _circle_panel(Vector2(66,66),Color(0.45,0.65,0.75,0.55))
    joystick_knob.position = Vector2(42,42)
    joystick_base.add_child(joystick_knob)

func _button(caption: String, anchor: Vector2, size: Vector2, action: Callable) -> Button:
    var b := Button.new()
    b.text = caption
    b.anchor_left = anchor.x
    b.anchor_right = anchor.x
    b.anchor_top = anchor.y
    b.anchor_bottom = anchor.y
    b.position = -size * 0.5
    b.size = size
    b.modulate = Color(0.72,0.86,0.94,0.78)
    b.add_theme_font_size_override("font_size",15)
    b.pressed.connect(action)
    hud.add_child(b)
    return b

func _refresh_ammo() -> void:
    if ammo_label: ammo_label.text = "%02d  /  %03d" % [ammo,reserve]

func _fire() -> void:
    if reloading or ammo <= 0: return
    var now := Time.get_ticks_msec() / 1000.0
    if now - last_fire < fire_rate: return
    last_fire = now
    ammo -= 1
    _refresh_ammo()
    weapon_root.position.z += 0.055
    weapon_root.rotation.x -= 0.035
    recoil_kick = minf(recoil_kick + 0.022,0.11)
    camera.rotation.x = pitch + recoil_kick
    if muzzle_flash and muzzle_light:
        muzzle_flash.visible = true
        muzzle_light.light_energy = 1.8
        var flash_tween := create_tween()
        flash_tween.tween_interval(0.045)
        flash_tween.tween_callback(func(): muzzle_flash.visible = false)
        flash_tween.parallel().tween_property(muzzle_light,"light_energy",0.0,0.09)
    if weapon_audio:
        weapon_audio.play()
    var query := PhysicsRayQueryParameters3D.create(camera.global_position,camera.global_position-camera.global_transform.basis.z*100.0)
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var collider = hit.get("collider")
        if collider is Node3D and collider in targets:
            targets.erase(collider)
            collider.queue_free()
            _hit_confirm()
    if ammo == 0 and reserve > 0: _reload()

func _hit_confirm() -> void:
    var l := Label.new()
    l.text = "HIT"
    l.add_theme_color_override("font_color",Color(1,0.72,0.22))
    l.add_theme_font_size_override("font_size",20)
    l.anchor_left = 0.5
    l.anchor_top = 0.42
    l.position = Vector2(-15,0)
    hud.add_child(l)
    var tw := create_tween()
    tw.tween_property(l,"modulate:a",0.0,0.35)
    tw.tween_callback(l.queue_free)

func _aim() -> void:
    aiming = not aiming
    camera.fov = 48 if aiming else 78
    weapon_root.position = Vector3(0.0,-0.22,-0.48) if aiming else Vector3(0.32,-0.28,-0.58)

func _reload() -> void:
    if reloading or ammo == 30 or reserve <= 0: return
    reloading = true
    if reload_audio:
        reload_audio.play()
    var reload_motion := create_tween()
    reload_motion.tween_property(weapon_root,"position",weapon_root.position + Vector3(0.0,-0.12,0.13),0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    reload_motion.parallel().tween_property(weapon_root,"rotation:z",weapon_root.rotation.z + 0.10,0.22)
    reload_motion.tween_interval(0.72)
    reload_motion.tween_property(weapon_root,"position",Vector3(0.32,-0.28,-0.58),0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    reload_motion.parallel().tween_property(weapon_root,"rotation:z",0.0,0.28)
    var needed: int = 30-ammo
    await get_tree().create_timer(1.55).timeout
    var loaded: int = mini(needed,reserve)
    ammo += loaded
    reserve -= loaded
    reloading = false
    _refresh_ammo()

func _sprint() -> void:
    sprinting = not sprinting

func _is_control_touch(pos: Vector2) -> bool:
    var view := get_viewport().get_visible_rect().size
    var n := Vector2(pos.x / maxf(view.x,1.0),pos.y / maxf(view.y,1.0))
    if n.x > 0.68 and n.y > 0.66:
        return true
    if n.x < 0.27 and n.y > 0.84:
        return true
    return false

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().size.x * 0.43 and touch_move == -1 and not _is_control_touch(event.position):
                touch_move = event.index
                move_origin = event.position
                move_vector = Vector2.ZERO
                joystick_base.set_anchors_preset(Control.PRESET_TOP_LEFT)
                joystick_base.position = event.position - Vector2(75,75)
                joystick_knob.position = Vector2(42,42)
            elif event.position.x >= get_viewport().size.x * 0.43 and touch_look == -1 and not _is_control_touch(event.position):
                touch_look = event.index
                look_last_position = event.position
        else:
            if event.index == touch_move:
                touch_move = -1
                move_vector = Vector2.ZERO
                joystick_knob.position = Vector2(42,42)
            if event.index == touch_look:
                touch_look = -1
    elif event is InputEventScreenDrag:
        if event.index == touch_move:
            move_vector = (event.position - move_origin).limit_length(58.0) / 58.0
            joystick_knob.position = Vector2(42,42) + move_vector * 42.0
        elif event.index == touch_look:
            var delta_look: Vector2 = event.position - look_last_position
            if delta_look.length_squared() < 0.01:
                delta_look = event.relative
            look_last_position = event.position
            _apply_look(delta_look)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        _apply_look(event.relative)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        get_tree().quit()

func _apply_look(delta_look: Vector2) -> void:
    player_body.rotate_y(-delta_look.x * LOOK_SENS * 1.65)
    pitch = clampf(pitch - delta_look.y * LOOK_SENS * 1.45,-1.3,1.3)
    camera.rotation.x = pitch + recoil_kick
    weapon_sway.x = clamp(weapon_sway.x + delta_look.x * 0.0008,-0.07,0.07)
    weapon_sway.y = clamp(weapon_sway.y + delta_look.y * 0.0006,-0.05,0.05)

func _process(delta: float) -> void:
    var moving: bool = move_vector.length() > 0.12
    var speed: float = SPRINT_SPEED if sprinting else MOVE_SPEED
    var input_vec: Vector2 = move_vector
    input_vec.y = -input_vec.y
    if Input.is_key_pressed(KEY_W): input_vec.y -= 1.0
    if Input.is_key_pressed(KEY_S): input_vec.y += 1.0
    if Input.is_key_pressed(KEY_A): input_vec.x -= 1.0
    if Input.is_key_pressed(KEY_D): input_vec.x += 1.0
    input_vec = input_vec.limit_length(1.0)
    moving = input_vec.length() > 0.08
    var direction: Vector3 = (player_body.global_transform.basis * Vector3(input_vec.x,0.0,-input_vec.y)).normalized()
    var desired_velocity: Vector3 = direction * speed
    move_velocity = move_velocity.move_toward(desired_velocity, (25.0 if moving else 32.0) * delta)
    player_body.velocity.x = move_velocity.x
    player_body.velocity.z = move_velocity.z
    if not player_body.is_on_floor():
        player_body.velocity.y -= 18.0 * delta
    else:
        player_body.velocity.y = -0.5
    player_body.move_and_slide()

    if moving:
        walk_phase += delta * (11.5 if sprinting else 8.0)
        footstep_clock -= delta
        if footstep_clock <= 0.0:
            if footstep_player:
                footstep_player.pitch_scale = sound_rng.randf_range(0.88,1.12)
                footstep_player.volume_db = sound_rng.randf_range(-11.0,-8.0)
                footstep_player.play()
            footstep_clock = 0.31 if sprinting else 0.48
    else:
        walk_phase = lerpf(walk_phase,0.0,delta*4.5)
        footstep_clock = minf(footstep_clock,0.12)

    var bob_strength: float = 1.0 if moving else 0.0
    if aiming: bob_strength *= 0.35
    var bob_y: float = sin(walk_phase) * 0.026 * bob_strength
    var bob_x: float = cos(walk_phase * 0.5) * 0.012 * bob_strength
    camera.position = camera.position.lerp(camera_base_position + Vector3(bob_x,bob_y,0.0),delta*12.0)
    recoil_kick = lerpf(recoil_kick,0.0,delta*10.0)
    camera.rotation.x = pitch + recoil_kick
    var target_lean: float = -input_vec.x * 0.035 * bob_strength
    camera.rotation.z = lerpf(camera.rotation.z,target_lean,delta*7.0)

    var target_fov: float = 48.0 if aiming else (86.0 if moving and sprinting else 78.0)
    camera.fov = lerpf(camera.fov,target_fov,delta*5.5)
    var target_pos: Vector3 = Vector3(0.0,-0.22,-0.48) if aiming else weapon_idle_position
    var bob: Vector3 = Vector3(bob_x*0.8,bob_y*0.7,absf(cos(walk_phase))*0.014*bob_strength)
    target_pos += bob
    target_pos.x += weapon_sway.x
    target_pos.y += weapon_sway.y
    weapon_sway = weapon_sway.lerp(Vector2.ZERO,delta*5.0)
    weapon_root.position = weapon_root.position.lerp(target_pos,delta*(8.0 if aiming else 9.0))
    weapon_root.rotation.z = lerpf(weapon_root.rotation.z,weapon_sway.x*0.35 + target_lean*0.45,delta*8.0)
    weapon_root.rotation.x = lerpf(weapon_root.rotation.x,0.0,delta*9.0)
    weapon_root.rotation.y = lerpf(weapon_root.rotation.y,weapon_sway.x*0.18,delta*7.0)
    if fire_held:
        _fire()

func _setup_audio() -> void:
    sound_rng.randomize()
    weapon_audio = AudioStreamPlayer.new()
    weapon_audio.name = "WeaponAudio"
    weapon_audio.volume_db = -3.0
    add_child(weapon_audio)
    reload_audio = AudioStreamPlayer.new()
    reload_audio.name = "ReloadAudio"
    reload_audio.volume_db = -5.0
    add_child(reload_audio)
    footstep_player = AudioStreamPlayer.new()
    footstep_player.name = "FootstepAudio"
    footstep_player.volume_db = -9.0
    add_child(footstep_player)
    weapon_audio.stream = _make_sound(0)
    reload_audio.stream = _make_sound(1)
    footstep_player.stream = _make_sound(2)
    ambience_player = AudioStreamPlayer.new()
    ambience_player.name = "ColdWindAmbience"
    ambience_player.volume_db = -22.0
    add_child(ambience_player)
    ambience_player.stream = _make_sound(3)
    ambience_player.play()

func _make_sound(kind: int) -> AudioStreamWAV:
    var rate: int = 22050
    var duration: float = 0.22 if kind == 0 else (0.72 if kind == 1 else (0.16 if kind == 2 else 2.0))
    var count: int = int(rate * duration)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    var wind_filter: float = 0.0
    for i in range(count):
        var t: float = float(i) / float(count)
        var sample: float = 0.0
        if kind == 0:
            var decay: float = exp(-t * 22.0)
            var low: float = sin(TAU * (72.0 - 28.0*t) * t)
            var crack: float = sound_rng.randf_range(-1.0,1.0) * exp(-t*85.0)
            var ring: float = sin(TAU * 115.0 * t) * exp(-t*12.0)
            sample = (low*0.55 + crack*0.62 + ring*0.22) * decay
        elif kind == 1:
            var click_a: float = exp(-pow((t-0.13)/0.025,2.0))
            var click_b: float = exp(-pow((t-0.48)/0.035,2.0))
            var clack: float = sin(TAU*920.0*t) * (click_a+click_b)
            var scrape: float = sound_rng.randf_range(-1.0,1.0) * exp(-pow((t-0.31)/0.11,2.0)) * 0.12
            sample = clack*0.42 + scrape
        elif kind == 2:
            var envelope: float = exp(-t*24.0)
            var thump: float = sin(TAU*82.0*t) * 0.7
            var snow_crunch: float = sound_rng.randf_range(-1.0,1.0) * exp(-t*35.0) * 0.28
            sample = (thump + snow_crunch) * envelope
        else:
            wind_filter = lerpf(wind_filter,sound_rng.randf_range(-1.0,1.0),0.018)
            var gust: float = 0.65 + 0.35*sin(TAU*0.28*t)
            sample = wind_filter * gust * 0.42 + sin(TAU*58.0*t) * 0.035
        sample = clampf(sample, -0.95, 0.95)
        bytes.encode_s16(i*2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = bytes
    if kind == 3:
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_end = count
    return stream
