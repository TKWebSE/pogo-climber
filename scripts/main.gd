extends Node2D

const PLAYER_RADIUS: float = 14.0
const POGO_LENGTH: float = 34.0
const GRAVITY: float = 1350.0
const NORMAL_BOUNCE_SPEED: float = 520.0
const MAX_BOUNCE_SPEED: float = 1050.0
const FALL_TO_BOUNCE: float = 0.72
const AIR_ACCEL: float = 560.0
const MAX_HORIZONTAL_SPEED: float = 300.0
const HIGH_SPEED_THRESHOLD: float = 650.0
const HIGH_SPEED_CONTROL_FACTOR: float = 0.35
const HORIZONTAL_DAMPING: float = 0.992

var player_pos: Vector2 = Vector2(180, 390)
var velocity: Vector2 = Vector2(0, -NORMAL_BOUNCE_SPEED)
var platforms: Array[Rect2] = []
var previous_bottom: float = 0.0
var best_height: float = 0.0

func _ready() -> void:
    platforms = [
        Rect2(40, 470, 430, 30),
        Rect2(520, 420, 210, 24),
        Rect2(300, 340, 180, 22),
        Rect2(610, 270, 230, 22),
        Rect2(380, 195, 170, 22),
        Rect2(120, 125, 190, 22),
        # Rat-guard style overhang: kills a reckless high bounce.
        Rect2(315, 80, 250, 18),
    ]
    previous_bottom = _bottom()
    queue_redraw()

func _physics_process(delta: float) -> void:
    var input_axis: float = Input.get_axis("ui_left", "ui_right")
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

    best_height = maxf(best_height, 470.0 - player_pos.y)
    queue_redraw()

func _bottom() -> float:
    return player_pos.y + PLAYER_RADIUS + POGO_LENGTH

func _resolve_platforms() -> void:
    var bottom: float = _bottom()
    for platform: Rect2 in platforms:
        var horizontal_hit: bool = player_pos.x + PLAYER_RADIUS > platform.position.x and player_pos.x - PLAYER_RADIUS < platform.end.x

        # Landing: only collide with the top while falling. The pogo rebounds immediately.
        if velocity.y > 0.0 and horizontal_hit and previous_bottom <= platform.position.y and bottom >= platform.position.y:
            player_pos.y = platform.position.y - PLAYER_RADIUS - POGO_LENGTH
            var impact_speed: float = velocity.y
            var bounce_speed: float = maxf(NORMAL_BOUNCE_SPEED, impact_speed * FALL_TO_BOUNCE)
            velocity.y = -minf(bounce_speed, MAX_BOUNCE_SPEED)
            return

        # Head collision. Overhangs/ceilings remove upward momentum instead of giving it back.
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
    elif player_pos.x > 960.0 - PLAYER_RADIUS:
        player_pos.x = 960.0 - PLAYER_RADIUS
        velocity.x = -absf(velocity.x) * 0.55

    # Prototype safety floor. Falling is punished by lost height, not death.
    if player_pos.y > 620.0:
        player_pos = Vector2(180, 390)
        velocity = Vector2(0, -NORMAL_BOUNCE_SPEED)

func _draw() -> void:
    # Platforms
    for platform: Rect2 in platforms:
        draw_rect(platform, Color(0.72, 0.74, 0.78), true)

    # Pogo rider: deliberately primitive prototype art.
    var body_top: Vector2 = player_pos + Vector2(0, -30)
    draw_circle(body_top, 10, Color(0.95, 0.82, 0.58))
    draw_line(body_top + Vector2(0, 10), player_pos + Vector2(0, 12), Color.WHITE, 5)
    draw_line(player_pos + Vector2(-18, -3), player_pos + Vector2(18, -3), Color.WHITE, 4)

    # Pogo shaft and spring.
    var shaft_top: Vector2 = player_pos + Vector2(0, 10)
    var shaft_bottom: Vector2 = player_pos + Vector2(0, PLAYER_RADIUS + POGO_LENGTH)
    draw_line(shaft_top, shaft_bottom, Color(0.9, 0.9, 0.95), 4)
    var spring_start: float = player_pos.y + 18.0
    for i: int in range(6):
        var y1: float = spring_start + i * 5.0
        var y2: float = y1 + 5.0
        var x1: float = -7.0 if i % 2 == 0 else 7.0
        var x2: float = -x1
        draw_line(Vector2(player_pos.x + x1, y1), Vector2(player_pos.x + x2, y2), Color(0.85, 0.85, 0.9), 2)

    # Tiny prototype HUD.
    draw_string(ThemeDB.fallback_font, Vector2(18, 28), "POGO CLIMBER PROTOTYPE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(18, 52), "LEFT / RIGHT only  |  landing = automatic bounce", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
    draw_string(ThemeDB.fallback_font, Vector2(18, 76), "Height: %d   Best: %d" % [int(470.0 - player_pos.y), int(best_height)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
