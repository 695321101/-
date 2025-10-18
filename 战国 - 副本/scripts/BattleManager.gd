extends Node2D

# 战斗管理器脚本
# 负责管理整个战斗流程，包括英雄实例化、自动战斗、寻路和战斗结束判定

# 阵营枚举
enum BattleSide {
	PLAYER,  # 玩家阵营
	ENEMY    # 敌方阵营
}

# 战场配置
const BATTLEFIELD_WIDTH = 800
const BATTLEFIELD_HEIGHT = 600
const GRID_SIZE = 80  # 10x10网格，每个网格80像素

# 导出变量
@export var player_heroes: Array[Resource] = []  # 玩家英雄资源列表
@export var enemy_heroes: Array[Resource] = []   # 敌方英雄资源列表

# 节点引用
var astar_grid: AStarGrid2D
var player_hero_nodes: Array[BattleHero] = []
var enemy_hero_nodes: Array[BattleHero] = []
var battle_ended = false

# 对象池管理器
var object_pool: ObjectPoolManager

# 性能监控器
var performance_monitor: PerformanceMonitor

# 信号定义
signal battle_started()
signal battle_ended(victory_side: BattleSide)
signal hero_died(hero: BattleHero, side: BattleSide)

func _ready():
	# 初始化性能监控器
	initialize_performance_monitor()
	
	# 初始化对象池管理器
	initialize_object_pool()
	
	# 初始化A*寻路网格
	initialize_astar_grid()
	
	# 实例化英雄（使用对象池）
	instantiate_heroes()
	
	# 发出战斗开始信号
	battle_started.emit()
	
	print("战斗管理器初始化完成，战斗开始！")
	print("对象池状态：")
	object_pool.debug_print_pool_status()

# 初始化对象池管理器
func initialize_object_pool():
	# 获取全局对象池实例
	object_pool = ObjectPoolManager.get_instance()
	
	# 如果对象池管理器不是当前场景的子节点，则添加它
	if not object_pool.get_parent():
		add_child(object_pool)
	
	# 连接对象池信号（可选，用于调试）
	object_pool.instance_created.connect(_on_instance_created)
	object_pool.instance_returned.connect(_on_instance_returned)
	
	print("对象池管理器初始化完成")

# 对象池实例创建信号处理
func _on_instance_created(pool_name: String, instance: Node):
	print("对象池创建实例: " + pool_name + " -> " + instance.name)

# 对象池实例回收信号处理
func _on_instance_returned(pool_name: String, instance: Node):
	print("对象池回收实例: " + pool_name + " -> " + instance.name)

# 初始化性能监控器
func initialize_performance_monitor():
	# 创建性能监控器实例
	performance_monitor = PerformanceMonitor.new()
	add_child(performance_monitor)
	
	# 连接性能信号
	performance_monitor.performance_report.connect(_on_performance_report)
	performance_monitor.performance_warning.connect(_on_performance_warning)
	
	print("性能监控器初始化完成")

# 性能报告处理
func _on_performance_report(fps: float, frame_time: float, memory_usage: int):
	# 可以根据性能数据调整游戏逻辑
	if fps < 45:
		# 启用低性能模式
		enable_low_performance_mode()
	else:
		# 恢复正常模式
		disable_low_performance_mode()

# 性能警告处理
func _on_performance_warning(warning_type: String, details: Dictionary):
	match warning_type:
		"LOW_FPS":
			print("战斗管理器：检测到低帧率，正在优化...")
			# 减少粒子效果、简化AI计算等
			optimize_for_performance()
		"HIGH_MEMORY":
			print("战斗管理器：内存使用过高，清理缓存...")
			# 强制垃圾回收
			OS.request_garbage_collection()

# 低性能模式优化
func enable_low_performance_mode():
	# 减少粒子效果
	Engine.set_time_scale(1.0)  # 保持正常时间尺度
	# 可以在这里添加其他优化措施
	print("启用低性能模式")

func disable_low_performance_mode():
	# 恢复正常设置
	print("禁用低性能模式")

# 性能优化函数
func optimize_for_performance():
	# 简化AI计算
	# 减少寻路计算频率
	# 降低渲染质量等
	print("执行性能优化")

func _physics_process(delta):
	# 如果战斗已结束，不再处理
	if battle_ended:
		return
	
	# 检测战斗状态
	check_battle_state()
	
	# 处理自动战斗逻辑
	handle_auto_battle(delta)

# 初始化A*寻路网格
func initialize_astar_grid():
	astar_grid = AStarGrid2D.new()
	astar_grid.region = Rect2i(0, 0, BATTLEFIELD_WIDTH / GRID_SIZE, BATTLEFIELD_HEIGHT / GRID_SIZE)
	astar_grid.cell_size = Vector2i(GRID_SIZE, GRID_SIZE)
	astar_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar_grid.update()
	
	# 设置战场边界为不可通行
	for x in range(astar_grid.region.size.x):
		for y in range(astar_grid.region.size.y):
			# 设置战场中间区域为可通行
			if x > 2 and x < astar_grid.region.size.x - 3:
				astar_grid.set_point_solid(Vector2i(x, y), false)
			else:
				astar_grid.set_point_solid(Vector2i(x, y), true)

# 实例化英雄（使用对象池）
func instantiate_heroes():
	# 实例化玩家英雄
	for i in range(player_heroes.size()):
		var hero_resource = player_heroes[i]
		if hero_resource:
			var hero_instance = create_hero_instance(hero_resource, BattleSide.PLAYER, i)
			if hero_instance:
				player_hero_nodes.append(hero_instance)
				add_child(hero_instance)
	
	# 实例化敌方英雄
	for i in range(enemy_heroes.size()):
		var hero_resource = enemy_heroes[i]
		if hero_resource:
			var hero_instance = create_hero_instance(hero_resource, BattleSide.ENEMY, i)
			if hero_instance:
				enemy_hero_nodes.append(hero_instance)
				add_child(hero_instance)

# 创建英雄实例（使用对象池）
func create_hero_instance(hero_data: HeroData, side: BattleSide, position_index: int) -> BattleHero:
	# 从对象池获取英雄实例
	var hero_instance = object_pool.get_instance("heroes") as BattleHero
	
	if not hero_instance:
		print("错误：无法从对象池获取英雄实例")
		return null
	
	# 设置英雄数据
	hero_instance.hero_data = hero_data
	hero_instance.battle_side = side
	
	# 设置初始位置
	hero_instance.global_position = get_hero_start_position(side, position_index)
	
	# 连接信号（确保只连接一次）
	if not hero_instance.hero_died.is_connected(_on_hero_died):
		hero_instance.hero_died.connect(_on_hero_died.bind(side))
	
	print("创建英雄实例: " + hero_data.name + "（" + ("玩家" if side == BattleSide.PLAYER else "敌方") + "阵营）")
	
	return hero_instance

# 获取英雄起始位置
func get_hero_start_position(side: BattleSide, index: int) -> Vector2:
	var base_x = 0
	var base_y = BATTLEFIELD_HEIGHT / 2
	
	match side:
		BattleSide.PLAYER:
			base_x = 100
			return Vector2(base_x, base_y + index * 100 - 100)
		BattleSide.ENEMY:
			base_x = BATTLEFIELD_WIDTH - 100
			return Vector2(base_x, base_y + index * 100 - 100)
	
	return Vector2.ZERO

# 处理自动战斗逻辑
func handle_auto_battle(delta):
	# 处理玩家英雄的自动战斗
	for hero in player_hero_nodes:
		if hero.is_alive():
			handle_hero_ai(hero, enemy_hero_nodes, delta)
	
	# 处理敌方英雄的自动战斗
	for hero in enemy_hero_nodes:
		if hero.is_alive():
			handle_hero_ai(hero, player_hero_nodes, delta)

# 处理单个英雄的AI逻辑
func handle_hero_ai(hero: BattleHero, targets: Array[BattleHero], delta):
	# 如果英雄正在攻击或死亡，不处理
	if hero.current_state == BattleHero.HeroState.ATTACK || hero.current_state == BattleHero.HeroState.DEAD:
		return
	
	# 寻找最近的敌人
	var nearest_target = find_nearest_target(hero, targets)
	
	if nearest_target:
		# 检查是否在攻击范围内
		var distance_to_target = hero.global_position.distance_to(nearest_target.global_position)
		var attack_range = 100  # 攻击范围100像素
		
		if distance_to_target <= attack_range:
			# 在攻击范围内，进行攻击
			hero.attack_target(nearest_target)
		else:
			# 不在攻击范围内，移动到目标
			var path = find_path_to_target(hero.global_position, nearest_target.global_position)
			if path.size() > 1:
				# 移动到路径的下一个点
				var next_position = path[1]
				hero.move_to_position(next_position, delta)
		else:
			# 没有找到目标，进入待机状态
			hero.set_state(BattleHero.HeroState.IDLE)

# 寻找最近的敌人
func find_nearest_target(hero: BattleHero, targets: Array[BattleHero]) -> BattleHero:
	var nearest_target: BattleHero = null
	var min_distance = INF
	
	for target in targets:
		if target.is_alive():
			var distance = hero.global_position.distance_to(target.global_position)
			if distance < min_distance:
				min_distance = distance
				nearest_target = target
	
	return nearest_target

# 使用A*寻路找到目标路径
func find_path_to_target(start_pos: Vector2, target_pos: Vector2) -> PackedVector2Array:
	var start_grid_pos = world_to_grid(start_pos)
	var target_grid_pos = world_to_grid(target_pos)
	
	if astar_grid.is_in_boundsv(start_grid_pos) && astar_grid.is_in_boundsv(target_grid_pos):
		if !astar_grid.is_point_solid(start_grid_pos) && !astar_grid.is_point_solid(target_grid_pos):
			return astar_grid.get_point_path(start_grid_pos, target_grid_pos)
	
	return PackedVector2Array()

# 世界坐标转换为网格坐标
func world_to_grid(world_pos: Vector2) -> Vector2i:
	return Vector2i(int(world_pos.x / GRID_SIZE), int(world_pos.y / GRID_SIZE))

# 网格坐标转换为世界坐标
func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos.x * GRID_SIZE + GRID_SIZE / 2, grid_pos.y * GRID_SIZE + GRID_SIZE / 2)

# 检测战斗状态
func check_battle_state():
	# 检查玩家阵营是否全部死亡
	var player_alive = false
	for hero in player_hero_nodes:
		if hero.is_alive():
			player_alive = true
			break
	
	# 检查敌方阵营是否全部死亡
	var enemy_alive = false
	for hero in enemy_hero_nodes:
		if hero.is_alive():
			enemy_alive = true
			break
	
	# 判断战斗结果
	if !player_alive && !enemy_alive:
		end_battle(BattleSide.ENEMY)  # 平局算敌方胜利
	elif !player_alive:
		end_battle(BattleSide.ENEMY)
	elif !enemy_alive:
		end_battle(BattleSide.PLAYER)

# 结束战斗
func end_battle(victory_side: BattleSide):
	if battle_ended:
		return
	
	battle_ended = true
	set_physics_process(false)
	
	# 发出战斗结束信号
	battle_ended.emit(victory_side)
	
	# 打印胜利方信息
	var side_name = "玩家" if victory_side == BattleSide.PLAYER else "敌方"
	print("战斗结束！胜利方：" + side_name)

# 英雄死亡处理
func _on_hero_died(hero: BattleHero, side: BattleSide):
	hero_died.emit(hero, side)
	print("英雄死亡：" + hero.hero_data.name + "（" + ("玩家" if side == BattleSide.PLAYER else "敌方") + "阵营）")

# 获取存活英雄数量
func get_alive_hero_count(side: BattleSide) -> int:
	var count = 0
	var heroes = player_hero_nodes if side == BattleSide.PLAYER else enemy_hero_nodes
	
	for hero in heroes:
		if hero.is_alive():
			count += 1
	
	return count

# 重置战斗（使用对象池回收）
func reset_battle():
	# 回收所有英雄节点到对象池
	for hero in player_hero_nodes:
		if is_instance_valid(hero):
			object_pool.return_instance("heroes", hero)
	for hero in enemy_hero_nodes:
		if is_instance_valid(hero):
			object_pool.return_instance("heroes", hero)
	
	player_hero_nodes.clear()
	enemy_hero_nodes.clear()
	
	# 重置状态
	battle_ended = false
	set_physics_process(true)
	
	# 重新实例化英雄
	instantiate_heroes()
	
	print("战斗重置完成，对象池状态：")
	object_pool.debug_print_pool_status()

# 结束战斗时回收英雄实例
func end_battle(victory_side: BattleSide):
	if battle_ended:
		return
	
	battle_ended = true
	set_physics_process(false)
	
	# 发出战斗结束信号
	battle_ended.emit(victory_side)
	
	# 打印胜利方信息
	var side_name = "玩家" if victory_side == BattleSide.PLAYER else "敌方"
	print("战斗结束！胜利方：" + side_name)
	
	# 延迟回收英雄实例（确保战斗结束动画播放完成）
	var timer = get_tree().create_timer(2.0)
	timer.timeout.connect(_delayed_recycle_heroes)

# 延迟回收英雄实例
func _delayed_recycle_heroes():
	# 回收所有英雄节点到对象池
	for hero in player_hero_nodes:
		if is_instance_valid(hero):
			object_pool.return_instance("heroes", hero)
	for hero in enemy_hero_nodes:
		if is_instance_valid(hero):
			object_pool.return_instance("heroes", hero)
	
	player_hero_nodes.clear()
	enemy_hero_nodes.clear()
	
	print("战斗结束，英雄实例已回收，对象池状态：")
	object_pool.debug_print_pool_status()