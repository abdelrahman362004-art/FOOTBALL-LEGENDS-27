extends Node3D

const FIELD_W := 30.0
const FIELD_D := 18.0
const PLAYER_SPEED := 7.0
const BALL_RADIUS := 0.32

var controlled: Node3D
var ball: Node3D
var ball_velocity := Vector3.ZERO
var blue_team: Array[Node3D] = []
var red_team: Array[Node3D] = []
var blue_keeper: Node3D
var red_keeper: Node3D
var score_blue := 0
var score_red := 0
var match_time := 180.0
var facing := Vector3.FORWARD
var hud_score: Label
var hud_hint: Label
var hud_time: Label
var touch_target := Vector2.ZERO
var touch_active := false

func _ready() -> void:
    _build_world()
    _build_hud()
    _reset_match()

func _process(delta: float) -> void:
    match_time = maxf(0.0, match_time - delta)
    _move_controlled(delta)
    _move_ai(delta)
    _move_ball(delta)
    _update_hud()
    if match_time <= 0.0:
        hud_hint.text = "FULL TIME  •  Tap or press ENTER to restart"

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ENTER and match_time <= 0.0:
        score_blue = 0
        score_red = 0
        _reset_match()
    elif event is InputEventScreenTouch:
        if event.pressed:
            touch_active = true
            touch_target = event.position
        else:
            touch_active = false
    elif event is InputEventScreenDrag and touch_active:
        touch_target = event.position
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var direction := Vector3.ZERO
        if event.position.x < 640.0:
            direction.x = -1.0
        else:
            direction.x = 1.0
        facing = direction

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.62, 0.72)
    env.ambient_light_energy = 0.7
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    var camera := Camera3D.new()
    camera.position = Vector3(0.0, 20.0, 25.0)
    camera.rotation_degrees = Vector3(-38.0, 0.0, 0.0)
    camera.current = true
    camera.fov = 52.0
    add_child(camera)

    _make_box("Pitch base", Vector3(0, -0.28, 0), Vector3(FIELD_W + 1.5, 0.5, FIELD_D + 1.5), Color("#183d2c"))
    _make_box("Grass", Vector3(0, 0, 0), Vector3(FIELD_W, 0.12, FIELD_D), Color("#247a43"))
    for i in range(10):
        var stripe_x := -FIELD_W / 2.0 + (i + 0.5) * FIELD_W / 10.0
        if i % 2 == 0:
            _make_box("Mowed stripe", Vector3(stripe_x, 0.067, 0), Vector3(FIELD_W / 10.0, 0.015, FIELD_D), Color(0.30, 0.58, 0.34, 0.38))
    _field_line(Vector3(0, 0.09, 0), Vector3(0.055, 0.025, FIELD_D))
    _field_line(Vector3(-FIELD_W / 2.0, 0.09, 0), Vector3(0.055, 0.025, FIELD_D))
    _field_line(Vector3(FIELD_W / 2.0, 0.09, 0), Vector3(0.055, 0.025, FIELD_D))
    _field_line(Vector3(0, 0.09, -FIELD_D / 2.0), Vector3(FIELD_W, 0.025, 0.055))
    _field_line(Vector3(0, 0.09, FIELD_D / 2.0), Vector3(FIELD_W, 0.025, 0.055))
    _make_torus_center()
    _field_line(Vector3(-FIELD_W / 2.0 + 5.0, 0.09, 0), Vector3(0.055, 0.025, 9.0))
    _field_line(Vector3(FIELD_W / 2.0 - 5.0, 0.09, 0), Vector3(0.055, 0.025, 9.0))
    _field_line(Vector3(-FIELD_W / 2.0 + 2.5, 0.09, 0), Vector3(5.0, 0.025, 0.055))
    _field_line(Vector3(FIELD_W / 2.0 - 2.5, 0.09, 0), Vector3(5.0, 0.025, 0.055))
    _build_goal(-FIELD_W / 2.0 - 0.25)
    _build_goal(FIELD_W / 2.0 + 0.25)
    _build_stands()

func _build_stands() -> void:
    for side in [-1.0, 1.0]:
        for row in range(4):
            var z: float = float(side) * (10.0 + row * 0.9)
            _make_box("Stadium stand", Vector3(0, 0.45 + row * 0.38, z), Vector3(34.0, 0.8, 0.75), Color("#26364d"))
            for seat in range(35):
                var x := -16.0 + seat * 0.94
                var colors := [Color("#d8e1ef"), Color("#e6b84c"), Color("#d84d4d"), Color("#4b91d4")]
                _make_box("Seat", Vector3(x, 0.9 + row * 0.38, z), Vector3(0.38, 0.28, 0.42), colors[(seat + row * 7) % colors.size()])
    for side in [-1.0, 1.0]:
        _make_box("Stadium end", Vector3(side * 17.8, 1.2, 0), Vector3(0.8, 2.8, 22.0), Color("#1b2b40"))

