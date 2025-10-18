extends Node

# 羁绊系统管理器脚本
# 负责管理英雄羁绊的检测、加成效果应用和UI显示

# 羁绊效果配置字典
var synergy_effects = {
	"秦国": {
		3: {"attack_buff": 0.2, "description": "3秦国：全体攻击力+20%"},
		6: {"attack_buff": 0.5, "immune_control": true, "description": "6秦国：全体攻击力+50%并免疫控制"}
	},
	"齐国": {
		2: {"speed_buff": 0.15, "description": "2齐国：全体移动速度+15%"},
		4: {"speed_buff": 0.3, "attack_range_buff": 0.2, "description": "4齐国：全体移动速度+30%，攻击范围+20%"}
	},
	"骑兵": {
		2: {"movement_speed_buff": 0.25, "description": "2骑兵：移动速度+25%"},
		4: {"movement_speed_buff": 0.5, "charge_damage": 0.3, "description": "4骑兵：移动速度+50%，冲锋伤害+30%"}
	},
	"谋士": {
		2: {"skill_cooldown_reduction": 0.2, "description": "2谋士：技能冷却时间-20%"},
		3: {"skill_cooldown_reduction": 0.4, "skill_power_buff": 0.25, "description": "3谋士：技能冷却时间-40%，技能威力+25%"}
	},
	"将军": {
		2: {"health_buff": 0.2, "description": "2将军：生命值+20%"},
		3: {"health_buff": 0.4, "defense_buff": 0.3, "description": "3将军：生命值+40%，防御力+30%"}
	},
	"兵法": {
		2: {"critical_chance": 0.1, "description": "2兵法：暴击率+10%"},
		3: {"critical_chance": 0.2, "critical_damage": 0.5, "description": "3兵法：暴击率+20%，暴击伤害+50%"}
	}
}

# 当前激活的羁绊效果
var active_synergies = {}

# 当前生效的buff效果
var current_buffs = {}

# 信号定义
signal synergy_activated(synergy_name: String, level: int, description: String)
signal synergy_deactivated(synergy_name: String, level: int)
signal buffs_updated(buffs: Dictionary)
signal ui_update_required(active_synergies: Dictionary)

func _ready():
	# 初始化羁绊管理器
	print("羁绊系统初始化完成")

# 检查当前存活英雄的羁绊
func check_synergies(alive_heroes: Array[BattleHero]) -> Dictionary:
	var synergy_counts = {}
	
	# 统计每个羁绊类型的英雄数量
	for hero in alive_heroes:
		if hero.is_alive():
			var hero_data = hero.hero_data
			if hero_data:
				for synergy in hero_data.synergies:
					if synergy in synergy_counts:
						synergy_counts[synergy] += 1
					else:
						synergy_counts[synergy] = 1
	
	return synergy_counts

# 应用羁绊加成效果
func apply_buffs(alive_heroes: Array[BattleHero]) -> Dictionary:
	var synergy_counts = check_synergies(alive_heroes)
	var new_active_synergies = {}
	var new_buffs = {}
	
	# 检查每个羁绊类型
	for synergy_name in synergy_counts:
		var count = synergy_counts[synergy_name]
		
		# 检查羁绊配置是否存在
		if synergy_name in synergy_effects:
			var levels = synergy_effects[synergy_name].keys()
			levels.sort()
			
			# 找到当前满足的最高羁绊等级
			var highest_level = 0
			for level in levels:
				if count >= level:
					highest_level = level
				
			# 如果找到了有效的羁绊等级
			if highest_level > 0:
				var effect_config = synergy_effects[synergy_name][highest_level]
				
				# 记录激活的羁绊
				new_active_synergies[synergy_name] = {
					"level": highest_level,
					"count": count,
					"description": effect_config["description"] if "description" in effect_config else ""
				}
				
				# 应用buff效果
				for buff_key in effect_config:
					if buff_key != "description":
						new_buffs[buff_key] = effect_config[buff_key]
				
				# 如果羁绊是新激活的，发出信号
				if synergy_name not in active_synergies or active_synergies[synergy_name]["level"] != highest_level:
					synergy_activated.emit(synergy_name, highest_level, effect_config["description"] if "description" in effect_config else "")
			else:
				# 如果羁绊之前是激活状态但现在不满足条件，发出取消信号
				if synergy_name in active_synergies:
					synergy_deactivated.emit(synergy_name, active_synergies[synergy_name]["level"])
	
	# 更新当前激活的羁绊
	active_synergies = new_active_synergies
	current_buffs = new_buffs
	
	# 发出buff更新信号
	buffs_updated.emit(current_buffs)
	
	# 通知UI更新
	ui_update_required.emit(active_synergies)
	
	return current_buffs

