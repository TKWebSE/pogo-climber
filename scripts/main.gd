extends Node2D

const SCREEN_WIDTH: float = 960.0
const SCREEN_HEIGHT: float = 540.0
const FLOOR_Y: float = 500.0
const PLAYER_RADIUS: float = 14.0
const POGO_LENGTH: float = 34.0
const GRAVITY: float = 1350.0
const NORMAL_BOUNCE_SPEED: float = 520.0
const MAX_BOUNCE_SPEED: float = 1050.0
const FALL_TO_BOUNCE: float = 0.72
const AIR_ACCEL: float = 620.0
const MAX_HORIZONTAL_SPEED: float = 320.0
const HIGH_SPEED_THRESHOLD: float = 650.0
const HIGH_SPEED_CONTROL_FACTOR: float = 0.45
const HORIZONTAL_DAMPING: float = 0.992
const ROOM_SWITCH_MARGIN: float = 20.0

var player_pos: Vector2 = Vector2(180, FLOOR_Y - PLAYER_RADIUS - POGO_LENGTH)
var velocity: Vector2 = Vector2(0, -NORMAL_BOUNCE_SPEED)
var platforms: Array[Rect2] = []
var previous_bottom: float = 0.0
var best_height: float = 0.0
var camera_y: float = 0.0
var current_room: int = 0
var input_axis: float = 0.0

func _ready() -> void:
    # Very easy prototype course. The purpose is to test pogo feel, not player skill.
    platforms = [
        Rect2(0, FLOOR_Y, SCREEN_WIDTH, 40),
        Rect2(120, 420, 700, 24),
        Rect2(40, 340, 700, 24),
        Rect2(180, 260, 700, 24),
        Rect2(60, 180, 700, 24),
        Rect2(180, 100, 700, 24),
        Rect2(80, 20, 700, 24),
        Rect2(160, -60, 700, 24),
        Rect2(40, -140, 700, 24),
        Rect2(180, -220, 700, 24),
        Rect2(60, -300, 700, 24),
        Rect2(180, -380, 700, 24),
        Rect2(80, -460, 700, 24),
        Rect2(160, -540, 700, 24),
        Rect2(80, -620, 620, 24),
        Rect2(220, -700, 620, 24),
        Rect2(80, -780, 620, 24),
        Rect2(220, -860, 620, 24),
        Rect2(80, -940, 620, 24),
        Rect2(0, -1020, 520, 24),
        Rect2(540, -1100, 380, 24),
        Rect2(300, -1180, 600, 24),
        Rect2(80, -1260, 650, 24),
        Rect2(220, -1340, 650, 24),
        Rect2(100, -1420, 760, 24),
    ]
    previous_bottom = _bottom()
    queue_redraw()

func _physics_process(delta: float) -> void:
    input_axis = Input.get_axis("ui_left", "ui_right")
    var control: float = 1.0
    if absf(velocity.y) > HIGH_SPEED_THRESHOLD:
        control = HIGH_SPEED_CONTROL_FACTOR

    velocity.x += input_axis * AIR_ACCEL * control * delta
    velocity.x = clampf(velocity.x, -MAX_HORIZONTAL_SPEED, MAX_HORIZONTAL_SPEED)
    velocity.x *= HORIZONTAL_DAMPING
    velocity.y += GRAVITY * delta

    previous_bottom = _bottom()
    player_pos += velocity * delta

    _resolve_world_bounds()
    _resolve_platforms()
    _update_camera()

    best_height = maxf(best_height, FLOOR_Y - player_pos.y)
    queue_redraw()

func _bottom() -> float:
    return player_pos.y + PLAYER_RADIUS + POGO_LENGTH

func _resolve_platforms() -> void:
    var bottom: float = _bottom()
    for platform: Rect2 in platforms:
        var horizontal_hit: bool = player_pos.x + PLAYER_RADIUS > platform.position.x and player_pos.x - PLAYER_RADIUS < platform.end.x

        if velocity.y > 0.0 and horizontal_hit and previous_bottom <= platform.position.y and bottom >= platform.position.y:
            player_pos.y = platform.position.y - PLAYER_RADIUS - POGO_LENGTH
            var impact_speed: float = velocity.y
            var bounce_speed: float = maxf(NORMAL_BOUNCE_SPEED, impact_speed * FALL_TO_BOUNCE)
            velocity.y = -minf(bounce_speed, MAX_BOUNCE_SPEED)
            return

        var head_now: float = player_pos.y - PLAYER_RADIUS
        var head_prev: float = head_now - velocity.y * get_physics_process_delta_time()
        if velocity.y < 0.0 and horizontal_hit and head_prev >= platform.end.y and head_now <= platform.end.y:
            player_pos.y = platform.end.y + PLAYER_RADIUS
            velocity.y = 80.0
            return

func _resolve_world_bounds() -> void:
    if player_pos.x < PLAYER_RADIUS:
        player_pos.x = PLAYER_RADIUS
        velocity.x = absf(velocity.x) * 0.55
    elif player_pos.x > SCREEN_WIDTH - PLAYER_RADIUS:
        player_pos.x = SCREEN_WIDTH - PLAYER_RADIUS
        velocity.x = -absf(velocity.x) * 0.55

    if player_pos.y > FLOOR_Y + 120.0:
        player_pos = Vector2(180, FLOOR_Y - PLAYER_RADIUS - POGO_LENGTH)
        velocity = Vector2(0, -NORMAL_BOUNCE_SPEED)
        current_room = 0
        camera_y = 0.0

func _update_camera() -> void:
    # Jump King-style room camera.
    # The camera NEVER follows the player's jump. It stays perfectly still inside a room.
    # Only after the player clearly crosses the top/bottom edge does the view snap exactly
    # one screen to the next room. The margin prevents rapid flickering near a boundary.
    var player_screen_y: float = player_pos.y - camera_y

    if player_screen_y < -ROOM_SWITCH_MARGIN:
        current_room += 1
        camera_y = -float(current_room) * SCREEN_HEIGHT
    elif player_screen_y > SCREEN_HEIGHT + ROOM_SWITCH_MARGIN and current_room > 0:
        current_room -= 1
        camera_y = -float(current_room) * SCREEN_HEIGHT

func _world_to_screen(point: Vector2) -> Vector2:
    return point - Vector2(0, camera_y)

func _world_rect_to_screen(rect: Rect2) -> Rect2:
    return Rect2(rect.position - Vector2(0, camera_y), rect.size)

func _draw() -> void:
    for platform: Rect2 in platforms:
        var screen_rect: Rect2 = _world_rect_to_screen(platform)
        if screen_rect.end.y >= -40.0 and screen_rect.position.y <= SCREEN_HEIGHT + 40.0:
            draw_rect(screen_rect, Color(0.72, 0.74, 0.78), true)

    var goal_pos: Vector2 = _world_to_screen(Vector2(450, -1460))
    draw_string(ThemeDB.fallback_font, goal_pos, "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.9, 0.45))

    var player_screen: Vector2 = _world_to_screen(player_pos)
    var lean: float = input_axis * 8.0
    var body_top: Vector2 = player_screen + Vector2(lean, -30)
    draw_circle(body_top, 10, Color(0.95, 0.82, 0.58))
    draw_line(body_top + Vector2(0, 10), player_screen + Vector2(0, 12), Color.WHITE, 5)
    draw_line(player_screen + Vector2(-18, -3), player_screen + Vector2(18, -3), Color.WHITE, 4)

    var shaft_top: Vector2 = player_screen + Vector2(0, 10)
    var shaft_bottom: Vector2 = player_screen + Vector2(0, PLAYER_RADIUS + POGO_LENGTH)
    draw_line(shaft_top, shaft_bottom, Color(0.9, 0.9, 0.95), 4)
    var spring_start: float = player_screen.y + 18.0
    for i: int in range(6):
        var y1: float = spring_start + i * 5.0
        var y2: float = y1 + 5.0
        var x1: float = -7.0 if i % 2 == 0 else 7.0
        var x2: float = -x1
        draw_line(Vector2(player_screen.x + x1, y1), Vector2(player_screen.x + x2, y2), Color(0.85, 0.85, 0.9), 2)

    draw_string(ThemeDB.fallback_font, Vector2(18, 28), "POGO CLIMBER PROTOTYPE v0.6", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(18, 52), "LEFT / RIGHT only  |  Jump King-style fixed rooms", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
    draw_string(ThemeDB.fallback_font, Vector2(18, 76), "Height: %d   Best: %d" % [int(FLOOR_Y - player_pos.y), int(best_height)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