func _build_goal(x: float) -> void:
    var goal_mat := _material(Color("#f2f4f7"), 0.25)
    for z in [-2.1, 2.1]:
        var post := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.075
        mesh.bottom_radius = 0.075
        mesh.height = 2.5
        post.mesh = mesh
        post.position = Vector3(x, 1.25, z)
        post.material_override = goal_mat
        add_child(post)
    _make_box("Goal crossbar", Vector3(x, 2.5, 0), Vector3(0.14, 0.14, 4.2), Color("#f2f4f7"))
    _make_box("Goal net back", Vector3(x + signf(x) * 1.2, 1.2, 0), Vector3(0.05, 2.4, 4.2), Color(0.85, 0.9, 1.0, 0.25))

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(24, 18)
    panel.custom_minimum_size = Vector2(310, 92)
    layer.add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)
    hud_score = Label.new()
    hud_score.add_theme_font_size_override("font_size", 28)
    hud_score.text = "BLUE  0  -  0  RED"
    column.add_child(hud_score)
    hud_time = Label.new()
    hud_time.add_theme_font_size_override("font_size", 18)
    column.add_child(hud_time)
    hud_hint = Label.new()
    hud_hint.position = Vector2(24, 650)
    hud_hint.add_theme_font_size_override("font_size", 18)
    hud_hint.text = "WASD / Arrows: Move     SPACE: Shoot     E: Pass"
    layer.add_child(hud_hint)

func _reset_match() -> void:
    for node in blue_team + red_team:
        node.queue_free()
    blue_team.clear()
    red_team.clear()
    var blue_positions := [Vector3(-10,0,-5),Vector3(-10,0,0),Vector3(-10,0,5),Vector3(-5,0,-6),Vector3(-5,0,-2),Vector3(-5,0,2),Vector3(-5,0,6),Vector3(1,0,-6),Vector3(2,0,0),Vector3(1,0,6)]
    var red_positions := [Vector3(10,0,-5),Vector3(10,0,0),Vector3(10,0,5),Vector3(5,0,-6),Vector3(5,0,-2),Vector3(5,0,2),Vector3(5,0,6),Vector3(-1,0,-6),Vector3(-2,0,0),Vector3(-1,0,6)]
    for i in range(10):
        blue_team.append(_create_player(blue_positions[i], Color("#168fe5"), i + 2))
        red_team.append(_create_player(red_positions[i], Color("#d83f4b"), i + 2))
    controlled = _create_player(Vector3(-8,0,0), Color("#168fe5"), 9)
    blue_keeper = _create_player(Vector3(-14,0,0), Color("#f0c542"), 1)
    red_keeper = _create_player(Vector3(14,0,0), Color("#f0c542"), 1)
    if ball:
        ball.queue_free()
    ball = _create_ball()
    ball.position = Vector3(0, BALL_RADIUS, 0)
    ball_velocity = Vector3.ZERO

func _create_player(at: Vector3, kit: Color, number: int) -> Node3D:
    var root := Node3D.new()
    root.position = at
    add_child(root)
    var torso := MeshInstance3D.new()
    var body := CapsuleMesh.new()
    body.radius = 0.38
    body.height = 1.25
    torso.mesh = body
    torso.position.y = 1.0
    torso.material_override = _material(kit, 0.18)
    root.add_child(torso)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position = Vector3(0, 1.82, 0)
    head.material_override = _material(Color("#d9a47d"), 0.42)
    root.add_child(head)
    for side in [-1.0, 1.0]:
        var leg := MeshInstance3D.new()
        var leg_mesh := CylinderMesh.new()
        leg_mesh.top_radius = 0.105
        leg_mesh.bottom_radius = 0.12
        leg_mesh.height = 0.68
        leg.mesh = leg_mesh
        leg.position = Vector3(side * 0.16, 0.38, 0)
        leg.material_override = _material(Color("#172331"), 0.28)
        root.add_child(leg)
        var boot := MeshInstance3D.new()
        var boot_mesh := BoxMesh.new()
        boot_mesh.size = Vector3(0.2, 0.13, 0.34)
        boot.mesh = boot_mesh
        boot.position = Vector3(side * 0.16, 0.1, -0.08)
        boot.material_override = _material(Color("#f5f5f5"), 0.2)
        root.add_child(boot)
    var label := Label3D.new()
    label.text = str(number)
    label.position = Vector3(0, 1.1, -0.4)
    label.font_size = 32
    label.modulate = Color.WHITE
    root.add_child(label)
    return root

func _create_ball() -> Node3D:
    var node := Node3D.new()
    var sphere := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = BALL_RADIUS
    mesh.height = BALL_RADIUS * 2.0
    sphere.mesh = mesh
    sphere.material_override = _material(Color("#f4f5f7"), 0.12)
    node.add_child(sphere)
    add_child(node)
    return node

