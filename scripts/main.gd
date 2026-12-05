extends Node3D

const MOVE_SPEED := 5.2
const SPRINT_SPEED := 8.0
const LOOK_SENS := 0.003
var yaw := 0.0
var pitch := 0.0
var ammo := 30
var reserve := 120
var reloading := false
var reload_hand_pose := 0.0
var aiming := false
var sprinting := false
var touch_look := -1
var touch_move := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var look_last_position := Vector2.ZERO
var weapon_idle_position := Vector3(0.32,-0.28,-0.58)
var weapon_sway := Vector2.ZERO
var weapon_swap_offset := Vector3.ZERO
var walk_phase := 0.0
var fire_held := false
var fire_touch := -1
var fire_last_position := Vector2.ZERO
var beacon_light: OmniLight3D
var button_drag_touch := -1
var button_drag_offset := Vector2.ZERO
var control_buttons: Array[Button] = []
var editor_button: Button
var editing_controls := false
var manual_sprint := false
var game_clock := 0.0
var last_fire := 0.0
var fire_rate := 0.105
var weapon_roots: Array[Node3D] = []
var weapon_magazines: Array[Node3D] = []
var weapon_names := ["ASSAULT RIFLE", "SMG", "MARKSMAN"]
var weapon_index := 0
var magazine_capacity := 30
var sliding := false
var slide_timer := 0.0
var slide_direction := Vector3.ZERO
var slide_cooldown := 0.0
var slide_camera_offset := 0.0
var movement_fov := 78.0
var camera: Camera3D
var player_body: CharacterBody3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var recoil_kick := 0.0
var recoil_spring_offset := Vector3.ZERO
var recoil_spring_velocity := Vector3.ZERO
var recoil_spring_rotation := Vector3.ZERO
var landing_bob := 0.0
var previous_vertical_velocity := 0.0
var animation_clock := 0.0
var weapon_root: Node3D
var weapon_bolt: Node3D
var weapon_magazine: Node3D
var weapon_charging_handle: Node3D
var shell_casings: Array[MeshInstance3D] = []
var shell_casing_cursor := 0
var weapon_breath_phase := 0.0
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
var dynamic_resolution_clock := 0.0
var frame_time_average := 0.016
var dynamic_resolution_cooldown := 0.0
var base_quality_scale := 0.80

func _ready() -> void:
    _configure_quality()
    _build_world()
    _build_post_fx()
    _build_player()
    _build_weapon()
    _build_hud()
    _setup_audio()

func _configure_quality() -> void:
    # Conservative mobile tiers; process memory is not a device RAM estimate.
    var cores: int = OS.get_processor_count()
    quality_tier = 2 if cores >= 8 else (1 if cores >= 6 else 0)
    base_quality_scale = 0.88 if quality_tier == 2 else (0.80 if quality_tier == 1 else 0.68)
    quality_scale = base_quality_scale
    var viewport := get_viewport()
    viewport.scaling_3d_scale = quality_scale
    viewport.msaa_3d = Viewport.MSAA_DISABLED
    viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
    viewport.use_debanding = quality_tier >= 1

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

func _weapon_surface(base: Color, rough: float, metal: float, grain: float, scratches: float, camo: float = 0.0) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = preload("res://shaders/weapon_surface.gdshader")
    material.set_shader_parameter("base_color",base)
    material.set_shader_parameter("roughness_value",rough)
    material.set_shader_parameter("metallic_value",metal)
    material.set_shader_parameter("grain_scale",72.0 if metal > 0.5 else 48.0)
    material.set_shader_parameter("grain_strength",grain)
    material.set_shader_parameter("scratch_strength",scratches)
    material.set_shader_parameter("camo_strength",camo)
    material.set_shader_parameter("camo_color",Color(0.12,0.145,0.12,1.0))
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
    e.ambient_light_energy = 0.82
    e.ambient_light_color = Color(0.60, 0.72, 0.84)
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.tonemap_exposure = 1.12
    e.tonemap_white = 5.2
    e.adjustment_enabled = true
    e.adjustment_brightness = 1.015
    e.adjustment_contrast = 1.10
    e.adjustment_saturation = 0.88
    e.fog_enabled = true
    e.fog_light_color = Color(0.57, 0.68, 0.78)
    e.fog_density = 0.010
    e.fog_sky_affect = 0.72
    e.glow_enabled = quality_tier >= 1
    e.glow_intensity = 0.24
    e.glow_strength = 0.42
    e.glow_bloom = 0.045
    e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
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
    flakes.amount = 170 if quality_tier == 2 else (105 if quality_tier == 1 else 52)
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
    _build_distant_ridge()
    _build_ground_detail()
    _build_ambient_beacon()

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


func _build_ambient_beacon() -> void:
    var base := _box(self,"SignalBeaconBase",Vector3(22,5.72,-22),Vector3(0.34,0.16,0.34),_mat(Color(0.10,0.14,0.16),0.42,0.6))
    var glow := StandardMaterial3D.new()
    glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    glow.albedo_color = Color(1.0,0.22,0.06)
    glow.emission_enabled = true
    glow.emission = Color(1.0,0.08,0.015)
    glow.emission_energy_multiplier = 2.0
    _cylinder(self,"SignalBeaconLens",Vector3(22,5.84,-22),0.12,0.12,glow)
    beacon_light = OmniLight3D.new()
    beacon_light.name = "SignalBeaconLight"
    beacon_light.position = Vector3(22,5.95,-22)
    beacon_light.light_color = Color(1.0,0.18,0.06)
    beacon_light.omni_range = 7.0
    beacon_light.light_energy = 0.0
    add_child(beacon_light)

