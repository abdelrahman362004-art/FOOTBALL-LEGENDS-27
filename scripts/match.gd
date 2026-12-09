extends Node2D

const FIELD := Rect2(70, 55, 1140, 610)
const PLAYER_SPEED := 310.0
const BALL_SPEED := 620.0

var player := Vector2(360, 360)
var facing_direction := Vector2.RIGHT
var opponent := Vector2(900, 360)
var teammates: Array = []
var rivals: Array = []
var keeper_home := Vector2(105, 360)
var keeper_away := Vector2(1175, 360)
var ball := Vector2(640, 360)
var ball_velocity := Vector2.ZERO
var score_home := 0
var score_away := 0
var message := "Move: WASD / Arrows   |   Shoot: SPACE   |   Touch: drag your player"
var touch_active := false
var mouse_active := false
const SHOOT_BUTTON := Rect2(1090, 570, 105, 70)
const PASS_BUTTON := Rect2(970, 570, 105, 70)
var match_seconds := 180.0
var show_team_select := true
var home_team_index := 0
var away_team_index := 1
const TEAM_NAMES := ["Egypt", "Brazil", "Argentina", "France", "Spain", "Germany"]
const TEAM_SELECT_LEFT := Rect2(115, 470, 52, 55)
const TEAM_SELECT_RIGHT := Rect2(695, 470, 52, 55)
const START_MATCH_BUTTON := Rect2(500, 520, 280, 76)
var show_lineup := false
var formation_index := 0
var selected_player_index := 0
var lineup_names := ["GK Ahmed", "RB Omar", "CB Ali", "CB Youssef", "LB Karim", "CM Adam", "CM Ziad", "CM Mostafa", "RW Seif", "ST Abdelrahman", "LW Hamza"]
var bench_names := ["Hassan", "Mahmoud", "Fares", "Khaled"]
const FORMATIONS := ["4-3-3", "4-2-3-1", "4-4-2"]
const LINEUP_START_BUTTON := Rect2(500, 620, 280, 62)
const BENCH_SWAP_BUTTON := Rect2(900, 610, 250, 58)
var show_shop := false
var coins := 50
var reward_claimed := false
const DAILY_REWARD_BUTTON := Rect2(850, 155, 260, 42)
var shop_inventory: Array = [{"name":"Ahmed Salah","rating":86,"price":1800},{"name":"Omar Nabil","rating":82,"price":1200}]
var market_players: Array = [{"name":"Youssef Magdy","rating":89,"price":2600},{"name":"Karim Adel","rating":84,"price":1700},{"name":"Ziad Hassan","rating":80,"price":950}]
var shop_notice := "Welcome to the transfer market!"
var selected_market_player := 0
const SHOP_BUTTON := Rect2(895, 425, 300, 70)
const SHOP_BACK_BUTTON := Rect2(45, 35, 150, 55)
const PACK_BASIC_BUTTON := Rect2(190, 205, 270, 90)
const PACK_RARE_BUTTON := Rect2(505, 205, 270, 90)
const PACK_LEGEND_BUTTON := Rect2(820, 205, 270, 90)
const MARKET_BUY_BUTTON := Rect2(850, 525, 260, 58)
const MARKET_SELL_BUTTON := Rect2(850, 600, 260, 58)

func _ready() -> void:
    randomize()
    _setup_match_teams()
    queue_redraw()