func _move_controlled(delta: float) -> void:
    var input := Vector2(
        Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
        Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    )
    if Input.is_key_pressed(KEY_D): input.x = 1.0
    if Input.is_key_pressed(KEY_A): input.x = -1.0
    if Input.is_key_pressed(KEY_S): input.y = 1.0
    if Input.is_key_pressed(KEY_W): input.y = -1.0
    var move := Vector3(input.x, 0, input.y)
    if touch_active:
        var screen_dir := touch_target - Vector2(640, 360)
        move = Vector3(screen_dir.x / 320.0, 0, screen_dir.y / 320.0).limit_length(1.0)
    if move.length() > 0.05:
        facing = move.normalized()
        controlled.position += facing * PLAYER_SPEED * delta
        controlled.position.x = clampf(controlled.position.x, -14.0, 14.0)
        controlled.position.z = clampf(controlled.position.z, -8.0, 8.0)
    if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_SPACE):
        _shoot_ball()
    if Input.is_key_pressed(KEY_E):
        _pass_ball()

func _move_ai(delta: float) -> void:
    for i in range(red_team.size()):
        var target := ball.position + Vector3(0, 0, (float(i % 3) - 1.0) * 1.5)
        red_team[i].position = red_team[i].position.move_toward(target, (2.2 if i < 3 else 1.4) * delta)
        red_team[i].position.x = clampf(red_team[i].position.x, -14.0, 14.0)
        red_team[i].position.z = clampf(red_team[i].position.z, -8.0, 8.0)
    for i in range(blue_team.size()):
        var home := Vector3(-7.0 + float(i % 3) * 2.0, 0, (float(i % 5) - 2.0) * 2.2)
        blue_team[i].position = blue_team[i].position.move_toward(home, 1.1 * delta)
    blue_keeper.position.z = move_toward(blue_keeper.position.z, clampf(ball.position.z, -2.0, 2.0), 2.0 * delta)
    red_keeper.position.z = move_toward(red_keeper.position.z, clampf(ball.position.z, -2.0, 2.0), 2.0 * delta)

func _move_ball(delta: float) -> void:
    if controlled.position.distance_to(ball.position) < 1.25 and ball_velocity.length() < 4.0:
        ball.position = controlled.position + facing * 0.8 + Vector3.UP * 0.32
        ball_velocity = facing * 1.0
    else:
        ball.position += ball_velocity * delta
    ball_velocity = ball_velocity.move_toward(Vector3.ZERO, 2.2 * delta)
    if absf(ball.position.z) > 8.5:
        ball.position.z = clampf(ball.position.z, -8.5, 8.5)
        ball_velocity.z *= -0.72
    if ball.position.x < -15.0:
        if absf(ball.position.z) < 2.1:
            score_red += 1
            _goal_reset()
        else:
            ball.position.x = -15.0
            ball_velocity.x = absf(ball_velocity.x) * 0.7
    elif ball.position.x > 15.0:
        if absf(ball.position.z) < 2.1:
            score_blue += 1
            _goal_reset()
        else:
            ball.position.x = 15.0
            ball_velocity.x = -absf(ball_velocity.x) * 0.7

func _shoot_ball() -> void:
    if controlled.position.distance_to(ball.position) < 2.0:
        ball_velocity = Vector3(13.0, 0, 0) + facing * 3.0

func _pass_ball() -> void:
    if controlled.position.distance_to(ball.position) < 2.2 and blue_team.size() > 0:
        var nearest := blue_team[0]
        for mate in blue_team:
            if mate.position.distance_to(controlled.position) < nearest.position.distance_to(controlled.position):
                nearest = mate
        ball_velocity = (nearest.position - ball.position).normalized() * 8.0

func _goal_reset() -> void:
    ball.position = Vector3(0, BALL_RADIUS, 0)
    ball_velocity = Vector3.ZERO
    controlled.position = Vector3(-8, 0, 0)

func _update_hud() -> void:
    hud_score.text = "BLUE   %d  -  %d   RED" % [score_blue, score_red]
    var total := int(match_time)
    hud_time.text = "%02d:%02d" % [total / 60, total % 60]

func _make_box(label: String, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = at
    node.material_override = _material(color, 0.35)
    add_child(node)
    return node

func _field_line(at: Vector3, size: Vector3) -> void:
    _make_box("Pitch marking", at, size, Color("#f4f5ee"))

func _make_torus_center() -> void:
    var ring := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 1.72
    torus.outer_radius = 1.78
    ring.mesh = torus
    ring.position = Vector3(0, 0.1, 0)
    ring.material_override = _material(Color("#f4f5ee"), 0.35)
    add_child(ring)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat
