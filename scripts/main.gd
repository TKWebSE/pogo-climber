extends Node2D

const PLAYER_SPRITE: Texture2D = preload("res://assets/characters/kunoichi_pogo.png")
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
const EDGE_REBOUND_PUSH: float = 72.0
const LANDING_INPUT_KICK: float = 38.0
const HARD_LANDING_SPEED: float = 650.0
const SURFACE_LAUNCH_INFLUENCE: float = 0.62
const MAX_SURFACE_SLOPE: float = 0.72

var player_pos: Vector2 = Vector2(SCREEN_WIDTH * 0.5, FLOOR_Y - PLAYER_RADIUS - POGO_LENGTH)
var velocity: Vector2 = Vector2(0, -NORMAL_BOUNCE_SPEED)
var platforms: Array[Rect2] = []
var rat_guard_platforms: Array[Rect2] = []
var previous_bottom: float = 0.0
var best_height: float = 0.0
var camera_y: float = 0.0
var input_axis: float = 0.0
var spring_squash: float = 0.0
var landing_flash: float = 0.0
var last_impact_speed: float = 0.0
var last_landing_quality: float = 1.0
var last_edge_push: float = 0.0
var last_motif_effect: String = "START"
var hop_count: int = 0
var elapsed_time: float = 0.0

func _island(center_x: float, y: float, width: float, height: float = 24.0) -> Rect2:
	return Rect2(center_x - width * 0.5, y, width, height)

func _ready() -> void:
	# 三種類のモチーフの性質を覚え、着地点で次の軌道を作る短いコース。
	# 数を減らして一回の着地を重くし、同じ足場を延々と登る感覚を避ける。
	platforms = [
		Rect2(0, FLOOR_Y, SCREEN_WIDTH, 40),

		# 導入：まぐろの背で横へ出て、ネコで止まり、UFO中央で真上へ戻す。
		_island(480, 405, 210, 30),
		_island(285, 310, 190, 32),
		_island(500, 215, 180, 30),
		_island(700, 120, 190, 32),
		_island(470, 25, 180, 30),

		# 振り子：左右のまぐろを蹴り、中央のネコを制動地点として使う。
		_island(250, -70, 190, 32),
		_island(480, -165, 175, 30),
		_island(710, -260, 190, 32),
		_island(480, -355, 175, 30),
		_island(265, -450, 185, 32),
		_island(485, -545, 170, 30),

		# 精密区間：UFOの中央着地と、魚の背びれを越える着地位置を交互に要求する。
		_island(675, -640, 175, 32),
		_island(455, -735, 165, 30),
		_island(245, -830, 180, 32),
		_island(470, -925, 165, 30),
		_island(690, -1020, 180, 32),
		_island(470, -1115, 170, 30),

		# 最終往復：覚えた三つの性質を連続で使い、中央へ帰ってゴールする。
		_island(255, -1210, 180, 32),
		_island(480, -1305, 165, 30),
		_island(705, -1400, 180, 32),
		_island(480, -1495, 165, 30),
		_island(270, -1590, 180, 32),
		_island(485, -1685, 165, 30),
		_island(690, -1780, 180, 32),
		_island(480, -1875, 175, 30),
		_island(480, -1970, 210, 32),
	]
	# 通常足場は下から通り抜けられる。下面で反発を止めるネズミ返しは1枚だけにする。
	rat_guard_platforms = [_island(470, -1115, 170, 30)]
	previous_bottom = _bottom()
	queue_redraw()

func _physics_process(delta: float) -> void:
	elapsed_time += delta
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

func _motif_landing_half_width(platform: Rect2) -> float:
	# 長方形全体ではなく、描かれたモチーフの胴体部分だけを着地可能にする。
	return platform.size.x * 0.44

func _motif_type(motif_index: int) -> int:
	# 学習できる種類数へ絞り、まぐろ・ネコ・UFOを順番に配置する。
	match motif_index % 3:
		0: return 3
		1: return 1
		_: return 2

func _motif_surface_offset(motif_index: int, x: float) -> float:
	# xはモチーフの左端-1から右端+1。絵と物理判定の両方がこの輪郭を共有する。
	var offset: float
	match _motif_type(motif_index):
		0: # キリン：丸い背中から右側の長い首へ大きくせり上がる
			offset = 11.0 - (1.0 - x * x) * 7.0 - maxf(0.0, x - 0.30) * 15.0
		1: # ネコ：丸い背中と二つの耳
			var left_ear: float = maxf(0.0, 1.0 - absf((x - 0.38) / 0.18)) * 13.0
			var right_ear: float = maxf(0.0, 1.0 - absf((x - 0.72) / 0.16)) * 15.0
			offset = 11.0 - (1.0 - x * x) * 8.0 - maxf(left_ear, right_ear)
		2: # UFOのドーム
			offset = 13.0 - sqrt(maxf(0.0, 1.0 - x * x)) * 17.0
		3: # まぐろ：丸い胴体に三角形の背びれ
			var dorsal_fin: float = maxf(0.0, 1.0 - absf((x + 0.12) / 0.27)) * 19.0
			offset = 10.0 - (1.0 - x * x) * 8.0 - dorsal_fin
		4: # トースター：左右から飛び出した二枚のパン
			var left_bread: float = maxf(0.0, 1.0 - pow((x + 0.32) / 0.25, 2.0)) * 14.0
			var right_bread: float = maxf(0.0, 1.0 - pow((x - 0.32) / 0.25, 2.0)) * 14.0
			offset = 10.0 - maxf(left_bread, right_bread)
		5: # 雲の房が連なる波形
			offset = 12.0 - absf(sin((x + 1.0) * PI * 2.5)) * 12.0
		6: # 電車：丸屋根と中央のパンタグラフ
			var pantograph: float = maxf(0.0, 1.0 - absf(x / 0.28)) * 14.0
			offset = 8.0 - (1.0 - x * x) * 5.0 - pantograph
		7: # ケーキ：二段の段差と中央のろうそく
			if absf(x) < 0.12:
				offset = -12.0
			elif absf(x) < 0.58:
				offset = 2.0
			else:
				offset = 9.0
		8: # 開いた本は中央の綴じ目が低い
			offset = 0.0 + (1.0 - absf(x)) * 12.0
		_: # クジラ：大きな丸い背中と潮吹き口の小さな隆起
			var blowhole: float = maxf(0.0, 1.0 - absf((x - 0.12) / 0.14)) * 8.0
			offset = 11.0 - (1.0 - x * x) * 11.0 - blowhole
	return offset

func _motif_surface_y(platform: Rect2, motif_index: int, world_x: float) -> float:
	var half_width: float = _motif_landing_half_width(platform)
	var x: float = clampf((world_x - platform.get_center().x) / half_width, -1.0, 1.0)
	return platform.position.y + _motif_surface_offset(motif_index, x)

func _motif_surface_slope(platform: Rect2, motif_index: int, world_x: float) -> float:
	# 数値微分で輪郭の傾きを求め、尖りでは暴れすぎない範囲へ制限する。
	var sample_distance: float = 2.0
	var left_y: float = _motif_surface_y(platform, motif_index, world_x - sample_distance)
	var right_y: float = _motif_surface_y(platform, motif_index, world_x + sample_distance)
	return clampf((right_y - left_y) / (sample_distance * 2.0), -MAX_SURFACE_SLOPE, MAX_SURFACE_SLOPE)

func get_reachability_platforms() -> Array[Rect2]:
	# 自動到達テストも、見えない長方形ではなく実際のモチーフ幅を使う。
	var landing_platforms: Array[Rect2] = []
	for i: int in range(platforms.size()):
		var platform: Rect2 = platforms[i]
		if i == 0:
			landing_platforms.append(platform)
			continue
		var half_width: float = _motif_landing_half_width(platform)
		landing_platforms.append(Rect2(platform.get_center().x - half_width, platform.position.y, half_width * 2.0, platform.size.y))
	return landing_platforms

func _resolve_platforms() -> void:
	var bottom: float = _bottom()
	for i: int in range(platforms.size()):
		var platform: Rect2 = platforms[i]
		var surface_y: float = platform.position.y
		var surface_slope: float = 0.0
		var landed_motif_type: int = -1
		var landing_left: float = platform.position.x
		var landing_right: float = platform.end.x
		if i > 0:
			landed_motif_type = _motif_type(i - 1)
			var half_width: float = _motif_landing_half_width(platform)
			landing_left = platform.get_center().x - half_width
			landing_right = platform.get_center().x + half_width
			surface_y = _motif_surface_y(platform, i - 1, player_pos.x)
			surface_slope = _motif_surface_slope(platform, i - 1, player_pos.x)
		var horizontal_hit: bool = player_pos.x + PLAYER_RADIUS > landing_left and player_pos.x - PLAYER_RADIUS < landing_right
		if velocity.y > 0.0 and horizontal_hit and previous_bottom <= surface_y and bottom >= surface_y:
			player_pos.y = surface_y - PLAYER_RADIUS - POGO_LENGTH
			hop_count += 1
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

			# 足場の端では落下エネルギーの一部を外向きの速度へ変換する。
			# 大落下ほど端着地が暴れ、上級者は強い横反発をショートカットに利用できる。
			var edge_direction: float = signf(player_pos.x - platform_center)
			var impact_ratio: float = clampf(impact_speed / HARD_LANDING_SPEED, 0.5, 1.6)
			var edge_push: float = edge_direction * EDGE_REBOUND_PUSH * center_distance * impact_ratio
			last_edge_push = edge_push
			velocity.x += edge_push

			# 着地瞬間の左右入力で反発方向を少し補正できる。
			# 端の外向き反発へ逆入力すればブレーキ、同方向なら加速として働く。
			velocity.x += input_axis * LANDING_INPUT_KICK
			velocity.x = clampf(velocity.x, -MAX_HORIZONTAL_SPEED, MAX_HORIZONTAL_SPEED)

			# 中央着地では次のホップを少し高くし、狙って成功した手応えを作る。
			# 端ではボーナスを減らし、代わりに横方向の勢いを多く維持する。
			var bounce_speed: float = maxf(NORMAL_BOUNCE_SPEED, impact_speed * FALL_TO_BOUNCE)
			bounce_speed += CENTER_BOUNCE_BONUS * last_landing_quality
			if landed_motif_type == 2 and last_landing_quality >= 0.68:
				# UFO中央は狙いに成功した報酬として、次の高度を少し増やす。
				bounce_speed += 55.0
			bounce_speed = minf(bounce_speed, MAX_BOUNCE_SPEED)

			# 三種類に別々の役割を持たせ、見た目を攻略判断へ結び付ける。
			var launch_influence: float = SURFACE_LAUNCH_INFLUENCE
			match landed_motif_type:
				3: # まぐろは背びれと丸い胴で、触れた斜面の方向へ強く射出する。
					launch_influence = 0.96
					last_motif_effect = "TUNA KICK!"
				1: # ネコは柔らかい背中で横速度を吸収し、立て直し地点になる。
					launch_influence = 0.26
					velocity.x *= 0.52
					last_motif_effect = "CAT CUSHION"
				2: # UFOは中央なら真上へ、外周なら外側へ強く放り出す。
					if last_landing_quality >= 0.68:
						launch_influence = 0.12
						velocity.x *= 0.18
						last_motif_effect = "UFO CENTER!"
					else:
						launch_influence = 0.78
						velocity.x += edge_direction * 48.0
						last_motif_effect = "UFO FLING!"
				_:
					last_motif_effect = "FLOOR"

			# 接地面の法線へホップを傾け、触れた輪郭に沿って次の軌道を横へ流す。
			var surface_normal: Vector2 = Vector2(surface_slope, -1.0).normalized()
			velocity.x += surface_normal.x * bounce_speed * launch_influence
			velocity.x = clampf(velocity.x, -MAX_HORIZONTAL_SPEED, MAX_HORIZONTAL_SPEED)
			# 縦のホップ量は維持し、斜面による横成分を足す。地形追加で既存ルートを潰さないため。
			velocity.y = -bounce_speed
			return

	# 通常足場の下面には衝突させず、指定したネズミ返しだけ上昇を止める。
	for rat_guard: Rect2 in rat_guard_platforms:
		var horizontal_hit: bool = player_pos.x + PLAYER_RADIUS > rat_guard.position.x and player_pos.x - PLAYER_RADIUS < rat_guard.end.x
		var head_now: float = player_pos.y - PLAYER_RADIUS
		var head_prev: float = head_now - velocity.y * get_physics_process_delta_time()
		if velocity.y < 0.0 and horizontal_hit and head_prev >= rat_guard.end.y and head_now <= rat_guard.end.y:
			player_pos.y = rat_guard.end.y + PLAYER_RADIUS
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
		player_pos = Vector2(SCREEN_WIDTH * 0.5, FLOOR_Y - PLAYER_RADIUS - POGO_LENGTH)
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

