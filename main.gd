
extends Node3D

const CITY_BLOCKS := 7
const BLOCK_SIZE := 42.0
const ROAD_WIDTH := 12.0
const PLAYER_SPEED := 7.0
const LOOK_SENSITIVITY := 0.008

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D

var joystick_vector := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var last_look_pos := Vector2.ZERO

var joystick_base: Panel
var joystick_knob: Panel
var hud: Label
var status_label: Label

var money := 350


func _ready() -> void:
    _build_environment()
    _build_city()
    _build_player()
    _build_ui()


func _build_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()

    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.62, 0.68, 0.78)
    env.ambient_light_energy = 0.8
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -28, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    _make_box(
        Vector3(0, -0.15, 0),
        Vector3(900, 0.3, 900),
        Color("#52634b"),
        true
    )


func _build_city() -> void:
    var half := CITY_BLOCKS * BLOCK_SIZE * 0.5

    for x in range(-CITY_BLOCKS, CITY_BLOCKS + 1):
        var road_x := float(x) * BLOCK_SIZE

        _make_box(
            Vector3(road_x, 0.015, 0),
            Vector3(ROAD_WIDTH, 0.08, half * 2.0 + BLOCK_SIZE),
            Color("#252a32"),
            false
        )

        for z in range(-CITY_BLOCKS, CITY_BLOCKS + 1):
            var road_z := float(z) * BLOCK_SIZE

            _make_box(
                Vector3(0, 0.018, road_z),
                Vector3(half * 2.0 + BLOCK_SIZE, 0.08, ROAD_WIDTH),
                Color("#252a32"),
                false
            )

            if x < CITY_BLOCKS and z < CITY_BLOCKS:
                _make_building(
                    Vector3(
                        road_x + BLOCK_SIZE * 0.5,
                        0,
                        road_z + BLOCK_SIZE * 0.5
                    ),
                    x,
                    z
                )


func _make_building(center: Vector3, gx: int, gz: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = int((gx + 30) * 991 + (gz + 30) * 313)

    var width := rng.randf_range(18.0, 25.0)
    var depth := rng.randf_range(18.0, 25.0)
    var height := rng.randf_range(9.0, 34.0)

    var colors := [
        Color("#777f89"),
        Color("#a18d79"),
        Color("#657b86"),
        Color("#8b8794"),
        Color("#b2a58d")
    ]

    _make_box(
        center + Vector3(0, height * 0.5, 0),
        Vector3(width, height, depth),
        colors[rng.randi_range(0, colors.size() - 1)],
        true
    )

    _make_box(
        center + Vector3(0, height + 0.18, 0),
        Vector3(width + 0.5, 0.35, depth + 0.5),
        Color("#343b48"),
        false
    )

    var window_mat := StandardMaterial3D.new()
    window_mat.albedo_color = Color("#9ed9e8")
    window_mat.metallic = 0.25
    window_mat.roughness = 0.25

    for floor_index in range(1, int(height / 4.0)):
        for side in [-1.0, 1.0]:
            var window_mesh := MeshInstance3D.new()
            var box := BoxMesh.new()

            box.size = Vector3(2.0, 1.45, 0.08)
            window_mesh.mesh = box
            window_mesh.material_override = window_mat

            window_mesh.position = center + Vector3(
                side * (width * 0.5 + 0.045),
                floor_index * 3.5,
                0
            )

            add_child(window_mesh)


func _make_box(
    pos: Vector3,
    size: Vector3,
    color: Color,
    solid: bool
) -> void:
    var body: Node3D

    if solid:
        body = StaticBody3D.new()
    else:
        body = Node3D.new()

    body.position = pos

    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh

    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.9
    mesh_instance.material_override = mat

    body.add_child(mesh_instance)

    if solid:
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        body.add_child(collision)

    add_child(body)


func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.2, 0)

    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    collider.shape = capsule
    player.add_child(collider)

    var body_mesh := MeshInstance3D.new()
    var body_capsule := CapsuleMesh.new()
    body_capsule.radius = 0.4
    body_capsule.height = 1.8
    body_mesh.mesh = body_capsule

    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color("#2879c7")
    body_mesh.material_override = body_mat
    player.add_child(body_mesh)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.25
    head_mesh.height = 0.5
    head.mesh = head_mesh
    head.position = Vector3(0, 1.05, 0)

    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color("#d6a27c")
    head.material_override = skin
    player.add_child(head)

    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 1.45, 0)
    player.add_child(camera_pivot)

    camera = Camera3D.new()
    camera.position = Vector3(0, 1.0, 5.2)
    camera.rotation_degrees.x = -10
    camera.current = true
    camera_pivot.add_child(camera)

    add_child(player)


