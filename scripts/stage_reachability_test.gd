extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const POGO_MAIN_SCRIPT: Script = preload("res://scripts/main.gd")
const PRACTICAL_REACH_FACTOR: float = 0.75


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var main: Node2D = MAIN_SCENE.instantiate() as Node2D
	root.add_child(main)
	# SceneTreeへ追加したノードの_ready()が完了してから足場データを取得する。
	await process_frame
	var stage_platforms: Array[Rect2] = []
	stage_platforms.assign(main.call("get_reachability_platforms"))
	var clearable: bool = _has_route_to_top(stage_platforms)
	main.queue_free()
	if clearable:
		print("STAGE REACHABILITY: PASS")
		quit(0)
		return
	push_error("STAGE REACHABILITY: FAIL - 最下部から最上部まで到達可能な経路がありません。")
	quit(1)


func _has_route_to_top(stage_platforms: Array[Rect2]) -> bool:
	if stage_platforms.is_empty():
		return false

	var bottom_index: int = 0
	var top_index: int = 0
	for i: int in range(1, stage_platforms.size()):
		if stage_platforms[i].position.y > stage_platforms[bottom_index].position.y:
			bottom_index = i
		if stage_platforms[i].position.y < stage_platforms[top_index].position.y:
			top_index = i

	var reachable: Array[bool] = []
	reachable.resize(stage_platforms.size())
	reachable[bottom_index] = true
	var found_new_platform: bool = true
	while found_new_platform:
		found_new_platform = false
		for source_index: int in range(stage_platforms.size()):
			if not reachable[source_index]:
				continue
			for target_index: int in range(stage_platforms.size()):
				if reachable[target_index]:
					continue
				if _can_reach(stage_platforms[source_index], stage_platforms[target_index]):
					reachable[target_index] = true
					found_new_platform = true

	if not reachable[top_index]:
		var highest_reachable_y: float = stage_platforms[bottom_index].position.y
		for i: int in range(stage_platforms.size()):
			if reachable[i]:
				highest_reachable_y = minf(highest_reachable_y, stage_platforms[i].position.y)
		print("到達できた最高地点: y=", highest_reachable_y, " / ゴール足場: y=", stage_platforms[top_index].position.y)
	return reachable[top_index]


func _can_reach(source: Rect2, target: Rect2) -> bool:
	var rise: float = source.position.y - target.position.y
	if rise <= 0.0:
		return false

	# 中央着地後の通常ホップを基準にし、落下反発なしでも届く経路を要求する。
	var bounce_speed: float = POGO_MAIN_SCRIPT.NORMAL_BOUNCE_SPEED + POGO_MAIN_SCRIPT.CENTER_BOUNCE_BONUS
	var discriminant: float = bounce_speed * bounce_speed - 2.0 * POGO_MAIN_SCRIPT.GRAVITY * rise
	if discriminant < 0.0:
		return false

	# 上昇してから対象の高さへ落ちてくるまでに移動できる最大横距離を見積もる。
	var flight_time: float = (bounce_speed + sqrt(discriminant)) / POGO_MAIN_SCRIPT.GRAVITY
	# 最高速度を完全に維持する前提にはせず、切り返しと着地余裕を残した距離で判定する。
	var horizontal_reach: float = POGO_MAIN_SCRIPT.MAX_HORIZONTAL_SPEED * flight_time * PRACTICAL_REACH_FACTOR
	var horizontal_gap: float = maxf(
		0.0,
		maxf(source.position.x - target.end.x, target.position.x - source.end.x)
	)
	horizontal_gap = maxf(0.0, horizontal_gap - POGO_MAIN_SCRIPT.PLAYER_RADIUS * 2.0)
	return horizontal_gap <= horizontal_reach