func _process(delta: float) -> void:
    if show_shop:
        queue_redraw()
        return
    if show_team_select:
        queue_redraw()
        return
    match_seconds = maxf(0.0, match_seconds - delta)
    var previous_player_position := player
    var direction := Vector2.ZERO
    direction.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    direction.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        direction.x = 1.0
    elif Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        direction.x = -1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        direction.y = 1.0
    elif Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        direction.y = -1.0

    if not touch_active and direction.length() > 0.0:
        player += direction.normalized() * PLAYER_SPEED * delta
    if direction.length() > 0.0:
        facing_direction = direction.normalized()
    player = _inside_field(player)

    var to_ball := ball - opponent
    if to_ball.length() > 18.0:
        opponent += to_ball.normalized() * 185.0 * delta
    opponent = _inside_field(opponent)
    var home_positions := _match_formation_positions(false)
    var away_positions := _match_formation_positions(true)
    for i in range(teammates.size()):
        teammates[i] = teammates[i].move_toward(home_positions[i], 65.0 * delta)
    for i in range(rivals.size()):
        var rival_target: Vector2 = away_positions[i].lerp(ball, 0.12)
        rivals[i] = rivals[i].move_toward(_inside_field(rival_target), 85.0 * delta)

    # Goalkeepers track the ball but stay inside their penalty area.
    keeper_home.y = move_toward(keeper_home.y, clampf(ball.y, 275.0, 445.0), 150.0 * delta)
    keeper_away.y = move_toward(keeper_away.y, clampf(ball.y, 275.0, 445.0), 150.0 * delta)

    if (Input.is_action_just_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)) and player.distance_to(ball) < 95.0:
        var aim := Vector2(1190, 360) - ball
        ball_velocity = aim.normalized() * BALL_SPEED
    if Input.is_key_pressed(KEY_E):
        _pass_ball()

    ball += ball_velocity * delta

    # Simple goalkeeper saves.
    if ball.distance_to(keeper_home) < 30.0:
        ball_velocity.x = absf(ball_velocity.x) * 0.82 + 120.0
        ball_velocity.y += (ball.y - keeper_home.y) * 3.0
        ball.x = keeper_home.x + 30.0
    if ball.distance_to(keeper_away) < 30.0:
        ball_velocity.x = -(absf(ball_velocity.x) * 0.82 + 120.0)
        ball_velocity.y += (ball.y - keeper_away.y) * 3.0
        ball.x = keeper_away.x - 30.0

    ball_velocity = ball_velocity.move_toward(Vector2.ZERO, 240.0 * delta)

    if ball.y < FIELD.position.y + 12 or ball.y > FIELD.end.y - 12:
        ball_velocity.y *= -0.8
        ball.y = clamp(ball.y, FIELD.position.y + 12, FIELD.end.y - 12)

    if ball.x < FIELD.position.x + 12:
        if abs(ball.y - 360) < 95:
            score_away += 1
            _reset_positions("Goal for away team!")
        else:
            ball_velocity.x *= -0.8
            ball.x = FIELD.position.x + 12
    elif ball.x > FIELD.end.x - 12:
        if abs(ball.y - 360) < 95:
            score_home += 1
            _reset_positions("GOAL! Great shot!")
        else:
            ball_velocity.x *= -0.8
            ball.x = FIELD.end.x - 12

    # Soft close control: when the ball is within reach, keep it just ahead
    # of the controlled player's movement direction for a simple dribble feel.
    if ball.distance_to(player) < 48.0 and ball_velocity.length() < 165.0:
        ball = _inside_field(player + facing_direction * 34.0)
        var player_motion := player - previous_player_position
        ball_velocity = (player_motion / maxf(delta, 0.001)) * 0.35
    elif ball.distance_to(player) < 30.0 and ball_velocity.length() < 230.0:
        ball = _inside_field(player + facing_direction * 30.0)

    queue_redraw()

