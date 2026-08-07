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
const AIR_ACCEL: float = 500.0
const AIR_BRAKE_ACCEL: float = 900.0
const AIR_DRAG: float = 45.0
const MAX_HORIZONTAL_SPEED: float = 280.0
const HIGH_SPEED_THRESHOLD: float = 650.0
const HIGH_SPEED_CONTROL_FACTOR: float = 0.45
const CAMERA_FOLLOW_Y: float = 310.0
const CAMERA_LERP_SPEED: float = 4.0
const LANDING_CENTER_INFLUENCE: float = 0.55
const CENTER_BOUNCE_BONUS: float = 45.0
const HARD_LANDING_SPEED: float = 650.0

var player_pos: Vector2 = Vector2(180, FLOOR_Y - PLAYER_RADIUS - POGO_LENGTH)
var velocity: Vector2 = Vector2(0, -NORMAL_BOUNCE_SPEED)
var platforms: Array[Rect2] = []
var previous_bottom: float = 0.0
var best_height: float = 0.0
var camera_y: float = 0.0
var input_axis: float = 0.0
var spring_squash: float = 0.0
var landing_flash: float = 0.0
var last_impact_speed: float = 0.0
var last_landing_quality: float = 1.0

func _ready() -> void:
	# 序盤は階段で操作を覚え、中盤から切り返しと分岐を少しずつ加える。
	# 足場は十分に広く保ち、精密操作より横速度と着地点の選択を試す構成にする。
	platforms = [
		Rect2(0, FLOOR_Y, SCREEN_WIDTH, 40),

		# 1画面目：短い入力と逆入力ブレーキを覚える練習階段。
		Rect2(40, 430, 600, 24),
		Rect2(90, 360, 600, 24),
		Rect2(140, 290, 600, 24),
		Rect2(190, 220, 600, 24),
		Rect2(240, 150, 600, 24),
		Rect2(290, 80, 600, 24),
		Rect2(330, 10, 590, 24),

		# 2画面目：大きく切り返すS字区間。中央着地で速度を消すと安定する。
		Rect2(260, -65, 620, 24),
		Rect2(150, -140, 620, 24),
		Rect2(40, -215, 620, 24),
		Rect2(130, -290, 600, 24),
		Rect2(240, -365, 600, 24),
		Rect2(330, -440, 580, 24),

		# 広い踊り場で一度リズムを整え、大落下からの復帰地点にもする。
		Rect2(80, -515, 800, 24),

		# 同じ高さに二つの足場を置く分岐。左は広い安全ルート、右は次の段へ近い。
		Rect2(30, -590, 500, 24),
		Rect2(610, -590, 310, 24),
		Rect2(80, -665, 540, 24),
		Rect2(550, -665, 370, 24),
		Rect2(170, -740, 620, 24),
		Rect2(280, -815, 620, 24),
		Rect2(170, -890, 620, 24),
		Rect2(60, -965, 620, 24),

		# 3画面目：広いネズミ返し。大反発の直進を止め、右側へ回り込ませる。
		Rect2(0, -1040, 700, 24),
		Rect2(640, -1115, 280, 24),
		Rect2(500, -1190, 400, 24),
		Rect2(350, -1265, 500, 24),
		Rect2(200, -1340, 600, 24),

		# ゴール前は再び広い階段に戻し、最後を安定して登り切れるようにする。
		Rect2(90, -1415, 680, 24),
		Rect2(180, -1490, 700, 24),
	]
	previous_bottom = _bottom()
	queue_redraw()

func _physics_process(delta: float) -> void:
	input_axis = Input.get_axis("ui_left", "ui_right")
	var control: float = 1.0
	if absf(velocity.y) > HIGH_SPEED_THRESHOLD:
		control = HIGH_SPEED_CONTROL_FACTOR

	# 進行方向と逆の入力は強いブレーキとして扱う。
	# 加速と減速に差を付け、短い切り返しで着地点を狙いやすくする。
	var horizontal_accel: float = AIR_ACCEL
	if input_axis != 0.0 and velocity.x != 0.0 and signf(input_axis) != signf(velocity.x):
		horizontal_accel = AIR_BRAKE_ACCEL
	velocity.x += input_axis * horizontal_accel * control * delta
	velocity.x = clampf(velocity.x, -MAX_HORIZONTAL_SPEED, MAX_HORIZONTAL_SPEED)
	if input_axis == 0.0:
		velocity.x = move_toward(velocity.x, 0.0, AIR_DRAG * delta)
	velocity.y += GRAVITY * delta

	previous_bottom = _bottom()
	player_pos += velocity * delta

	_resolve_world_bounds()
	_resolve_platforms()
	_update_camera(delta)

	spring_squash = move_toward(spring_squash, 0.0, delta * 5.0)
	landing_flash = move_toward(landing_flash, 0.0, delta * 3.0)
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
			last_impact_speed = impact_speed
			spring_squash = clampf(impact_speed / MAX_BOUNCE_SPEED, 0.25, 1.0)
			landing_flash = spring_squash

			# 足場中央への着地ではホッピングが少し安定し、横方向の速度が弱まる。
			# 足場の端へ着地した場合は横方向の勢いを多く残す。
			# 操作ボタンを増やさず、着地点を狙う意味を持たせる仕組み。
			var platform_center: float = platform.position.x + platform.size.x * 0.5
			var half_width: float = maxf(platform.size.x * 0.5, 1.0)
			var center_distance: float = clampf(absf(player_pos.x - platform_center) / half_width, 0.0, 1.0)
			last_landing_quality = 1.0 - center_distance
			var straighten: float = LANDING_CENTER_INFLUENCE * last_landing_quality
			velocity.x *= 1.0 - straighten

			# 中央着地では次のホップを少し高くし、狙って成功した手応えを作る。
			# 端ではボーナスを減らし、代わりに横方向の勢いを多く維持する。
			var bounce_speed: float = maxf(NORMAL_BOUNCE_SPEED, impact_speed * FALL_TO_BOUNCE)
			bounce_speed += CENTER_BOUNCE_BONUS * last_landing_quality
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
		camera_y = 0.0