# 获取当前激活的羁绊列表
func get_active_synergies() -> Dictionary:
	return active_synergies

# 获取当前生效的buff效果
func get_current_buffs() -> Dictionary:
	return current_buffs

# 应用buff到单个英雄
func apply_buff_to_hero(hero: BattleHero) -> void:
	if hero.is_alive():
		# 重置英雄的buff效果
		hero.reset_buffs()
		
		# 应用当前生效的buff
		for buff_key in current_buffs:
			var buff_value = current_buffs[buff_key]
			
			match buff_key:
				"attack_buff":
					hero.apply_attack_buff(buff_value)
				"health_buff":
					hero.apply_health_buff(buff_value)
				"speed_buff", "movement_speed_buff":
					hero.apply_speed_buff(buff_value)
				"defense_buff":
					hero.apply_defense_buff(buff_value)
				"attack_range_buff":
					hero.apply_attack_range_buff(buff_value)
				"skill_cooldown_reduction":
					hero.apply_cooldown_reduction(buff_value)
				"skill_power_buff":
					hero.apply_skill_power_buff(buff_value)
				"critical_chance":
					hero.apply_critical_chance(buff_value)
				"critical_damage":
					hero.apply_critical_damage(buff_value)
				"charge_damage":
					hero.apply_charge_damage(buff_value)
				"immune_control":
					if buff_value:
						hero.apply_immune_control()

# 应用buff到所有英雄
func apply_buffs_to_all_heroes(heroes: Array[BattleHero]) -> void:
	for hero in heroes:
		apply_buff_to_hero(hero)

# 清除所有羁绊效果
func clear_all_synergies() -> void:
	var old_active = active_synergies.duplicate()
	
	active_synergies = {}
	current_buffs = {}
	
	# 发出取消所有羁绊的信号
	for synergy_name in old_active:
		synergy_deactivated.emit(synergy_name, old_active[synergy_name]["level"])
	
	# 通知UI更新
	ui_update_required.emit({})

# 获取羁绊的描述信息
func get_synergy_description(synergy_name: String, level: int) -> String:
	if synergy_name in synergy_effects and level in synergy_effects[synergy_name]:
		var effect_config = synergy_effects[synergy_name][level]
		return effect_config["description"] if "description" in effect_config else ""
	return ""

# 获取羁绊的图标名称（用于UI显示）
func get_synergy_icon(synergy_name: String) -> String:
	var icon_map = {
		"秦国": "qin_kingdom",
		"齐国": "qi_kingdom", 
		"骑兵": "cavalry",
		"谋士": "strategist",
		"将军": "general",
		"兵法": "tactics"
	}
	return icon_map.get(synergy_name, "default")

# 调试函数：打印当前激活的羁绊
func debug_print_active_synergies() -> void:
	print("=== 当前激活羁绊 ===")
	for synergy_name in active_synergies:
		var info = active_synergies[synergy_name]
		print("羁绊: %s (等级: %d, 数量: %d) - %s" % [synergy_name, info["level"], info["count"], info["description"]])
	
	if active_synergies.is_empty():
		print("无激活羁绊")
	
	print("=== 当前buff效果 ===")
	for buff_key in current_buffs:
		print("%s: %s" % [buff_key, str(current_buffs[buff_key])])
	
	if current_buffs.is_empty():
		print("无生效buff")