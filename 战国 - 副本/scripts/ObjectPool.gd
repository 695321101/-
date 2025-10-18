extends Node

# 对象池管理器脚本
# 用于优化英雄预制体的创建和销毁性能，通过重用实例减少内存分配

# 对象池配置类
class PoolConfig:
	var scene_path: String
	var preload_count: int
	var max_size: int
	var expandable: bool
	
	func _init(path: String, count: int = 10, max_size: int = 50, expandable: bool = true):
		self.scene_path = path
		self.preload_count = count
		self.max_size = max_size
		self.expandable = expandable

# 单个对象池
class ObjectPool:
	var scene: PackedScene
	var available_instances: Array[Node]
	var active_instances: Array[Node]
	var config: PoolConfig
	var total_created: int = 0
	
	func _init(config: PoolConfig):
		self.config = config
		self.scene = load(config.scene_path)
		self.available_instances = []
		self.active_instances = []
		
		# 预加载指定数量的实例
		preload_instances()
	
	# 预加载实例
	func preload_instances():
		for i in range(config.preload_count):
			var instance = create_new_instance()
			if instance:
				available_instances.append(instance)
	
	# 创建新实例
	func create_new_instance() -> Node:
		if total_created >= config.max_size and not config.expandable:
			return null
			
		var instance = scene.instantiate()
		total_created += 1
		
		# 初始化实例状态
		if instance.has_method("reset"):
			instance.reset()
		
		# 隐藏实例
		instance.visible = false
		
		return instance
	
	# 获取实例
	func get_instance() -> Node:
		var instance: Node = null
		
		# 优先从可用池中获取
		if available_instances.size() > 0:
			instance = available_instances.pop_back()
		else:
			# 如果没有可用实例，创建新实例（如果允许扩展）
			instance = create_new_instance()
		
		if instance:
			# 激活实例
			instance.visible = true
			active_instances.append(instance)
			
			# 调用激活方法（如果存在）
			if instance.has_method("on_pool_activate"):
				instance.on_pool_activate()
		
		return instance
	
	# 回收实例
	func return_instance(instance: Node) -> bool:
		if not instance:
			return false
		
		# 检查实例是否属于这个池
		if active_instances.has(instance):
			# 从活跃列表中移除
			active_instances.erase(instance)
			
			# 重置实例状态
			if instance.has_method("reset"):
				instance.reset()
			
			# 隐藏实例
			instance.visible = false
			
			# 调用回收方法（如果存在）
			if instance.has_method("on_pool_return"):
				instance.on_pool_return()
			
			# 添加到可用池
			available_instances.append(instance)
			
			return true
		
		return false
	
	# 获取池状态信息
	func get_status() -> Dictionary:
		return {
			"available": available_instances.size(),
			"active": active_instances.size(),
			"total_created": total_created,
			"max_size": config.max_size
		}
	
	# 清空池
	func clear():
		# 回收所有活跃实例
		for instance in active_instances.duplicate():
			return_instance(instance)
		
		# 销毁所有可用实例
		for instance in available_instances:
			if is_instance_valid(instance):
				instance.queue_free()
		
		available_instances.clear()
		total_created = 0

# 主对象池管理器
class_name ObjectPoolManager

# 对象池字典
var pools: Dictionary = {}

# 信号定义
signal instance_created(pool_name: String, instance: Node)
signal instance_returned(pool_name: String, instance: Node)
signal pool_created(pool_name: String, config: PoolConfig)

func _ready():
	print("对象池管理器初始化完成")

# 创建对象池
func create_pool(pool_name: String, config: PoolConfig) -> bool:
	if pool_name in pools:
		print("对象池 '" + pool_name + "' 已存在")
		return false
	
	var pool = ObjectPool.new(config)
	pools[pool_name] = pool
	
	pool_created.emit(pool_name, config)
	print("创建对象池: " + pool_name + " (预加载: " + str(config.preload_count) + ")")
	
	return true

# 获取实例
func get_instance(pool_name: String) -> Node:
	if pool_name in pools:
		var pool: ObjectPool = pools[pool_name]
		var instance = pool.get_instance()
		
		if instance:
			instance_created.emit(pool_name, instance)
			print("从池 '" + pool_name + "' 获取实例 (可用: " + str(pool.available_instances.size()) + ", 活跃: " + str(pool.active_instances.size()) + ")")
		
		return instance
	
	print("错误: 对象池 '" + pool_name + "' 不存在")
	return null

# 回收实例
func return_instance(pool_name: String, instance: Node) -> bool:
	if pool_name in pools and instance:
		var pool: ObjectPool = pools[pool_name]
		var success = pool.return_instance(instance)
		
		if success:
			instance_returned.emit(pool_name, instance)
			print("回收实例到池 '" + pool_name + "' (可用: " + str(pool.available_instances.size()) + ", 活跃: " + str(pool.active_instances.size()) + ")")
		
		return success
	
	print("错误: 无法回收实例到池 '" + pool_name + "'")
	return false

# 获取池状态
func get_pool_status(pool_name: String) -> Dictionary:
	if pool_name in pools:
		var pool: ObjectPool = pools[pool_name]
		return pool.get_status()
	
	return {}

# 获取所有池状态
func get_all_pool_status() -> Dictionary:
	var status = {}
	for pool_name in pools:
		status[pool_name] = get_pool_status(pool_name)
	
	return status

# 清空指定池
func clear_pool(pool_name: String) -> bool:
	if pool_name in pools:
		var pool: ObjectPool = pools[pool_name]
		pool.clear()
		print("清空对象池: " + pool_name)
		return true
	
	return false

# 清空所有池
func clear_all_pools():
	for pool_name in pools:
		clear_pool(pool_name)
	
	print("清空所有对象池")

# 预配置常用对象池
func setup_default_pools():
	# 英雄对象池
	var hero_config = PoolConfig.new("res://characters/Hero_Baqi.tscn", 5, 20, true)
	create_pool("heroes", hero_config)
	
	# 可以根据需要添加更多预配置池
	# var projectile_config = PoolConfig.new("res://projectiles/BasicProjectile.tscn", 10, 50, true)
	# create_pool("projectiles", projectile_config)

# 调试函数：打印所有池状态
func debug_print_pool_status():
	print("=== 对象池状态 ===")
	var all_status = get_all_pool_status()
	
	if all_status.is_empty():
		print("没有活动的对象池")
		return
	
	for pool_name in all_status:
		var status = all_status[pool_name]
		print("池 '" + pool_name + "': 可用=" + str(status["available"]) + ", 活跃=" + str(status["active"]) + ", 总计=" + str(status["total_created"]) + "/" + str(status["max_size"]))

# 静态全局实例
static var instance: ObjectPoolManager = null

# 获取全局实例（单例模式）
static func get_instance() -> ObjectPoolManager:
	if instance == null:
		instance = ObjectPoolManager.new()
		# 自动设置默认池
		instance.setup_default_pools()
	
	return instance

# 销毁全局实例
static func destroy_instance():
	if instance:
		instance.clear_all_pools()
		instance.queue_free()
		instance = null