func _build_distant_ridge() -> void:
    # A single instanced mesh draws the complete low-poly mountain silhouette.
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.0
    mesh.bottom_radius = 1.0
    mesh.height = 1.0
    mesh.radial_segments = 7
    var ridge := MultiMeshInstance3D.new()
    ridge.name = "DistantMountainRidge"
    var data := MultiMesh.new()
    data.transform_format = MultiMesh.TRANSFORM_3D
    data.mesh = mesh
    data.instance_count = 17
    ridge.multimesh = data
    ridge.material_override = _mat(Color(0.22,0.32,0.40),0.96)
    for i in range(17):
        var x := -48.0 + float(i) * 6.0
        var h := 12.0 + float((i * 7) % 9) * 1.7
        var w := 7.0 + float((i * 3) % 5) * 1.8
        var d := 8.0 + float((i * 5) % 4) * 2.0
        var basis := Basis.from_euler(Vector3(0.0,float(i)*0.17,0.0)).scaled(Vector3(w,h,d))
        data.set_instance_transform(i,Transform3D(basis,Vector3(x,h*0.48,-58.0-float(i%3)*3.0)))
    add_child(ridge)

func _build_ground_detail() -> void:
    # Instanced frozen rocks: dozens of silhouettes, one draw call.
    var mesh := SphereMesh.new()
    mesh.radial_segments = 7
    mesh.rings = 4
    mesh.radius = 0.5
    mesh.height = 0.7
    var rocks := MultiMeshInstance3D.new()
    rocks.name = "ScatteredFrozenRocks"
    var data := MultiMesh.new()
    data.transform_format = MultiMesh.TRANSFORM_3D
    data.mesh = mesh
    data.instance_count = 46
    rocks.multimesh = data
    rocks.material_override = _mat(Color(0.24,0.32,0.37),0.94)
    var rng := RandomNumberGenerator.new()
    rng.seed = 80421
    for i in range(46):
        var x := rng.randf_range(-34.0,34.0)
        var z := rng.randf_range(-48.0,14.0)
        if absf(x) < 5.0 and z > -24.0:
            x += 8.0 if x >= 0.0 else -8.0
        var scale := Vector3(rng.randf_range(0.35,1.15),rng.randf_range(0.20,0.62),rng.randf_range(0.35,1.0))
        var basis := Basis.from_euler(Vector3(rng.randf_range(-0.3,0.3),rng.randf_range(0.0,TAU),rng.randf_range(-0.3,0.3))).scaled(scale)
        data.set_instance_transform(i,Transform3D(basis,Vector3(x,-0.12,z)))
    add_child(rocks)

    # Compressed boot prints are batched into one instanced mesh.
    var print_mesh := BoxMesh.new()
    print_mesh.size = Vector3(0.13,0.012,0.52)
    var prints := MultiMeshInstance3D.new()
    prints.name = "CompressedSnowTracks"
    var print_data := MultiMesh.new()
    print_data.transform_format = MultiMesh.TRANSFORM_3D
    print_data.mesh = print_mesh
    print_data.instance_count = 36
    prints.multimesh = print_data
    prints.material_override = _mat(Color(0.52,0.64,0.70),1.0)
    for i in range(36):
        var side := -1.0 if i % 2 == 0 else 1.0
        var step := float(i / 2)
        var p := Vector3(side*0.23,-0.085,-2.0-step*0.72)
        var angle := 0.08 if i % 2 == 0 else -0.08
        print_data.set_instance_transform(i,Transform3D(Basis(Vector3.UP,angle),p))
    add_child(prints)

func _build_post_fx() -> void:
    if quality_tier == 0:
        return
    var layer := CanvasLayer.new()
    layer.name = "CinematicPostFX"
    layer.layer = -1
    var overlay := ColorRect.new()
    overlay.name = "ColorGradeVignette"
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var fx := ShaderMaterial.new()
    fx.shader = preload("res://shaders/cinematic_grade.gdshader")
    fx.set_shader_parameter("grade_strength",0.72 if quality_tier == 2 else 0.55)
    fx.set_shader_parameter("grain_strength",0.018 if quality_tier == 2 else 0.010)
    overlay.material = fx
    layer.add_child(overlay)
    add_child(layer)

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
    root.set_meta("home_position",pos)
    root.set_meta("patrol_phase",float(targets.size())*1.37)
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
    camera.far = 105.0
    player_body.add_child(camera)