func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var screen_size := get_viewport().get_visible_rect().size

    hud = Label.new()
    hud.position = Vector2(22, 16)
    hud.add_theme_font_size_override("font_size", 22)
    hud.add_theme_color_override("font_color", Color.WHITE)
    hud.text = "CITY LIFE 6  |  $350"
    layer.add_child(hud)

    status_label = Label.new()
    status_label.position = Vector2(22, 48)
    status_label.add_theme_font_size_override("font_size", 15)
    status_label.add_theme_color_override("font_color", Color("#d8e5f2"))
    status_label.text = "Добро пожаловать в город!"
    layer.add_child(status_label)

    joystick_base = Panel.new()
    joystick_base.position = Vector2(35, screen_size.y - 190)
    joystick_base.size = Vector2(150, 150)
    joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.1, 0.15, 0.22, 0.48)
    base_style.corner_radius_top_left = 75
    base_style.corner_radius_top_right = 75
    base_style.corner_radius_bottom_left = 75
    base_style.corner_radius_bottom_right = 75
    joystick_base.add_theme_stylebox_override("panel", base_style)
    layer.add_child(joystick_base)

    joystick_knob = Panel.new()
    joystick_knob.position = Vector2(44, 44)
    joystick_knob.size = Vector2(62, 62)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.55, 0.75, 0.95, 0.85)
    knob_style.corner_radius_top_left = 31
    knob_style.corner_radius_top_right = 31
    knob_style.corner_radius_bottom_left = 31
    knob_style.corner_radius_bottom_right = 31
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    joystick_base.add_child(joystick_knob)

    var jump_button := Button.new()
    jump_button.text = "ПРЫЖОК"
    jump_button.custom_minimum_size = Vector2(116, 58)
    jump_button.position = Vector2(screen_size.x - 145, screen_size.y - 155)
    jump_button.pressed.connect(_jump)
    layer.add_child(jump_button)

    var action_button := Button.new()
    action_button.text = "ДЕЙСТВИЕ"
    action_button.custom_minimum_size = Vector2(116, 58)
    action_button.position = Vector2(screen_size.x - 275, screen_size.y - 85)
    action_button.pressed.connect(_interact)
    layer.add_child(action_button)


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            var base_rect := Rect2(
                joystick_base.global_position,
                joystick_base.size
            )

            if base_rect.has_point(event.position) and joystick_touch == -1:
                joystick_touch = event.index
                _update_joystick(event.position)

            elif event.position.x >= get_viewport().get_visible_rect().size.x * 0.48 and look_touch == -1:
                look_touch = event.index
                last_look_pos = event.position

        else:
            if event.index == joystick_touch:
                joystick_touch = -1
                joystick_vector = Vector2.ZERO
                joystick_knob.position = Vector2(44, 44)

            if event.index == look_touch:
                look_touch = -1

    elif event is InputEventScreenDrag:
        if event.index == joystick_touch:
            _update_joystick(event.position)

        elif event.index == look_touch:
            var movement: Vector2 = event.position - last_look_pos

            camera_pivot.rotation.y -= movement.x * LOOK_SENSITIVITY
            camera_pivot.rotation.x = clampf(
                camera_pivot.rotation.x - movement.y * LOOK_SENSITIVITY,
                -0.75,
                0.45
            )

            last_look_pos = event.position


func _update_joystick(screen_position: Vector2) -> void:
    var center := joystick_base.global_position + Vector2(75, 75)
    var offset := screen_position - center
    joystick_vector = (offset / 58.0).limit_length(1.0)
    joystick_knob.position = Vector2(44, 44) + joystick_vector * 42.0


func _physics_process(delta: float) -> void:
    if player == null:
        return

    var input_vector := joystick_vector

    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        input_vector.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        input_vector.y += 1.0
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        input_vector.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        input_vector.x += 1.0

    input_vector = input_vector.limit_length(1.0)

    var forward := -camera_pivot.global_basis.z
    forward.y = 0
    forward = forward.normalized()

    var right := camera_pivot.global_basis.x
    right.y = 0
    right = right.normalized()

    var direction := (
        right * input_vector.x +
        forward * -input_vector.y
    ).normalized()

    player.velocity.x = direction.x * PLAYER_SPEED
    player.velocity.z = direction.z * PLAYER_SPEED

    if not player.is_on_floor():
        player.velocity.y -= 22.0 * delta
    else:
        player.velocity.y = -0.5

    player.move_and_slide()

    if direction.length() > 0.1:
        var target_angle := atan2(direction.x, direction.z)
        player.rotation.y = lerp_angle(
            player.rotation.y,
            target_angle,
            delta * 9.0
        )


func _jump() -> void:
    if player and player.is_on_floor():
        player.velocity.y = 8.0


func _interact() -> void:
    status_label.text = "Пока рядом нет объектов для взаимодействия"


func _process(_delta: float) -> void:
    if player:
        hud.text = "CITY LIFE 6  |  $%d" % money