func _input(event: InputEvent) -> void:
    if show_shop:
        if event is InputEventScreenTouch and event.pressed:
            _handle_shop_tap(event.position)
        elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _handle_shop_tap(event.position)
        queue_redraw()
        return
    if show_team_select:
        if event is InputEventScreenTouch and event.pressed:
            if TEAM_SELECT_LEFT.has_point(event.position):
                home_team_index = (home_team_index - 1 + TEAM_NAMES.size()) % TEAM_NAMES.size()
            elif Rect2(305, 470, 52, 55).has_point(event.position):
                home_team_index = (home_team_index + 1) % TEAM_NAMES.size()
            elif Rect2(505, 470, 52, 55).has_point(event.position):
                away_team_index = (away_team_index - 1 + TEAM_NAMES.size()) % TEAM_NAMES.size()
            elif TEAM_SELECT_RIGHT.has_point(event.position):
                away_team_index = (away_team_index + 1) % TEAM_NAMES.size()
            elif SHOP_BUTTON.has_point(event.position):
                show_shop = true
            elif START_MATCH_BUTTON.has_point(event.position):
                show_team_select = false
                message = "Kick off!  " + TEAM_NAMES[home_team_index] + " vs " + TEAM_NAMES[away_team_index]
        elif event is InputEventKey and event.pressed:
            if event.keycode == KEY_M:
                show_shop = true
            elif event.keycode == KEY_A:
                home_team_index = (home_team_index - 1 + TEAM_NAMES.size()) % TEAM_NAMES.size()
            elif event.keycode == KEY_D:
                home_team_index = (home_team_index + 1) % TEAM_NAMES.size()
            elif event.keycode == KEY_LEFT:
                away_team_index = (away_team_index - 1 + TEAM_NAMES.size()) % TEAM_NAMES.size()
            elif event.keycode == KEY_RIGHT:
                away_team_index = (away_team_index + 1) % TEAM_NAMES.size()
            elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
                show_team_select = false
                message = "Kick off!  " + TEAM_NAMES[home_team_index] + " vs " + TEAM_NAMES[away_team_index]
        queue_redraw()
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            if SHOOT_BUTTON.has_point(event.position):
                _shoot()
            elif PASS_BUTTON.has_point(event.position):
                _pass_ball()
            else:
                touch_active = true
                player = _inside_field(event.position)
        else:
            touch_active = false
    elif event is InputEventScreenDrag and touch_active:
        player = _inside_field(event.position)
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            mouse_active = event.pressed
            if event.pressed:
                player = _inside_field(event.position)
        elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
            _shoot()
    elif event is InputEventMouseMotion and mouse_active:
        player = _inside_field(event.position)

func _pass_ball() -> void:
    if player.distance_to(ball) < 125.0 and teammates.size() > 0:
        var target: Vector2 = teammates[0]
        for mate in teammates:
            if mate.distance_to(player) < target.distance_to(player):
                target = mate
        ball_velocity = (target - ball).normalized() * 480.0

func _shoot() -> void:
    if player.distance_to(ball) < 115.0:
        var aim := Vector2(1190, 360) - ball
        ball_velocity = aim.normalized() * BALL_SPEED

func _inside_field(point: Vector2) -> Vector2:
    return Vector2(
        clamp(point.x, FIELD.position.x + 18, FIELD.end.x - 18),
        clamp(point.y, FIELD.position.y + 18, FIELD.end.y - 18)
    )