func _build_weapon() -> void:
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.32,-0.28,-0.58)
    camera.add_child(weapon_root)
    # Layered PBR finishes: anodized receiver, stippled polymer and worn parkerized steel.
    var dark := _weapon_surface(Color(0.045,0.052,0.058),0.34,0.82,0.12,0.16,0.025)
    var polymer := _weapon_surface(Color(0.085,0.105,0.095),0.86,0.04,0.20,0.025,0.24)
    var steel := _weapon_surface(Color(0.16,0.18,0.19),0.29,0.91,0.11,0.21,0.0)
    var glass := _mat(Color(0.12,0.34,0.42,0.78),0.12,0.65)
    _box(weapon_root,"UpperReceiver",Vector3(0,0,0),Vector3(0.16,0.17,0.48),dark)
    _box(weapon_root,"LowerReceiver",Vector3(0,-0.105,0.045),Vector3(0.15,0.09,0.34),polymer)
    _box(weapon_root,"Handguard",Vector3(0,-0.015,-0.34),Vector3(0.145,0.145,0.43),polymer)
    _cylinder(weapon_root,"Barrel",Vector3(0,0.015,-0.68),0.033,0.48,steel).rotation_degrees.x = 90
    _cylinder(weapon_root,"MuzzleBrake",Vector3(0,0.015,-0.94),0.052,0.12,dark).rotation_degrees.x = 90
    _box(weapon_root,"StockTube",Vector3(0,-0.025,0.28),Vector3(0.075,0.075,0.25),steel)
    _box(weapon_root,"AdjustableStock",Vector3(0,-0.055,0.43),Vector3(0.14,0.16,0.25),polymer)
    _box(weapon_root,"PistolGrip",Vector3(0,-0.22,0.12),Vector3(0.105,0.22,0.13),polymer).rotation_degrees.x = -12
    weapon_magazine = Node3D.new()
    weapon_magazine.name = "CurvedMagazineAssembly"
    weapon_magazine.position = Vector3(0,-0.205,-0.015)
    weapon_magazine.rotation_degrees.x = -7
    weapon_root.add_child(weapon_magazine)
    _box(weapon_magazine,"MagazineBody",Vector3.ZERO,Vector3(0.12,0.29,0.17),dark)
    _box(weapon_magazine,"MagazineBase",Vector3(0,-0.155,0),Vector3(0.13,0.035,0.18),steel)
    for rib in range(5):
        _box(weapon_magazine,"MagRib_%02d" % rib,Vector3(0,0.095-rib*0.047,0.087),Vector3(0.105,0.012,0.008),steel)
    _box(weapon_magazine,"MagWitnessWindow",Vector3(0.061,0.02,0.015),Vector3(0.006,0.09,0.045),polymer)
    _box(weapon_root,"TopRail",Vector3(0,0.105,-0.18),Vector3(0.075,0.035,0.56),steel)
    for i in range(7):
        _box(weapon_root,"RailSlot_%02d" % i,Vector3(0,0.126,-0.40+i*0.075),Vector3(0.085,0.012,0.018),dark)
    _box(weapon_root,"OpticMount",Vector3(0,0.15,-0.12),Vector3(0.11,0.055,0.17),steel)
    _box(weapon_root,"OpticHousing",Vector3(0,0.235,-0.12),Vector3(0.14,0.12,0.19),dark)
    _box(weapon_root,"OpticLens",Vector3(0,0.235,-0.222),Vector3(0.105,0.075,0.012),glass)
    _box(weapon_root,"FrontSight",Vector3(0,0.12,-0.65),Vector3(0.025,0.075,0.035),steel)
    weapon_charging_handle = Node3D.new()
    weapon_charging_handle.name = "ChargingHandleAssembly"
    weapon_charging_handle.position = Vector3(0.105,0.02,0.12)
    weapon_root.add_child(weapon_charging_handle)
    _box(weapon_charging_handle,"ChargingHandleStem",Vector3.ZERO,Vector3(0.045,0.045,0.12),steel)
    _box(weapon_charging_handle,"ChargingHandleLatch",Vector3(0.025,0,0.035),Vector3(0.055,0.065,0.045),dark)
    _box(weapon_root,"EjectionPort",Vector3(0.083,0.015,-0.015),Vector3(0.012,0.055,0.14),steel)
    _box(weapon_root,"EjectionPortRecess",Vector3(0.090,0.015,-0.015),Vector3(0.006,0.038,0.105),dark)
    weapon_bolt = Node3D.new()
    weapon_bolt.name = "ReciprocatingBoltCarrier"
    weapon_bolt.position = Vector3(0.096,0.015,-0.015)
    weapon_root.add_child(weapon_bolt)
    _box(weapon_bolt,"BoltCarrier",Vector3.ZERO,Vector3(0.018,0.035,0.095),steel)
    _box(weapon_bolt,"BoltHead",Vector3(0,0,-0.055),Vector3(0.024,0.045,0.025),dark)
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
    # Machined receiver panels, pins and deep handguard cooling slots.
    for side in [-1.0,1.0]:
        _box(weapon_root,"ReceiverSidePlate_%d" % int(side),Vector3(side*0.082,-0.005,0.015),Vector3(0.012,0.105,0.29),polymer)
        for pin_index in range(4):
            var pin_z := -0.105 + float(pin_index)*0.082
            _cylinder(weapon_root,"ReceiverScrew_%d_%d" % [int(side),pin_index],Vector3(side*0.091,-0.025,pin_z),0.012,0.009,steel).rotation_degrees.z = 90
        for slot in range(9):
            _box(weapon_root,"HandguardCoolingSlot_%d_%d" % [int(side),slot],Vector3(side*0.074,0.071,-0.49+slot*0.034),Vector3(0.008,0.009,0.020),dark)
    for tooth in range(11):
        var zpos := -0.43 + float(tooth)*0.048
        _box(weapon_root,"TopRailTooth_%02d" % tooth,Vector3(0,0.129,zpos),Vector3(0.082,0.012,0.025),steel)
    # Optic hood, coated lens and compact angled foregrip.
    var optic_glow := StandardMaterial3D.new()
    optic_glow.albedo_color = Color(0.08,0.28,0.34,0.72)
    optic_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    optic_glow.metallic = 0.35
    optic_glow.roughness = 0.08
    optic_glow.emission_enabled = true
    optic_glow.emission = Color(0.02,0.20,0.27)
    optic_glow.emission_energy_multiplier = 0.55
    _box(weapon_root,"OpticGlassInner",Vector3(0,0.235,-0.222),Vector3(0.078,0.052,0.008),optic_glow)
    # Modern MWII-inspired modular carbine detailing: M-LOK handguard, compact laser unit and reinforced controls.
    _box(weapon_root,"FreeFloatHandguardTopRail",Vector3(0,0.091,-0.37),Vector3(0.095,0.022,0.40),steel)
    _box(weapon_root,"MagazineWellFlare",Vector3(0,-0.15,0.015),Vector3(0.18,0.045,0.19),dark).rotation_degrees.x = -7
    _box(weapon_root,"BoltCatch",Vector3(0.091,-0.065,0.015),Vector3(0.018,0.055,0.075),steel)
    _box(weapon_root,"AmbiSelector",Vector3(-0.092,-0.105,0.105),Vector3(0.025,0.018,0.075),steel).rotation_degrees.z = 18
    _box(weapon_root,"LaserModule",Vector3(-0.125,0.065,-0.35),Vector3(0.075,0.075,0.15),dark)
    _box(weapon_root,"LaserModuleSwitch",Vector3(-0.125,0.108,-0.35),Vector3(0.045,0.012,0.045),steel)
    for side in [-1.0,1.0]:
        for slot in range(7):
            _box(weapon_root,"MLOK_Recess_%d_%d" % [int(side),slot],Vector3(side*0.076,-0.012,-0.48+slot*0.045),Vector3(0.008,0.032,0.022),dark)
        _box(weapon_root,"HandguardIndexRail_%d" % int(side),Vector3(side*0.091,-0.005,-0.36),Vector3(0.012,0.04,0.37),steel)
    _box(weapon_root,"RubberButtPad",Vector3(0,-0.055,0.565),Vector3(0.145,0.15,0.035),dark)
    _cylinder(weapon_root,"SuppressorCollar",Vector3(0,0.015,-0.90),0.056,0.035,steel).rotation_degrees.x = 90
    _box(weapon_root,"OpticHoodTop",Vector3(0,0.305,-0.12),Vector3(0.16,0.018,0.19),steel)
    _box(weapon_root,"OpticHoodLeft",Vector3(-0.078,0.25,-0.12),Vector3(0.014,0.11,0.19),steel)
    _box(weapon_root,"OpticHoodRight",Vector3(0.078,0.25,-0.12),Vector3(0.014,0.11,0.19),steel)
    var foregrip := _box(weapon_root,"AngledForegrip",Vector3(-0.005,-0.145,-0.39),Vector3(0.09,0.19,0.105),dark)
    foregrip.rotation_degrees.x = -22
    _box(weapon_root,"ForegripPanel",Vector3(-0.005,-0.15,-0.39),Vector3(0.094,0.105,0.11),polymer).rotation_degrees.x = -22
    _cylinder(weapon_root,"WeaponLightBody",Vector3(-0.125,-0.015,-0.40),0.035,0.19,dark).rotation_degrees.x = 90
    _cylinder(weapon_root,"WeaponLightLens",Vector3(-0.125,-0.015,-0.505),0.028,0.012,steel).rotation_degrees.x = 90
    _box(weapon_root,"PressureSwitch",Vector3(-0.105,0.085,-0.28),Vector3(0.06,0.018,0.09),dark)
    _cylinder(weapon_root,"StockAdjustmentPin",Vector3(0.078,-0.09,0.43),0.018,0.012,steel).rotation_degrees.z = 90
    _cylinder(weapon_root,"FrontSlingLoop",Vector3(-0.09,-0.07,-0.48),0.045,0.012,steel).rotation_degrees.z = 90
    _cylinder(weapon_root,"RearSlingLoop",Vector3(0.085,-0.10,0.34),0.042,0.012,steel).rotation_degrees.z = 90
    for rib in range(6):
        _box(weapon_root,"GripGroove_%d" % rib,Vector3(0.054,-0.19-rib*0.022,0.12),Vector3(0.006,0.008,0.085),steel)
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
    _box(weapon_root,"SupportGloveKnuckleGuard",Vector3(-0.12,-0.115,-0.36),Vector3(0.12,0.025,0.13),sleeve)
    _box(weapon_root,"SupportGloveWristCuff",Vector3(-0.19,-0.28,-0.20),Vector3(0.15,0.10,0.13),polymer)
    _box(weapon_root,"GripGlove",Vector3(0.11,-0.19,0.10),Vector3(0.12,0.10,0.13),glove)
    _box(weapon_root,"GripGloveKnuckleGuard",Vector3(0.11,-0.135,0.10),Vector3(0.10,0.022,0.11),sleeve)
    for finger in range(3):
        _box(weapon_root,"GloveFingerRidge_%d" % finger,Vector3(0.11,-0.205,0.045+finger*0.035),Vector3(0.105,0.012,0.012),polymer)
    muzzle_flash = MeshInstance3D.new()
    muzzle_flash.name = "MuzzleFlash"
    var flash_mesh := CylinderMesh.new()
    flash_mesh.top_radius = 0.008
    flash_mesh.bottom_radius = 0.105
    flash_mesh.height = 0.24
    flash_mesh.radial_segments = 9
    muzzle_flash.mesh = flash_mesh
    muzzle_flash.rotation_degrees.x = 90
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
    var flash_core := MeshInstance3D.new()
    flash_core.name = "MuzzleFlashCore"
    var core_mesh := SphereMesh.new()
    core_mesh.radius = 0.045
    core_mesh.height = 0.11
    flash_core.mesh = core_mesh
    flash_core.material_override = flash_material
    flash_core.position = Vector3.ZERO
    flash_core.visible = true
    muzzle_flash.add_child(flash_core)
    for casing_index in range(3):
        var casing := MeshInstance3D.new()
        casing.name = "SpentCasing_%d" % casing_index
        var casing_mesh := CylinderMesh.new()
        casing_mesh.top_radius = 0.009
        casing_mesh.bottom_radius = 0.009
        casing_mesh.height = 0.045
        casing_mesh.radial_segments = 8
        casing.mesh = casing_mesh
        casing.material_override = _mat(Color(0.56,0.39,0.16),0.28,0.82)
        casing.position = Vector3(0.115,0.035,-0.02)
        casing.visible = false
        weapon_root.add_child(casing)
        shell_casings.append(casing)
    muzzle_light = OmniLight3D.new()
    muzzle_light.name = "MuzzleLight"
    muzzle_light.position = muzzle_flash.position
    muzzle_light.light_color = Color(1.0,0.48,0.16)
    muzzle_light.light_energy = 0.0
    muzzle_light.omni_range = 5.0
    weapon_root.add_child(muzzle_light)
    weapon_roots.append(weapon_root)
    weapon_magazines.append(weapon_magazine)
    _build_alt_weapon("SMG", 1)
    _build_alt_weapon("MARKSMAN", 2)
    magazine_capacity = 30
    ammo = 30
    reserve = 120

