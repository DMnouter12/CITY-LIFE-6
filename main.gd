extends Node2D

const BLOCK = 500.0
const ROAD = 145.0

var rng = RandomNumberGenerator.new()
var buildings = []
var traffic = []
var police = []

var player_pos = Vector2.ZERO
var player_angle = -1.57
var speed = 0.0
var money = 350
var wanted = 0
var mission = Vector2(900, -1200)
var mission_done = false

var steering = 0.0
var throttle = 0.0
var touch_id = -1
var camera: Camera2D
var hud: Label

func _ready():
    rng.randomize()
    generate_city()

    camera = Camera2D.new()
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 5.0
    add_child(camera)
    camera.make_current()

    var layer = CanvasLayer.new()
    add_child(layer)

    hud = Label.new()
    hud.position = Vector2(20, 15)
    hud.add_theme_font_size_override("font_size", 23)
    hud.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(hud)

    update_hud()

func generate_city():
    for x in range(-12, 13):
        for y in range(-12, 13):
            var center = Vector2(x * BLOCK, y * BLOCK)
            var size = BLOCK - ROAD
            var inset = rng.randf_range(20, 45)

            buildings.append({
                "rect": Rect2(
                    center - Vector2(size / 2, size / 2) + Vector2(inset, inset),
                    Vector2(size - inset * 2, size - inset * 2)
                ),
                "color": Color.from_hsv(
                    rng.randf_range(0.55, 0.85),
                    0.5,
                    rng.randf_range(0.15, 0.3)
                )
            })

    for i in range(55):
        var horizontal = rng.randf() > 0.5
        var lane = rng.randi_range(-12, 12) * BLOCK
        var along = rng.randf_range(-5500, 5500)

        var pos
        if horizontal:
            pos = Vector2(along, lane + 28)
        else:
            pos = Vector2(lane + 28, along)

        traffic.append({
            "pos": pos,
            "horizontal": horizontal,
            "speed": rng.randf_range(80, 140),
            "color": [
                Color("#ff398b"),
                Color("#31d9ff"),
                Color("#ffca58"),
                Color("#a58bff")
            ][i % 4]
        })

func _process(delta):
    var keyboard_throttle = Input.get_action_strength("ui_up") - Input.get_action_strength("ui_down")
    var keyboard_steering = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")

    var gas = maxf(throttle, keyboard_throttle)
    var turn = keyboard_steering if absf(keyboard_steering) > 0.1 else steering

    speed = move_toward(speed, gas * 410.0, 230.0 * delta)

    if Input.is_key_pressed(KEY_SPACE):
        speed = move_toward(speed, 0.0, 450.0 * delta)

    player_angle += turn * clampf(absf(speed) / 170.0, 0.2, 1.0) * 2.1 * delta * signf(speed if speed != 0 else 1)

    var next_pos = player_pos + Vector2.RIGHT.rotated(player_angle) * speed * delta

    if not hits_building(next_pos):
        player_pos = next_pos
    else:
        speed *= -0.2

    camera.position = player_pos

    update_traffic(delta)
    update_police(delta)

    if not mission_done and player_pos.distance_to(mission) < 90:
        mission_done = true
        money += 500

    if wanted > 0 and police.is_empty():
        spawn_police()

    update_hud()
    queue_redraw()

func hits_building(pos):
    for b in buildings:
        if b.rect.grow(-10).has_point(pos):
            return true
    return false

func update_traffic(delta):
    for car in traffic:
        var p = car.pos

        if car.horizontal:
            p.x += car.speed * delta
            if p.x > 6000:
                p.x = -6000
        else:
            p.y += car.speed * delta
            if p.y > 6000:
                p.y = -6000

        car.pos = p

func spawn_police():
    for i in range(mini(wanted, 3)):
        police.append({
            "pos": player_pos + Vector2(
                rng.randf_range(-600, 600),
                rng.randf_range(-600, 600)
            )
        })

func update_police(delta):
    for cop in police:
        var direction = (player_pos - cop.pos).normalized()
        cop.pos += direction * 190.0 * delta

        if cop.pos.distance_to(player_pos) < 55 and absf(speed) < 70:
            money = maxi(0, money - 100)
            wanted = 0
            police.clear()
            speed = 0
            break

func update_hud():
    if hud == null:
        return

    var mission_text = "ВЫПОЛНЕНО" if mission_done else "НАЙДИ ЖЁЛТУЮ МЕТКУ"

    hud.text = "CITY LIFE 6\n$%d   РОЗЫСК: %d/5\n%s\nСкорость: %d" % [
        money, wanted, mission_text, int(absf(speed))
    ]

func _input(event):
    if event is InputEventKey and event.pressed:
        if event.keycode == KEY_E:
            wanted = mini(5, wanted + 1)
            police.clear()

    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport_rect().size.x * 0.48:
                touch_id = event.index
                steering = 0.0
            else:
                if event.position.y > get_viewport_rect().size.y * 0.55:
                    throttle = 1.0
                else:
                    throttle = -1.0
        else:
            if event.index == touch_id:
                touch_id = -1
                steering = 0.0
            else:
                throttle = 0.0

    if event is InputEventScreenDrag:
        if event.index == touch_id:
            steering = clampf(
                (event.position.x - 130.0) / 100.0,
                -1.0, 1.0
            )

func _draw():
    draw_rect(
        Rect2(-7000, -7000, 14000, 14000),
        Color("#101629")
    )

    for i in range(-12, 13):
        var v = i * BLOCK

        draw_rect(
            Rect2(-6500, v - ROAD / 2, 13000, ROAD),
            Color("#252d40")
        )

        draw_rect(
            Rect2(v - ROAD / 2, -6500, ROAD, 13000),
            Color("#252d40")
        )

        for k in range(-12, 12):
            draw_line(
                Vector2(k * BLOCK, v),
                Vector2((k + 1) * BLOCK, v),
                Color("#d7b84b", 0.5), 2
            )

            draw_line(
                Vector2(v, k * BLOCK),
                Vector2(v, (k + 1) * BLOCK),
                Color("#d7b84b", 0.5), 2
            )

    for b in buildings:
        draw_rect(b.rect, b.color)
        draw_rect(b.rect, Color("#36d9ff", 0.7), false, 4)

    for car in traffic:
        draw_car(car.pos, 0.0 if car.horizontal else PI / 2, car.color)

    for cop in police:
        draw_car(cop.pos, (player_pos - cop.pos).angle(), Color.WHITE)

    if not mission_done:
        draw_circle(mission, 55, Color("#ffe45c", 0.3))
        draw_circle(mission, 18, Color("#ffe45c"))

    draw_car(player_pos, player_angle, Color("#ff3195"), true)

func draw_car(pos, angle, color, is_player = false):
    var body = PackedVector2Array([
        Vector2(30, -13),
        Vector2(30, 13),
        Vector2(-27, 13),
        Vector2(-30, 0),
        Vector2(-27, -13)
    ])

    var points = PackedVector2Array()

    for point in body:
        points.append(pos + point.rotated(angle))

    draw_colored_polygon(points, color)
    draw_polyline(points + PackedVector2Array([points[0]]), Color.WHITE, 2)

    var cabin = PackedVector2Array([
        Vector2(12, -9),
        Vector2(12, 9),
        Vector2(-10, 8),
        Vector2(-10, -8)
    ])

    var cabin_points = PackedVector2Array()

    for point in cabin:
        cabin_points.append(pos + point.rotated(angle))

    draw_colored_polygon(cabin_points, Color("#15253c"))

    if is_player:
        draw_line(
            pos,
            pos + Vector2(45, 0).rotated(angle),
            Color.WHITE, 3
        )