func _reset_positions(new_message: String) -> void:
    player = Vector2(360, 360)
    opponent = Vector2(900, 360)
    _setup_match_teams()
    keeper_home = Vector2(105, 360)
    keeper_away = Vector2(1175, 360)
    match_seconds = 180.0
    ball = Vector2(640, 360)
    ball_velocity = Vector2.ZERO
    message = new_message

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#101b18"))
    draw_rect(FIELD, Color("#187b45"))
    for i in range(10):
        var stripe := Rect2(FIELD.position.x + i * 114, FIELD.position.y, 114, FIELD.size.y)
        if i % 2 == 0:
            draw_rect(stripe, Color(1, 1, 1, 0.035))
    draw_rect(FIELD, Color.WHITE, false, 4.0)
    draw_line(Vector2(640, 55), Vector2(640, 665), Color.WHITE, 3.0)
    draw_arc(Vector2(640, 360), 92, 0, TAU, 64, Color.WHITE, 3.0)
    draw_circle(Vector2(640, 360), 5, Color.WHITE)
    draw_rect(Rect2(70, 235, 145, 250), Color.WHITE, false, 3.0)
    draw_rect(Rect2(1065, 235, 145, 250), Color.WHITE, false, 3.0)
    draw_rect(Rect2(70, 300, 48, 120), Color.WHITE, false, 3.0)
    draw_rect(Rect2(1162, 300, 48, 120), Color.WHITE, false, 3.0)
    draw_rect(Rect2(35, 300, 35, 120), Color("#d9e6e0"), false, 4.0)
    draw_rect(Rect2(1210, 300, 35, 120), Color("#d9e6e0"), false, 4.0)
    _draw_player_marker(player, Color("#168fe5"), 9, true)
    _draw_player_marker(opponent, Color("#df4545"), 10, false)
    for i in range(teammates.size()):
        _draw_player_marker(teammates[i], Color("#1686d4"), i + 2, false)
    for i in range(rivals.size()):
        _draw_player_marker(rivals[i], Color("#c93636"), i + 2, false)
    draw_rect(Rect2(92, keeper_home.y - 25, 26, 50), Color("#f4d35e"))
    draw_rect(Rect2(1162, keeper_away.y - 25, 26, 50), Color("#f4d35e"))
    draw_circle(ball, 11, Color.WHITE)
    draw_circle(ball, 11, Color.BLACK, false, 2.0)
    draw_rect(PASS_BUTTON, Color("#14523a"))
    draw_rect(PASS_BUTTON, Color("#a3f0c7"), false, 3.0)
    draw_string(ThemeDB.fallback_font, Vector2(990, 613), "PASS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    draw_rect(SHOOT_BUTTON, Color("#123a66"))
    draw_rect(SHOOT_BUTTON, Color("#8fd4ff"), false, 3.0)
    draw_string(ThemeDB.fallback_font, Vector2(1105, 613), "SHOOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    draw_rect(Rect2(460, 12, 360, 38), Color(0, 0, 0, 0.65))
    draw_string(ThemeDB.fallback_font, Vector2(540, 39), "%d  -  %d" % [score_home, score_away], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(835, 39), "%02d:%02d" % [int(match_seconds) / 60, int(match_seconds) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(90, 700), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
    if show_team_select:
        # Main dashboard - premium dark stadium presentation.
        draw_rect(Rect2(0, 0, 1280, 720), Color("#07111f"))
        for i in range(12):
            var glow_x := 80.0 + i * 105.0
            draw_line(Vector2(glow_x, 0), Vector2(glow_x + 180, 720), Color(0.12, 0.42, 0.72, 0.055), 2.0)
        draw_circle(Vector2(1040, 90), 190, Color(0.05, 0.24, 0.38, 0.20))
        draw_rect(Rect2(0, 0, 1280, 82), Color("#0d1b2b"))
        draw_line(Vector2(0, 82), Vector2(1280, 82), Color("#244563"), 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(48, 52), "FL", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#62c7ff"))
        draw_string(ThemeDB.fallback_font, Vector2(105, 48), "FOOTBALL LEGENDS 27", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(105, 68), "THE NEXT GENERATION OF FOOTBALL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#83a9c7"))
        draw_rect(Rect2(1000, 20, 230, 42), Color("#1b3046"))
        draw_rect(Rect2(1000, 20, 230, 42), Color("#3b7198"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(1025, 48), "COINS  " + str(coins) + "  ◉", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#f5d76e"))

        draw_string(ThemeDB.fallback_font, Vector2(55, 135), "WELCOME BACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#78bce9"))
        draw_string(ThemeDB.fallback_font, Vector2(55, 184), "BUILD YOUR", HORIZONTAL_ALIGNMENT_LEFT, -1, 39, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(55, 228), "LEGENDARY CLUB", HORIZONTAL_ALIGNMENT_LEFT, -1, 39, Color("#f5d76e"))
        draw_string(ThemeDB.fallback_font, Vector2(58, 265), "Choose your side and take the pitch.", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#a9bfd2"))

        # Match setup panel
        draw_rect(Rect2(50, 315, 770, 335), Color("#102338"))
        draw_rect(Rect2(50, 315, 770, 335), Color("#2e5a7b"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(85, 360), "QUICK MATCH", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(85, 395), "SELECT YOUR TEAMS", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#84bde4"))
        draw_rect(Rect2(95, 425, 285, 130), Color("#173c5b"))
        draw_rect(Rect2(95, 425, 285, 130), Color("#4b91c1"), false, 2.0)
        draw_rect(Rect2(485, 425, 285, 130), Color("#482c39"))
        draw_rect(Rect2(485, 425, 285, 130), Color("#b75b69"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(120, 455), "HOME", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#82cfff"))
        draw_string(ThemeDB.fallback_font, Vector2(510, 455), "AWAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ff9da8"))
        draw_rect(Rect2(115, 470, 52, 55), Color("#244f70"))
        draw_rect(Rect2(305, 470, 52, 55), Color("#244f70"))
        draw_rect(Rect2(505, 470, 52, 55), Color("#703b48"))
        draw_rect(Rect2(695, 470, 52, 55), Color("#703b48"))
        draw_string(ThemeDB.fallback_font, Vector2(134, 508), "<", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(324, 508), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(524, 508), "<", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(714, 508), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(185, 507), TEAM_NAMES[home_team_index], HORIZONTAL_ALIGNMENT_CENTER, 115, 20, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(575, 507), TEAM_NAMES[away_team_index], HORIZONTAL_ALIGNMENT_CENTER, 115, 20, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(415, 510), "VS", HORIZONTAL_ALIGNMENT_CENTER, 60, 24, Color("#f5d76e"))
        draw_rect(START_MATCH_BUTTON, Color("#087f58"))
        draw_rect(START_MATCH_BUTTON, Color("#64e0b1"), false, 3.0)
        draw_string(ThemeDB.fallback_font, Vector2(555, 568), "KICK OFF  >", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color.WHITE)

        # Club and market card
        draw_rect(Rect2(860, 145, 370, 505), Color("#102338"))
        draw_rect(Rect2(860, 145, 370, 505), Color("#2e5a7b"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(895, 190), "YOUR FOOTBALL WORLD", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(895, 230), "Manage your squad, sign stars", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#9bb8ce"))
        draw_string(ThemeDB.fallback_font, Vector2(895, 252), "and open player packs.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#9bb8ce"))
        draw_rect(SHOP_BUTTON, Color("#1b4263"))
        draw_rect(SHOP_BUTTON, Color("#69bce9"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(925, 468), "PLAYER SHOP  >", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
        draw_rect(Rect2(895, 515, 300, 76), Color("#1a3046"))
        draw_string(ThemeDB.fallback_font, Vector2(920, 545), "CLUB STATUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#79c6f3"))
        draw_string(ThemeDB.fallback_font, Vector2(920, 575), str(shop_inventory.size()) + " PLAYERS  |  " + str(coins) + " COINS", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(55, 690), "FOOTBALL LEGENDS 27  |  EARLY PLAYABLE PROTOTYPE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#617d95"))
    if show_shop:
        _draw_shop_screen()

func _draw_player_marker(pos: Vector2, kit_color: Color, shirt_number: int, selected: bool) -> void:
    # Small top-down footballer marker with shadow, kit, head and squad number.
    draw_circle(pos + Vector2(2, 8), 15, Color(0, 0, 0, 0.30))
    if selected:
        draw_arc(pos, 24, 0.0, TAU, 40, Color("#f5d76e"), 3.0)
    draw_line(pos + Vector2(-7, 8), pos + Vector2(-10, 18), Color("#e9edf2"), 4.0)
    draw_line(pos + Vector2(7, 8), pos + Vector2(10, 18), Color("#e9edf2"), 4.0)
    var shirt := PackedVector2Array([
        pos + Vector2(-12, -8),
        pos + Vector2(-8, -15),
        pos + Vector2(8, -15),
        pos + Vector2(12, -8),
        pos + Vector2(9, 9),
        pos + Vector2(-9, 9)
    ])
    draw_colored_polygon(shirt, kit_color)
    draw_polyline(PackedVector2Array([
        pos + Vector2(-12, -8),
        pos + Vector2(-8, -15),
        pos + Vector2(8, -15),
        pos + Vector2(12, -8)
    ]), Color(0.92, 0.96, 1.0), 2.0)
    draw_circle(pos + Vector2(0, -21), 7, Color("#e8bd98"))
    draw_circle(pos + Vector2(0, -21), 7, Color("#fff1df"), false, 1.0)
    draw_string(ThemeDB.fallback_font, pos + Vector2(-5, 3), str(shirt_number), HORIZONTAL_ALIGNMENT_LEFT, 12, 10, Color.WHITE)

func _lineup_positions() -> Array:
    var points: Array = [Vector2(150, 390)]
    if formation_index == 0:
        points.append_array([Vector2(330, 230), Vector2(330, 335), Vector2(330, 445), Vector2(330, 550), Vector2(535, 300), Vector2(535, 420), Vector2(680, 360), Vector2(850, 245), Vector2(930, 390), Vector2(850, 535)])
    elif formation_index == 1:
        points.append_array([Vector2(330, 230), Vector2(330, 335), Vector2(330, 445), Vector2(330, 550), Vector2(510, 320), Vector2(510, 430), Vector2(690, 250), Vector2(690, 360), Vector2(690, 470), Vector2(900, 390)])
    else:
        points.append_array([Vector2(330, 230), Vector2(330, 335), Vector2(330, 445), Vector2(330, 550), Vector2(540, 230), Vector2(540, 335), Vector2(540, 445), Vector2(540, 550), Vector2(850, 315), Vector2(850, 465)])
    return points

func _draw_lineup_screen() -> void:
    draw_rect(Rect2(0, 0, 1280, 720), Color("#071522"))
    draw_string(ThemeDB.fallback_font, Vector2(430, 75), "TEAM MANAGEMENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("#f5d76e"))
    draw_string(ThemeDB.fallback_font, Vector2(150, 115), TEAM_NAMES[home_team_index] + "  |  STARTING XI", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    var button_x := [170, 450, 730]
    for i in range(FORMATIONS.size()):
        var r := Rect2(button_x[i], 155, 250, 58)
        draw_rect(r, Color("#176b50") if formation_index == i else Color("#20364b"))
        draw_rect(r, Color("#b5f3d3") if formation_index == i else Color("#60778b"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(button_x[i] + 88, 192), FORMATIONS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
    draw_rect(Rect2(100, 235, 850, 355), Color("#176b45"))
    draw_rect(Rect2(100, 235, 850, 355), Color("#dcefe5"), false, 3.0)
    draw_line(Vector2(525, 235), Vector2(525, 590), Color("#dcefe5"), 2.0)
    draw_arc(Vector2(525, 412), 55, 0, TAU, 48, Color("#dcefe5"), 2.0)
    var points := _lineup_positions()
    for i in range(points.size()):
        var p: Vector2 = points[i]
        draw_circle(p, 25, Color("#f5d76e") if i == selected_player_index else Color("#168de0"))
        draw_circle(p, 25, Color.WHITE, false, 2.0)
        draw_string(ThemeDB.fallback_font, p + Vector2(-7, 7), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#071522"))
        draw_string(ThemeDB.fallback_font, p + Vector2(-45, 43), lineup_names[i], HORIZONTAL_ALIGNMENT_CENTER, 90, 13, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(990, 260), "PLAYER DETAILS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f5d76e"))
    draw_string(ThemeDB.fallback_font, Vector2(990, 315), lineup_names[selected_player_index], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(990, 355), "Position: " + ("GK" if selected_player_index == 0 else "Outfield"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#b8c9d8"))
    draw_string(ThemeDB.fallback_font, Vector2(990, 390), "Rating: " + str(88 - selected_player_index % 7), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#b8c9d8"))
    draw_string(ThemeDB.fallback_font, Vector2(990, 455), "SUBSTITUTES", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#f5d76e"))
    for i in range(bench_names.size()):
        draw_string(ThemeDB.fallback_font, Vector2(990, 490 + i * 25), str(i + 1) + ". " + bench_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
    draw_rect(BENCH_SWAP_BUTTON, Color("#244f70"))
    draw_rect(BENCH_SWAP_BUTTON, Color("#8dcfff"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(925, 646), "SWAP WITH BENCH", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
    draw_rect(LINEUP_START_BUTTON, Color("#147a4b"))
    draw_rect(LINEUP_START_BUTTON, Color("#a4f0c4"), false, 3.0)
    draw_string(ThemeDB.fallback_font, Vector2(565, 660), "CONFIRM & PLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

func _setup_match_teams() -> void:
    var home_points := _match_formation_positions(false)
    var away_points := _match_formation_positions(true)
    teammates.clear()
    rivals.clear()
    for i in range(10):
        teammates.append(home_points[i])
        rivals.append(away_points[i])
    player = home_points[10]
    opponent = away_points[10]
    keeper_home = Vector2(105, 360)
    keeper_away = Vector2(1175, 360)

func _match_formation_positions(mirror: bool) -> Array:
    var screen_points := _lineup_positions()
    var result: Array = []
    for point in screen_points:
        var x: float = 100.0 + (point.x - 100.0) * 0.62
        var y: float = 55.0 + (point.y - 235.0) * 1.72
        if mirror:
            x = 1280.0 - x
        result.append(_inside_field(Vector2(x, y)))
    return result

func _handle_shop_tap(pos: Vector2) -> void:
    if SHOP_BACK_BUTTON.has_point(pos):
        show_shop = false
    elif DAILY_REWARD_BUTTON.has_point(pos):
        _claim_daily_reward()
    elif PACK_BASIC_BUTTON.has_point(pos):
        _open_player_pack(100, 78, 85, "Basic Pack")
    elif PACK_RARE_BUTTON.has_point(pos):
        _open_player_pack(1600, 82, 90, "Rare Pack")
    elif PACK_LEGEND_BUTTON.has_point(pos):
        _open_player_pack(3200, 88, 95, "Legend Pack")
    elif Rect2(180, 430, 610, 58).has_point(pos):
        selected_market_player = 0
    elif Rect2(180, 495, 610, 58).has_point(pos):
        selected_market_player = min(1, market_players.size() - 1)
    elif Rect2(180, 560, 610, 58).has_point(pos):
        selected_market_player = min(2, market_players.size() - 1)
    elif MARKET_BUY_BUTTON.has_point(pos):
        _buy_market_player()
    elif MARKET_SELL_BUTTON.has_point(pos):
        _sell_inventory_player()
    queue_redraw()

func _claim_daily_reward() -> void:
    if reward_claimed:
        shop_notice = "Daily reward already claimed this session."
        return
    coins += 50
    reward_claimed = true
    shop_notice = "Daily reward claimed: +50 COINS!"

func _open_player_pack(cost: int, min_rating: int, max_rating: int, pack_name: String) -> void:
    if coins < cost:
        shop_notice = "Not enough ABDO COINS!"
        return
    coins -= cost
    var rating := randi_range(min_rating, max_rating)
    var names := ["Adel", "Hassan", "Fares", "Mostafa", "Seif", "Hamza", "Adam", "Ziad"]
    var new_player := {"name": names[randi_range(0, names.size() - 1)] + " " + str(randi_range(10, 99)), "rating": rating, "price": rating * 25}
    shop_inventory.append(new_player)
    shop_notice = pack_name + " opened! You got " + str(new_player.name) + " (" + str(rating) + ")"
    
func _buy_market_player() -> void:
    if market_players.is_empty():
        shop_notice = "No players available."
        return
    var item: Dictionary = market_players[selected_market_player]
    if coins < int(item.price):
        shop_notice = "Not enough ABDO COINS!"
        return
    coins -= int(item.price)
    shop_inventory.append(item.duplicate(true))
    shop_notice = "Signed " + str(item.name) + "!"
    market_players.remove_at(selected_market_player)
    selected_market_player = 0 if market_players.is_empty() else mini(selected_market_player, market_players.size() - 1)

func _sell_inventory_player() -> void:
    if shop_inventory.size() <= 1:
        shop_notice = "Keep at least one player in your squad."
        return
    var item: Dictionary = shop_inventory.pop_back()
    var sale_value := int(item.price) * 7 / 10
    coins += sale_value
    shop_notice = "Sold " + str(item.name) + " for " + str(sale_value) + " COINS."

func _draw_shop_screen() -> void:
    draw_rect(Rect2(0, 0, 1280, 720), Color("#071522"))
    draw_rect(SHOP_BACK_BUTTON, Color("#263f68"))
    draw_rect(SHOP_BACK_BUTTON, Color("#8dcfff"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(78, 70), "BACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(370, 90), "PLAYER MARKET & PACKS", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("#f5d76e"))
    draw_string(ThemeDB.fallback_font, Vector2(850, 145), "COINS: " + str(coins) + "  ◉", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#f5d76e"))
    draw_rect(DAILY_REWARD_BUTTON, Color("#176b50") if not reward_claimed else Color("#394653"))
    draw_rect(DAILY_REWARD_BUTTON, Color("#a4f0c4") if not reward_claimed else Color("#82909c"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(878, 184), "CLAIM +50 COINS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(190, 175), "OPEN A PACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    var pack_rects := [PACK_BASIC_BUTTON, PACK_RARE_BUTTON, PACK_LEGEND_BUTTON]
    var pack_names := ["BASIC PACK", "RARE PACK", "LEGEND PACK"]
    var pack_costs := ["100 COINS ◉", "1600 COINS ◉", "3200 COINS ◉"]
    for i in range(pack_rects.size()):
        draw_rect(pack_rects[i], Color("#24415e") if i != 2 else Color("#614a25"))
        draw_rect(pack_rects[i], Color("#8dcfff") if i != 2 else Color("#f5d76e"), false, 3.0)
        draw_string(ThemeDB.fallback_font, Vector2(pack_rects[i].position.x + 45, 245), pack_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(pack_rects[i].position.x + 65, 275), pack_costs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f5d76e"))
    draw_string(ThemeDB.fallback_font, Vector2(180, 385), "TRANSFER MARKET - SELECT A PLAYER", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    for i in range(market_players.size()):
        var item: Dictionary = market_players[i]
        var y := 410 + i * 65
        draw_rect(Rect2(180, y, 610, 58), Color("#20364b") if i != selected_market_player else Color("#315b79"))
        draw_string(ThemeDB.fallback_font, Vector2(200, y + 36), str(item.name) + "   OVR " + str(item.rating) + "   " + str(item.price) + " ◉", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(850, 410), "YOUR SQUAD: " + str(shop_inventory.size()) + " players", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#9ed6ff"))
    draw_rect(MARKET_BUY_BUTTON, Color("#147a4b"))
    draw_rect(MARKET_BUY_BUTTON, Color("#a4f0c4"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(910, 562), "BUY SELECTED", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    draw_rect(MARKET_SELL_BUTTON, Color("#7a3b35"))
    draw_rect(MARKET_SELL_BUTTON, Color("#ffb09f"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(910, 637), "SELL LAST PLAYER", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(180, 665), shop_notice, HORIZONTAL_ALIGNMENT_LEFT, 1100, 18, Color("#f5d76e"))