func _build_alt_weapon(kind: String, index: int) -> void:
    var root := Node3D.new()
    root.name = kind + "_Weapon"
    root.position = Vector3(0.32,-0.28,-0.58)
    root.visible = false
    camera.add_child(root)
    var receiver := _weapon_surface(Color(0.055,0.064,0.068),0.36,0.78,0.14,0.19,0.03)
    var polymer := _weapon_surface(Color(0.095,0.12,0.105),0.84,0.03,0.22,0.035,0.20)
    var metal := _weapon_surface(Color(0.19,0.21,0.22),0.30,0.9,0.12,0.20)
    if index == 1:
        # Compact SMG: short receiver, oversized magazine and exposed barrel shroud.
        _box(root,"SMG_Receiver",Vector3(0,-0.005,-0.05),Vector3(0.15,0.16,0.34),receiver)
        _box(root,"SMG_Handguard",Vector3(0,-0.005,-0.31),Vector3(0.13,0.13,0.22),polymer)
        _cylinder(root,"SMG_Barrel",Vector3(0,0.01,-0.54),0.029,0.28,metal).rotation_degrees.x = 90
        _cylinder(root,"SMG_Suppressor",Vector3(0,0.01,-0.70),0.045,0.16,receiver).rotation_degrees.x = 90
        _box(root,"SMG_Stock",Vector3(0,-0.04,0.25),Vector3(0.12,0.12,0.22),polymer)
        _box(root,"SMG_Grip",Vector3(0,-0.19,0.06),Vector3(0.10,0.19,0.12),polymer)
        _box(root,"SMG_Optic",Vector3(0,0.12,-0.10),Vector3(0.11,0.09,0.13),metal)
        magazine_capacity = 40
    else:
        # Long marksman rifle with a heavy barrel, optic and precision stock.
        _box(root,"DMR_Receiver",Vector3(0,0,0.02),Vector3(0.16,0.17,0.42),receiver)
        _box(root,"DMR_Handguard",Vector3(0,-0.005,-0.39),Vector3(0.13,0.13,0.47),polymer)
        _cylinder(root,"DMR_HeavyBarrel",Vector3(0,0.015,-0.79),0.037,0.62,metal).rotation_degrees.x = 90
        _cylinder(root,"DMR_Muzzle",Vector3(0,0.015,-1.12),0.05,0.12,receiver).rotation_degrees.x = 90
        _box(root,"DMR_Stock",Vector3(0,-0.04,0.34),Vector3(0.15,0.17,0.32),polymer)
        _box(root,"DMR_Grip",Vector3(0,-0.21,0.13),Vector3(0.10,0.20,0.13),polymer)
        _box(root,"DMR_Scope",Vector3(0,0.20,-0.10),Vector3(0.10,0.13,0.32),receiver)
        _cylinder(root,"DMR_ScopeFront",Vector3(0,0.20,-0.29),0.065,0.025,metal).rotation_degrees.x = 90
        magazine_capacity = 12
    var mag := Node3D.new()
    mag.name = kind + "_MagazineAssembly"
    mag.position = Vector3(0,-0.20,-0.07) if index == 1 else Vector3(0,-0.19,-0.04)
    root.add_child(mag)
    var mag_size := Vector3(0.12,0.34,0.14) if index == 1 else Vector3(0.12,0.24,0.15)
    _box(mag,kind+"_MagazineBody",Vector3.ZERO,mag_size,receiver)
    _box(mag,kind+"_MagazineBase",Vector3(0,-mag_size.y*0.5,0),Vector3(0.13,0.025,0.15),metal)
    for rib in range(4):
        _box(mag,kind+"_MagRib_%d" % rib,Vector3(0,-mag_size.y*0.32+rib*mag_size.y*0.20,mag_size.z*0.5+0.004),Vector3(0.10,0.009,0.008),metal)
    weapon_roots.append(root)
    weapon_magazines.append(mag)

func _switch_weapon() -> void:
    if reloading or weapon_roots.is_empty(): return
    weapon_roots[weapon_index].visible = false
    weapon_index = (weapon_index + 1) % weapon_roots.size()
    weapon_root = weapon_roots[weapon_index]
    weapon_root.visible = true
    weapon_swap_offset = Vector3(0.04,-0.24,0.18)
    var swap_tween := create_tween()
    swap_tween.tween_property(self,"weapon_swap_offset",Vector3.ZERO,0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    weapon_magazine = weapon_magazines[weapon_index] if weapon_index < weapon_magazines.size() else null
    weapon_bolt = null
    weapon_charging_handle = null
    muzzle_flash = null
    muzzle_light = null
    shell_casings.clear()
    if weapon_index == 0:
        magazine_capacity = 30
        fire_rate = 0.105
    elif weapon_index == 1:
        magazine_capacity = 40
        fire_rate = 0.075
    else:
        magazine_capacity = 12
        fire_rate = 0.34
    ammo = magazine_capacity
    reserve =  magazine_capacity * (4 if weapon_index == 1 else (6 if weapon_index == 0 else 5))
    aiming = false
    _refresh_ammo()
    if ammo_label:
        ammo_label.text = "%s  |  %02d / %03d" % [weapon_names[weapon_index],ammo,reserve]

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
    _button("SLIDE / DIVE",Vector2(0.29,0.91),Vector2(112,48),Callable(self,"_slide"))
    _button("WEAPON",Vector2(0.70,0.93),Vector2(82,42),Callable(self,"_switch_weapon"))
    editor_button = _button("EDIT HUD",Vector2(0.10,0.08),Vector2(112,42),Callable(self,"_toggle_control_editor"))
    _load_control_layout()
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
    b.set_meta("control_key",caption)
    hud.add_child(b)
    if caption != "EDIT HUD": control_buttons.append(b)
    return b

func _toggle_control_editor() -> void:
    editing_controls = not editing_controls
    if editor_button:
        editor_button.text = "SAVE HUD" if editing_controls else "EDIT HUD"
        editor_button.modulate = Color(1.0,0.72,0.25,0.95) if editing_controls else Color(0.72,0.86,0.94,0.78)
    for b in control_buttons:
        b.disabled = editing_controls
    if not editing_controls:
        _save_control_layout()

func _save_control_layout() -> void:
    var config := ConfigFile.new()
    var view := get_viewport().get_visible_rect().size
    for b in control_buttons:
        var center := b.global_position + b.size * 0.5
        config.set_value("controls",str(b.get_meta("control_key")),Vector2(center.x/maxf(view.x,1.0),center.y/maxf(view.y,1.0)))
    config.save("user://controls.cfg")

func _load_control_layout() -> void:
    var config := ConfigFile.new()
    if config.load("user://controls.cfg") != OK: return
    var view := get_viewport().get_visible_rect().size
    for b in control_buttons:
        var key := str(b.get_meta("control_key"))
        if not config.has_section_key("controls",key): continue
        var center: Vector2 = config.get_value("controls",key,Vector2(0.5,0.5))
        b.anchor_left = center.x
        b.anchor_right = center.x
        b.anchor_top = center.y
        b.anchor_bottom = center.y
        b.position = -b.size * 0.5

func _begin_button_drag(pos: Vector2, touch_id: int) -> bool:
    for b in control_buttons:
        if b.get_global_rect().has_point(pos):
            button_drag_touch = touch_id
            button_drag_offset = pos - b.global_position
            b.set_meta("being_dragged",true)
            return true
    return false

func _drag_button(pos: Vector2) -> void:
    for b in control_buttons:
        if b.has_meta("being_dragged") and bool(b.get_meta("being_dragged")):
            var view := get_viewport().get_visible_rect().size
            var next_pos := pos - button_drag_offset
            next_pos.x = clampf(next_pos.x,-b.size.x*0.5,view.x-b.size.x*0.5)
            next_pos.y = clampf(next_pos.y,-b.size.y*0.5,view.y-b.size.y*0.5)
            b.global_position = next_pos
            return

func _end_button_drag() -> void:
    for b in control_buttons:
        if b.has_meta("being_dragged"):
            b.set_meta("being_dragged",false)
    button_drag_touch = -1
    _save_control_layout()

func _refresh_ammo() -> void:
    if ammo_label: ammo_label.text = "%s  |  %02d / %03d" % [weapon_names[weapon_index],ammo,reserve]

func _fire() -> void:
    if reloading or ammo <= 0: return
    var now := Time.get_ticks_msec() / 1000.0
    if now - last_fire < fire_rate: return
    last_fire = now
    ammo -= 1
    _refresh_ammo()
    recoil_spring_velocity += Vector3(0.0, sound_rng.randf_range(-0.025,0.025), 1.75 if weapon_index == 1 else 2.25)
    recoil_spring_rotation.x -= 0.095 if weapon_index == 2 else 0.072
    recoil_spring_rotation.y += sound_rng.randf_range(-0.018,0.018)
    if weapon_bolt:
        var bolt_tween := create_tween()
        bolt_tween.tween_property(weapon_bolt,"position:z",0.075,0.035)
        bolt_tween.tween_property(weapon_bolt,"position:z",-0.015,0.075)
    if weapon_charging_handle:
        var handle_tween := create_tween()
        handle_tween.tween_property(weapon_charging_handle,"position:z",0.16,0.035)
        handle_tween.tween_property(weapon_charging_handle,"position:z",0.12,0.075)
    if not shell_casings.is_empty():
        var casing: MeshInstance3D = shell_casings[shell_casing_cursor]
        shell_casing_cursor = (shell_casing_cursor + 1) % shell_casings.size()
        casing.visible = true
        casing.position = Vector3(0.115,0.035,-0.02)
        casing.rotation = Vector3.ZERO
        var eject := create_tween()
        eject.set_parallel(true)
        eject.tween_property(casing,"position",Vector3(0.42,0.20,0.10),0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        eject.tween_property(casing,"rotation",Vector3(5.2,3.8,4.4),0.34)
        eject.tween_property(casing,"scale",Vector3(0.001,0.001,0.001),0.38).set_delay(0.72)
        eject.chain().tween_callback(func(): casing.visible = false; casing.scale = Vector3.ONE)
    var recoil_scale := 1.45 if aiming else 1.0
    recoil_kick = minf(recoil_kick + (0.018 if weapon_index == 1 else (0.038 if weapon_index == 2 else 0.024)) * recoil_scale,0.15)
    player_body.rotate_y(sound_rng.randf_range(-0.0025,0.0025) * recoil_scale)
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
    if reloading or ammo == magazine_capacity or reserve <= 0: return
    reloading = true
    if reload_audio:
        reload_audio.play()
    reload_hand_pose = 0.0
    var reload_motion := create_tween()
    reload_motion.tween_property(self,"reload_hand_pose",1.0,0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    reload_motion.parallel().tween_property(weapon_root,"position",weapon_root.position + Vector3(0.0,-0.16,0.18),0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    reload_motion.parallel().tween_property(weapon_root,"rotation:z",weapon_root.rotation.z + 0.13,0.24)
    if weapon_magazine:
        var original_mag_pos: Vector3 = weapon_magazine.position
        var original_mag_rot: Vector3 = weapon_magazine.rotation
        reload_motion.tween_interval(0.14)
        reload_motion.tween_property(weapon_magazine,"position",original_mag_pos+Vector3(0.0,-0.22,0.035),0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        reload_motion.parallel().tween_property(weapon_magazine,"rotation:x",original_mag_rot.x+0.20,0.20)
        reload_motion.tween_interval(0.08)
        reload_motion.tween_property(weapon_magazine,"position",original_mag_pos+Vector3(0.0,-0.035,-0.025),0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        reload_motion.parallel().tween_property(weapon_magazine,"rotation:x",original_mag_rot.x-0.08,0.24)
        reload_motion.tween_property(weapon_magazine,"position",original_mag_pos,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        reload_motion.parallel().tween_property(weapon_magazine,"rotation",original_mag_rot,0.16)
    reload_motion.tween_interval(0.12)
    reload_motion.tween_property(self,"reload_hand_pose",0.0,0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
    reload_motion.parallel().tween_property(weapon_root,"position",Vector3(0.32,-0.28,-0.58),0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    reload_motion.parallel().tween_property(weapon_root,"rotation:z",0.0,0.30)
    var needed: int = magazine_capacity-ammo
    await get_tree().create_timer(1.55).timeout
    var loaded: int = mini(needed,reserve)
    ammo += loaded
    reserve -= loaded
    reloading = false
    _refresh_ammo()

func _sprint() -> void:
    manual_sprint = not manual_sprint
    sprinting = manual_sprint or move_vector.length() >= 0.82
    if sprinting and aiming: aiming = false

func _slide() -> void:
    if sliding or slide_cooldown > 0.0 or not player_body.is_on_floor(): return
    var input_dir := Vector3(move_vector.x,0.0,move_vector.y)
    if input_dir.length() < 0.15:
        input_dir = Vector3(0,0,-1)
    slide_direction = (player_body.global_transform.basis * input_dir.normalized()).normalized()
    sliding = true
    slide_timer = 0.78
    slide_cooldown = 1.0
    sprinting = false
    aiming = false
    move_velocity = slide_direction * 9.2
    var slide_tween := create_tween()
    slide_tween.tween_property(self,"slide_camera_offset",0.48,0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _is_control_touch(pos: Vector2) -> bool:
    if editor_button and editor_button.get_global_rect().has_point(pos): return true
    for b in control_buttons:
        if b.get_global_rect().has_point(pos): return true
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
            if editing_controls:
                if _begin_button_drag(event.position,event.index): return
            var fire_rect := Rect2()
            for b in control_buttons:
                if str(b.get_meta("control_key")) == "FIRE":
                    fire_rect = b.get_global_rect()
                    break
            if fire_rect.has_point(event.position) and fire_touch == -1 and not editing_controls:
                fire_touch = event.index
                fire_last_position = event.position
                fire_held = true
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
            if event.index == button_drag_touch:
                _end_button_drag()
                return
            if event.index == fire_touch:
                fire_touch = -1
                fire_held = false
            if event.index == touch_move:
                touch_move = -1
                move_vector = Vector2.ZERO
                joystick_knob.position = Vector2(42,42)
            if event.index == touch_look:
                touch_look = -1
    elif event is InputEventScreenDrag:
        if event.index == button_drag_touch and editing_controls:
            _drag_button(event.position)
        elif event.index == fire_touch:
            var fire_delta: Vector2 = event.position - fire_last_position
            if fire_delta.length_squared() < 0.01: fire_delta = event.relative
            fire_last_position = event.position
            _apply_look(fire_delta * 1.85)
        elif event.index == touch_move:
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
    game_clock += delta
    if beacon_light:
        beacon_light.light_energy = 0.0 if sin(game_clock*3.2) < 0.35 else 0.8
    _update_dynamic_resolution(delta)
    for i in range(targets.size()):
        var target := targets[i]
        if is_instance_valid(target):
            var home: Vector3 = target.get_meta("home_position",target.position)
            var phase: float = float(target.get_meta("patrol_phase",i))
            target.position.x = home.x + sin(game_clock*0.72+phase)*0.62
            target.rotation.y = sin(game_clock*0.72+phase)*0.10
    var moving: bool = move_vector.length() > 0.12
    var input_vec: Vector2 = move_vector
    var stick_magnitude := input_vec.length()
    sprinting = manual_sprint or stick_magnitude >= 0.82
    if sprinting and aiming and stick_magnitude >= 0.82: aiming = false
    var speed: float = SPRINT_SPEED if sprinting else MOVE_SPEED
    input_vec.y = -input_vec.y
    if Input.is_key_pressed(KEY_W): input_vec.y -= 1.0
    if Input.is_key_pressed(KEY_S): input_vec.y += 1.0
    if Input.is_key_pressed(KEY_A): input_vec.x -= 1.0
    if Input.is_key_pressed(KEY_D): input_vec.x += 1.0
    input_vec = input_vec.limit_length(1.0)
    moving = input_vec.length() > 0.08
    var direction: Vector3 = (player_body.global_transform.basis * Vector3(input_vec.x,0.0,-input_vec.y)).normalized()
    var desired_velocity: Vector3 = direction * speed
    if sliding:
        slide_timer -= delta
        desired_velocity = slide_direction * lerpf(8.8,3.2,1.0-clampf(slide_timer/0.78,0.0,1.0))
        if slide_timer <= 0.0:
            sliding = false
            var recover := create_tween()
            recover.tween_property(self,"slide_camera_offset",0.0,0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    move_velocity = move_velocity.move_toward(desired_velocity, (13.0 if sliding else (21.0 if moving else 28.0)) * delta)
    slide_cooldown = maxf(0.0,slide_cooldown-delta)
    player_body.velocity.x = move_velocity.x
    player_body.velocity.z = move_velocity.z
    if not player_body.is_on_floor():
        player_body.velocity.y -= 18.0 * delta
    else:
        player_body.velocity.y = -0.5
    var was_on_floor: bool = player_body.is_on_floor()
    player_body.move_and_slide()
    if not was_on_floor and player_body.is_on_floor() and previous_vertical_velocity < -3.5:
        landing_bob = minf(absf(previous_vertical_velocity)*0.012,0.16)
        recoil_spring_velocity.y -= landing_bob * 0.8
    previous_vertical_velocity = player_body.velocity.y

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
    weapon_breath_phase += delta * (1.4 if moving else 0.72)
    var breath_y := sin(weapon_breath_phase) * (0.0018 if aiming else 0.0038)
    var breath_roll := cos(weapon_breath_phase * 0.5) * (0.0015 if aiming else 0.003)
    animation_clock += delta
    var sprint_intensity: float = 1.0 if sprinting and moving else 0.0
    var bob_y: float = sin(walk_phase) * (0.026 if not sprinting else 0.043) * bob_strength
    var bob_x: float = cos(walk_phase * 0.5) * (0.012 if not sprinting else 0.022) * bob_strength
    var head_bob := Vector3(bob_x,bob_y - landing_bob,0.0)
    var slide_offset := Vector3(0.0,-slide_camera_offset,0.0)
    camera.position = camera.position.lerp(camera_base_position + head_bob + slide_offset,delta*(18.0 if sliding else 12.0))
    landing_bob = move_toward(landing_bob,0.0,delta*2.8)
    var spring_accel := -recoil_spring_offset * 92.0 - recoil_spring_velocity * 17.0
    recoil_spring_velocity += spring_accel * delta
    recoil_spring_offset += recoil_spring_velocity * delta
    recoil_spring_rotation = recoil_spring_rotation.lerp(Vector3.ZERO,delta*13.0)
    recoil_kick = lerpf(recoil_kick,0.0,delta*10.0)
    camera.rotation.x = pitch + recoil_kick
    var target_lean: float = -input_vec.x * 0.035 * bob_strength
    camera.rotation.z = lerpf(camera.rotation.z,target_lean,delta*7.0)

    var target_fov: float = 48.0 if aiming else (96.0 if sliding else (91.0 if moving and sprinting else 78.0))
    camera.fov = lerpf(camera.fov,target_fov,delta*5.5)
    var target_pos: Vector3 = Vector3(0.0,-0.22,-0.48) if aiming else weapon_idle_position
    if sprinting and moving and not aiming:
        target_pos += Vector3(0.025,-0.11,0.13)
    target_pos.y += breath_y
    target_pos += weapon_swap_offset
    var bob: Vector3 = Vector3(bob_x*0.8,bob_y*0.7,absf(cos(walk_phase))*0.014*bob_strength)
    target_pos += bob
    target_pos += recoil_spring_offset
    target_pos.y -= landing_bob * 0.42
    if sprint_intensity > 0.0:
        target_pos.x += sin(animation_clock*9.0)*0.018
        target_pos.y += absf(sin(animation_clock*9.0))*0.018
    target_pos.x += weapon_sway.x
    target_pos.y += weapon_sway.y
    weapon_sway = weapon_sway.lerp(Vector2.ZERO,delta*5.0)
    if not reloading:
        weapon_root.position = weapon_root.position.lerp(target_pos,delta*(8.0 if aiming else 9.0))
        var desired_roll := weapon_sway.x*0.35 + target_lean*0.45 + breath_roll
        if sprinting and moving and not aiming:
            desired_roll += 0.045
        weapon_root.rotation.z = lerpf(weapon_root.rotation.z,desired_roll,delta*8.0)
        weapon_root.rotation.x = lerpf(weapon_root.rotation.x,recoil_spring_rotation.x,delta*14.0)
        weapon_root.rotation.y = lerpf(weapon_root.rotation.y,weapon_sway.x*0.18 + recoil_spring_rotation.y,delta*10.0)
    var left_sleeve := weapon_root.get_node_or_null("LeftSleeve") as MeshInstance3D
    if left_sleeve:
        left_sleeve.rotation.z = deg_to_rad(-34.0) + sin(walk_phase*0.5)*0.035*bob_strength + recoil_spring_rotation.x*0.12 + reload_hand_pose*0.10
        left_sleeve.position.y = -0.31 + sin(walk_phase)*0.012*bob_strength - reload_hand_pose*0.075
        left_sleeve.position.x = -0.16 - reload_hand_pose*0.045
        left_sleeve.position.z = -0.37 - reload_hand_pose*0.10
    var right_sleeve := weapon_root.get_node_or_null("RightSleeve") as MeshInstance3D
    if right_sleeve:
        right_sleeve.rotation.z = deg_to_rad(30.0) - sin(walk_phase*0.5)*0.025*bob_strength
        right_sleeve.position.y = -0.34 + sin(walk_phase+1.2)*0.008*bob_strength
    var support_glove := weapon_root.get_node_or_null("SupportGlove") as MeshInstance3D
    if support_glove:
        support_glove.position.y = -0.17 + sin(walk_phase)*0.009*bob_strength - reload_hand_pose*0.12
        support_glove.position.x = -0.045 + reload_hand_pose*0.11
        support_glove.position.z = -0.48 - reload_hand_pose*0.19
        support_glove.rotation.x = sin(walk_phase*0.5)*0.025*bob_strength + reload_hand_pose*0.42
        support_glove.rotation.z = -reload_hand_pose*0.18
    if fire_held:
        _fire()


func _update_dynamic_resolution(delta: float) -> void:
    # Hysteresis prevents visible resolution oscillation under changing load.
    frame_time_average = lerpf(frame_time_average,delta,0.035)
    dynamic_resolution_clock += delta
    dynamic_resolution_cooldown = maxf(0.0,dynamic_resolution_cooldown-delta)
    if dynamic_resolution_clock < 1.8 or dynamic_resolution_cooldown > 0.0:
        return
    dynamic_resolution_clock = 0.0
    var next_scale := quality_scale
    if frame_time_average > 0.022:
        next_scale = maxf(0.60,quality_scale-0.045)
    elif frame_time_average < 0.016 and quality_scale < base_quality_scale:
        next_scale = minf(base_quality_scale,quality_scale+0.025)
    if not is_equal_approx(next_scale,quality_scale):
        quality_scale = next_scale
        get_viewport().scaling_3d_scale = quality_scale
        dynamic_resolution_cooldown = 2.5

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