func _format_elapsed_time() -> String:
	var total_seconds: int = floori(elapsed_time)
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	var tenths: int = floori(fmod(elapsed_time, 1.0) * 10.0)
	return "%02d:%02d.%d" % [minutes, seconds, tenths]

func _draw_background() -> void:
	# 高度が上がるほど夜明け色から深い青へ移り、登った距離を背景でも伝える。
	var altitude_ratio: float = clampf(-camera_y / 2100.0, 0.0, 1.0)
	var horizon_color: Color = Color(0.12, 0.16, 0.25).lerp(Color(0.18, 0.11, 0.30), altitude_ratio)
	var zenith_color: Color = Color(0.035, 0.055, 0.11).lerp(Color(0.015, 0.025, 0.08), altitude_ratio)
	var band_count: int = 14
	for i: int in range(band_count):
		var ratio: float = float(i) / float(band_count - 1)
		var band_color: Color = zenith_color.lerp(horizon_color, ratio)
		var band_height: float = SCREEN_HEIGHT / float(band_count) + 1.0
		draw_rect(Rect2(0.0, float(i) * band_height, SCREEN_WIDTH, band_height), band_color, true)

	# 星はカメラより遅く流し、静かな奥行きを作る。
	for i: int in range(22):
		var star_x: float = fposmod(float(i * 137 + 53), SCREEN_WIDTH)
		var star_y: float = fposmod(float(i * 83 + 31) - camera_y * 0.06, SCREEN_HEIGHT)
		var star_radius: float = 1.0 + float(i % 3) * 0.45
		draw_circle(Vector2(star_x, star_y), star_radius, Color(0.76, 0.84, 1.0, 0.28 + altitude_ratio * 0.45))

	# 遠景の山は画面下に固定し、足場より暗い色でプレイ領域を邪魔しない。
	var far_mountains: PackedVector2Array = PackedVector2Array([
		Vector2(0, SCREEN_HEIGHT), Vector2(0, 430), Vector2(120, 350),
		Vector2(240, 440), Vector2(390, 325), Vector2(520, 430),
		Vector2(690, 340), Vector2(820, 425), Vector2(SCREEN_WIDTH, 360),
		Vector2(SCREEN_WIDTH, SCREEN_HEIGHT),
	])
	draw_colored_polygon(far_mountains, Color(0.035, 0.05, 0.09, 0.72))

func _motif_color(motif_index: int) -> Color:
	match _motif_type(motif_index):
		0: return Color(0.96, 0.68, 0.20)
		1: return Color(1.0, 0.62, 0.30)
		2: return Color(0.58, 0.66, 0.82)
		3: return Color(0.26, 0.58, 0.78)
		4: return Color(0.88, 0.34, 0.27)
		5: return Color(0.84, 0.91, 1.0)
		6: return Color(0.22, 0.70, 0.60)
		7: return Color(0.96, 0.70, 0.78)
		8: return Color(0.74, 0.46, 0.88)
		_: return Color(0.34, 0.54, 0.82)

func _motif_belly_offset(motif_index: int, x: float) -> float:
	# 下面もモチーフ固有の輪郭にし、薄い足場板のシルエットを残さない。
	match _motif_type(motif_index):
		0: return 24.0 - (1.0 - x * x) * 3.0
		1: return 29.0 - x * x * 6.0
		2: return 25.0 - (1.0 - x * x) * 5.0
		3: return 31.0 - x * x * 12.0
		4: return 31.0 - (1.0 - x * x) * 2.0
		5: return 25.0 + absf(sin((x + 1.0) * PI * 2.5)) * 5.0
		6: return 30.0
		7: return 32.0 if absf(x) < 0.78 else 25.0
		8: return 27.0 - absf(x) * 5.0
		_: return 34.0 - x * x * 13.0

func _draw_motif_body(rect: Rect2, motif_index: int) -> void:
	# 上面の物理輪郭から下面までを一枚のシルエットとして塗り、物体そのものに乗せる。
	var center_x: float = rect.get_center().x
	var half_width: float = rect.size.x * 0.44
	var body: PackedVector2Array = PackedVector2Array()
	const BODY_SAMPLES: int = 32
	for sample_index: int in range(BODY_SAMPLES + 1):
		var x: float = -1.0 + 2.0 * float(sample_index) / float(BODY_SAMPLES)
		body.append(Vector2(center_x + x * half_width, rect.position.y + _motif_surface_offset(motif_index, x)))
	for sample_index: int in range(BODY_SAMPLES, -1, -1):
		var x: float = -1.0 + 2.0 * float(sample_index) / float(BODY_SAMPLES)
		body.append(Vector2(center_x + x * half_width, rect.position.y + _motif_belly_offset(motif_index, x)))
	draw_colored_polygon(body, _motif_color(motif_index))

func _draw_platform_motif(rect: Rect2, motif_index: int) -> void:
	var center: Vector2 = rect.get_center()
	var top: float = rect.position.y + 4.0
	var bottom: float = rect.end.y - 2.0
	var width: float = rect.size.x
	_draw_motif_body(rect, motif_index)
	match _motif_type(motif_index):
		0: # キリン
			draw_rect(Rect2(center.x - width * 0.30, top + 7.0, width * 0.44, 9.0), Color(0.96, 0.68, 0.20), true)
			draw_rect(Rect2(center.x + width * 0.05, top - 1.0, 9.0, 14.0), Color(0.96, 0.68, 0.20), true)
			draw_circle(Vector2(center.x + width * 0.12, top), 6.0, Color(1.0, 0.76, 0.28))
			draw_circle(Vector2(center.x - width * 0.18, top + 11.0), 2.5, Color(0.42, 0.23, 0.12))
			draw_circle(Vector2(center.x, top + 9.0), 2.5, Color(0.42, 0.23, 0.12))
			draw_line(Vector2(center.x - width * 0.22, top + 15.0), Vector2(center.x - width * 0.22, bottom), Color(0.68, 0.40, 0.13), 3.0)
			draw_line(Vector2(center.x + width * 0.06, top + 15.0), Vector2(center.x + width * 0.06, bottom), Color(0.68, 0.40, 0.13), 3.0)
		1: # ネコ
			draw_rect(Rect2(center.x - width * 0.25, top + 6.0, width * 0.42, 11.0), Color(0.95, 0.58, 0.28), true)
			draw_circle(Vector2(center.x + width * 0.22, top + 8.0), 8.0, Color(1.0, 0.66, 0.34))
			var ears: PackedVector2Array = PackedVector2Array([
				Vector2(center.x + width * 0.16, top + 2.0), Vector2(center.x + width * 0.18, top - 5.0), Vector2(center.x + width * 0.22, top + 2.0),
				Vector2(center.x + width * 0.23, top + 2.0), Vector2(center.x + width * 0.27, top - 5.0), Vector2(center.x + width * 0.29, top + 3.0),
			])
			draw_colored_polygon(ears, Color(0.95, 0.50, 0.25))
			draw_arc(Vector2(center.x - width * 0.26, top + 8.0), 11.0, PI * 0.45, PI * 1.55, 12, Color(1.0, 0.66, 0.34), 3.0)
			draw_circle(Vector2(center.x + width * 0.20, top + 7.0), 1.3, Color(0.12, 0.10, 0.15))
			draw_circle(Vector2(center.x + width * 0.25, top + 7.0), 1.3, Color(0.12, 0.10, 0.15))
		2: # UFO
			draw_circle(Vector2(center.x, top + 4.0), 10.0, Color(0.44, 0.86, 1.0, 0.72))
			var saucer: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - width * 0.34, top + 8.0), Vector2(center.x + width * 0.34, top + 8.0),
				Vector2(center.x + width * 0.22, bottom), Vector2(center.x - width * 0.22, bottom),
			])
			draw_colored_polygon(saucer, Color(0.58, 0.62, 0.75))
			for light_index: int in range(3):
				draw_circle(Vector2(center.x - 18.0 + float(light_index) * 18.0, top + 13.0), 2.5, Color(1.0, 0.45 + float(light_index) * 0.18, 0.32))
		3: # まぐろ
			var fish: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - width * 0.30, center.y), Vector2(center.x - width * 0.12, top + 2.0),
				Vector2(center.x + width * 0.27, top + 5.0), Vector2(center.x + width * 0.36, center.y),
				Vector2(center.x + width * 0.27, bottom), Vector2(center.x - width * 0.12, bottom),
			])
			draw_colored_polygon(fish, Color(0.26, 0.58, 0.78))
			var tail: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - width * 0.30, center.y), Vector2(center.x - width * 0.43, top), Vector2(center.x - width * 0.42, bottom),
			])
			draw_colored_polygon(tail, Color(0.18, 0.42, 0.66))
			draw_circle(Vector2(center.x + width * 0.25, top + 7.0), 2.0, Color.WHITE)
			draw_circle(Vector2(center.x + width * 0.25, top + 7.0), 1.0, Color.BLACK)
		4: # トースター
			draw_rect(Rect2(center.x - width * 0.32, top + 10.0, width * 0.64, 18.0), Color(0.88, 0.34, 0.27), true)
			draw_arc(Vector2(center.x - width * 0.14, top + 6.0), 13.0, PI, TAU, 14, Color(1.0, 0.82, 0.48), 7.0)
			draw_arc(Vector2(center.x + width * 0.14, top + 6.0), 13.0, PI, TAU, 14, Color(1.0, 0.82, 0.48), 7.0)
			draw_line(Vector2(center.x - width * 0.22, top + 18.0), Vector2(center.x + width * 0.22, top + 18.0), Color(0.28, 0.12, 0.10), 3.0)
			draw_circle(Vector2(center.x + width * 0.25, top + 22.0), 3.0, Color(1.0, 0.78, 0.25))
		5: # 雲
			for cloud_index: int in range(5):
				var cloud_x: float = center.x - 30.0 + float(cloud_index) * 15.0
				var cloud_y: float = top + 10.0 - float(cloud_index % 2) * 4.0
				draw_circle(Vector2(cloud_x, cloud_y), 12.0, Color(0.84, 0.91, 1.0))
		6: # 電車
			draw_rect(Rect2(center.x - width * 0.34, top, width * 0.68, rect.size.y - 7.0), Color(0.22, 0.70, 0.60), true)
			for window_index: int in range(3):
				draw_rect(Rect2(center.x - 34.0 + float(window_index) * 25.0, top + 4.0, 15.0, 7.0), Color(0.70, 0.90, 1.0), true)
			draw_circle(Vector2(center.x - 30.0, bottom), 4.0, Color(0.10, 0.12, 0.17))
			draw_circle(Vector2(center.x + 30.0, bottom), 4.0, Color(0.10, 0.12, 0.17))
		7: # ケーキ
			draw_rect(Rect2(center.x - 38.0, top + 8.0, 76.0, 10.0), Color(0.96, 0.70, 0.78), true)
			draw_rect(Rect2(center.x - 28.0, top + 2.0, 56.0, 8.0), Color(1.0, 0.90, 0.72), true)
			draw_line(Vector2(center.x, top + 2.0), Vector2(center.x, top - 6.0), Color(0.48, 0.28, 0.16), 2.0)
			draw_circle(Vector2(center.x, top - 7.0), 2.5, Color(1.0, 0.48, 0.20))
		8: # 本
			var book: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - width * 0.34, top + 2.0), Vector2(center.x, top + 7.0),
				Vector2(center.x + width * 0.34, top + 2.0), Vector2(center.x + width * 0.30, bottom),
				Vector2(center.x, bottom - 2.0), Vector2(center.x - width * 0.30, bottom),
			])
			draw_colored_polygon(book, Color(0.74, 0.46, 0.88))
			draw_line(Vector2(center.x, top + 7.0), Vector2(center.x, bottom - 2.0), Color(1.0, 0.86, 0.54), 2.0)
		_: # クジラ
			var whale: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - width * 0.31, top + 7.0), Vector2(center.x + width * 0.22, top + 3.0),
				Vector2(center.x + width * 0.34, center.y), Vector2(center.x + width * 0.18, bottom),
				Vector2(center.x - width * 0.22, bottom),
			])
			draw_colored_polygon(whale, Color(0.34, 0.54, 0.82))
			var whale_tail: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - width * 0.28, center.y), Vector2(center.x - width * 0.42, top), Vector2(center.x - width * 0.40, center.y),
				Vector2(center.x - width * 0.43, bottom),
			])
			draw_colored_polygon(whale_tail, Color(0.27, 0.44, 0.73))
			draw_circle(Vector2(center.x + width * 0.20, top + 7.0), 1.5, Color(0.06, 0.10, 0.16))

func _draw_island(rect: Rect2, _world_y: float, is_rat_guard: bool, motif_index: int) -> void:
	# 共通の板やレールは描かず、モチーフそのものを足場として見せる。
	_draw_platform_motif(rect, motif_index)
	if is_rat_guard:
		# 唯一のネズミ返しだけは、危険な下面を赤い輪郭で知らせる。
		draw_line(Vector2(rect.position.x + rect.size.x * 0.14, rect.end.y), Vector2(rect.end.x - rect.size.x * 0.14, rect.end.y), Color(1.0, 0.45, 0.38), 3.0)

func _draw() -> void:
	_draw_background()
	for i: int in range(platforms.size()):
		var platform: Rect2 = platforms[i]
		var screen_rect: Rect2 = _world_rect_to_screen(platform)
		if screen_rect.end.y >= -40.0 and screen_rect.position.y <= SCREEN_HEIGHT + 40.0:
			if i == 0:
				draw_rect(screen_rect, Color(0.18, 0.22, 0.28), true)
				draw_line(screen_rect.position, Vector2(screen_rect.end.x, screen_rect.position.y), Color(0.54, 0.72, 0.62), 5.0)
			else:
				_draw_island(screen_rect, platform.position.y, rat_guard_platforms.has(platform), i - 1)

	var goal_pos: Vector2 = _world_to_screen(Vector2(450, -2070))
	draw_circle(goal_pos + Vector2(-14, -8), 18.0, Color(1.0, 0.75, 0.24, 0.16))
	draw_string(ThemeDB.fallback_font, goal_pos, "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.82, 0.34))

	var player_screen: Vector2 = _world_to_screen(player_pos)

	# カメラを揺らさず、着地時の小さな波紋で強い衝撃を伝える。
	if landing_flash > 0.05:
		draw_circle(player_screen + Vector2(0, POGO_LENGTH), 12.0 + landing_flash * 20.0, Color(0.48, 0.86, 1.0, landing_flash * 0.10))
		draw_arc(player_screen + Vector2(0, POGO_LENGTH), 18.0 + landing_flash * 18.0, 0.0, TAU, 24, Color(0.62, 0.91, 1.0, landing_flash * 0.65), 2.5)
		# 端着地の横反発を短い光跡で示し、次の軌道が変わった理由を読みやすくする。
		if absf(last_edge_push) > 4.0:
			var push_direction: float = signf(last_edge_push)
			var trail_start: Vector2 = player_screen + Vector2(0, POGO_LENGTH - 3.0)
			var trail_end: Vector2 = trail_start + Vector2(push_direction * (18.0 + absf(last_edge_push) * 0.16), -5.0)
			draw_line(trail_start, trail_end, Color(1.0, 0.58, 0.34, landing_flash * 0.8), 3.0)

	# 女忍者ライダーをホッピング先端で固定し、左右速度で傾き、着地衝撃で縦に縮ませる。
	var sprite_rotation: float = clampf(velocity.x / MAX_HORIZONTAL_SPEED, -1.0, 1.0) * 0.13
	var sprite_scale_y: float = 1.0 - spring_squash * 0.12
	var sprite_anchor: Vector2 = player_screen + Vector2(0, PLAYER_RADIUS + POGO_LENGTH)
	draw_set_transform(sprite_anchor, sprite_rotation, Vector2(1.0, sprite_scale_y))
	draw_texture_rect(PLAYER_SPRITE, Rect2(-40, -120, 80, 120), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# HUDは半透明パネルにまとめ、背景が変化しても情報を読みやすくする。
	draw_rect(Rect2(10, 10, 410, 78), Color(0.015, 0.025, 0.055, 0.78), true)
	draw_line(Vector2(10, 88), Vector2(420, 88), Color(0.35, 0.72, 0.92, 0.65), 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(18, 28), "POGO CLIMBER PROTOTYPE v0.7", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(18, 52), "TUNA = KICK   CAT = BRAKE   UFO = CENTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85, 0.85, 0.9))
	var impact_label: String = "SOFT"
	if last_impact_speed > HARD_LANDING_SPEED:
		impact_label = "HARD!"
	var landing_label: String = "EDGE"
	if last_landing_quality >= 0.75:
		landing_label = "CENTER!"
	elif last_landing_quality >= 0.45:
		landing_label = "GOOD"
	draw_string(ThemeDB.fallback_font, Vector2(18, 76), "Height: %d  Best: %d  %s / %s" % [int(FLOOR_Y - player_pos.y), int(best_height), landing_label, impact_label], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))

	# プレイ中に常時確認できるよう、時間とホップ回数は独立した右上HUDへ表示する。
	var counter_panel: Rect2 = Rect2(SCREEN_WIDTH - 252.0, 10.0, 242.0, 66.0)
	draw_rect(counter_panel, Color(0.015, 0.025, 0.055, 0.82), true)
	draw_line(Vector2(counter_panel.position.x, counter_panel.end.y), counter_panel.end, Color(0.76, 0.52, 0.96, 0.75), 2.0)
	draw_string(ThemeDB.fallback_font, counter_panel.position + Vector2(12, 25), "TIME %s   HOPS %d" % [_format_elapsed_time(), hop_count], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.95, 0.92, 1.0))
	draw_string(ThemeDB.fallback_font, counter_panel.position + Vector2(12, 51), last_motif_effect, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.52, 0.94, 0.86))