func _update_camera(delta: float) -> void:
	# プレイヤーを画面中央へ固定せず、少し遅れて上下に追従する。
	# 落下時も同じ速度で追うため、失った高度を画面上で確認できる。
	var target_y: float = minf(0.0, player_pos.y - CAMERA_FOLLOW_Y)
	var follow_weight: float = clampf(CAMERA_LERP_SPEED * delta, 0.0, 1.0)
	camera_y = lerpf(camera_y, target_y, follow_weight)

func _world_to_screen(point: Vector2) -> Vector2:
	return point - Vector2(0, camera_y)

func _world_rect_to_screen(rect: Rect2) -> Rect2:
	return Rect2(rect.position - Vector2(0, camera_y), rect.size)

func _draw() -> void:
	for platform: Rect2 in platforms:
		var screen_rect: Rect2 = _world_rect_to_screen(platform)
		if screen_rect.end.y >= -40.0 and screen_rect.position.y <= SCREEN_HEIGHT + 40.0:
			draw_rect(screen_rect, Color(0.72, 0.74, 0.78), true)

	var goal_pos: Vector2 = _world_to_screen(Vector2(450, -1530))
	draw_string(ThemeDB.fallback_font, goal_pos, "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.9, 0.45))

	var player_screen: Vector2 = _world_to_screen(player_pos)
	var lean: float = clampf(velocity.x / MAX_HORIZONTAL_SPEED, -1.0, 1.0) * 12.0
	var squash_px: float = spring_squash * 14.0
	var body_top: Vector2 = player_screen + Vector2(lean, -30 + squash_px * 0.35)

	# カメラを揺らさず、着地時の小さな波紋で強い衝撃を伝える。
	if landing_flash > 0.05:
		draw_arc(player_screen + Vector2(0, POGO_LENGTH), 18.0 + landing_flash * 18.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, landing_flash * 0.35), 2.0)

	draw_circle(body_top, 10, Color(0.95, 0.82, 0.58))
	draw_line(body_top + Vector2(0, 10), player_screen + Vector2(lean * 0.25, 12), Color.WHITE, 5)
	draw_line(player_screen + Vector2(-18, -3), player_screen + Vector2(18, -3), Color.WHITE, 4)

	# 弱い着地では少し、強い着地では大きくバネを縮める。
	# 見た目だけのフィードバックなので、カメラや物理挙動には影響しない。
	var shaft_top: Vector2 = player_screen + Vector2(0, 10)
	var shaft_bottom: Vector2 = player_screen + Vector2(0, PLAYER_RADIUS + POGO_LENGTH - squash_px)
	draw_line(shaft_top, shaft_bottom, Color(0.9, 0.9, 0.95), 4)
	var spring_start: float = player_screen.y + 18.0
	var spring_length: float = maxf(8.0, 30.0 - squash_px)
	for i: int in range(6):
		var y1: float = spring_start + (spring_length / 6.0) * i
		var y2: float = spring_start + (spring_length / 6.0) * (i + 1)
		var x1: float = -7.0 if i % 2 == 0 else 7.0
		var x2: float = -x1
		draw_line(Vector2(player_screen.x + x1, y1), Vector2(player_screen.x + x2, y2), Color(0.85, 0.85, 0.9), 2)

	draw_string(ThemeDB.fallback_font, Vector2(18, 28), "POGO CLIMBER PROTOTYPE v0.7", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(18, 52), "LEFT / RIGHT only  |  aim your landing", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
	var impact_label: String = "SOFT"
	if last_impact_speed > HARD_LANDING_SPEED:
		impact_label = "HARD!"
	var landing_label: String = "EDGE"
	if last_landing_quality >= 0.75:
		landing_label = "CENTER!"
	elif last_landing_quality >= 0.45:
		landing_label = "GOOD"
	draw_string(ThemeDB.fallback_font, Vector2(18, 76), "Height: %d  Best: %d  %s / %s" % [int(FLOOR_Y - player_pos.y), int(best_height), landing_label, impact_label], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
