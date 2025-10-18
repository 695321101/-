extends KinematicBody2D
class_name BattleHero

# 英雄数据资源
@export var data: HeroData

# 节点引用
@onready var sprite: Sprite2D = $Sprite2D
@onready var health_label: Label = $HealthLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

# 状态枚举
enum HeroState {
    IDLE,      # 待机
    MOVING,    # 移动
    ATTACKING  # 攻击
}

# 当前状态
var current_state: HeroState = HeroState.IDLE

# 战斗属性
var current_health: int = 0
var target_enemy: BattleHero = null
var attack_timer: float = 0.0
var attack_cooldown: float = 2.0  # 攻击冷却时间（秒）

# 移动参数
var speed: float = 100.0
var move_direction: Vector2 = Vector2.ZERO

# 动画相关
var animation_player: AnimationPlayer
var idle_animation: String = "idle"
var attack_animation: String = "attack"
var death_animation: String = "death"

# 信号定义
signal hero_died(hero: BattleHero)
signal hero_attacked(target: BattleHero, damage: int)
signal health_changed(new_health: int, max_health: int)

func _ready():
    # 初始化英雄数据
    _initialize_hero()
    
    # 连接信号
    health_changed.connect(_on_health_changed)
    
    # 设置初始状态
    set_state(HeroState.IDLE)

# 初始化英雄数据
func _initialize_hero():
    if data:
        current_health = data.health
        _update_health_label()
        
        # 初始化基础属性
        _initialize_base_attributes()
        
        # 设置碰撞盒大小（根据精灵大小调整）
        if sprite.texture:
            var texture_size = sprite.texture.get_size()
            if collision_shape and collision_shape.shape is RectangleShape2D:
                collision_shape.shape.extents = texture_size / 2

# 设置状态
func set_state(new_state: HeroState):
    if current_state == new_state:
        return
    
    current_state = new_state
    _on_state_changed()

# 状态改变时的处理
func _on_state_changed():
    match current_state:
        HeroState.IDLE:
            _play_animation(idle_animation)
            move_direction = Vector2.ZERO
            
        HeroState.MOVING:
            _play_animation(idle_animation)  # 移动时播放待机动画
            
        HeroState.ATTACKING:
            _play_animation(attack_animation)
            attack_timer = 0.0

# 播放动画
func _play_animation(anim_name: String):
    if animation_player and animation_player.has_animation(anim_name):
        animation_player.play(anim_name)

# 检测敌人
func detect_enemy() -> BattleHero:
    # 简单的敌人检测逻辑（实际游戏中需要更复杂的检测机制）
    var enemies = get_tree().get_nodes_in_group("enemies")
    if enemies.size() > 0:
        return enemies[0] as BattleHero
    return null

# 移动到目标位置
func move_to_target(target_position: Vector2):
    move_direction = (target_position - global_position).normalized()
    set_state(HeroState.MOVING)

# 攻击敌人
func attack_enemy():
    if target_enemy and current_state == HeroState.ATTACKING:
        var damage = data.attack
        
        # 模拟攻击逻辑
        print("英雄 ", data.name, " 攻击敌人，造成 ", damage, " 点伤害")
        
        # 发出攻击信号
        hero_attacked.emit(target_enemy, damage)
        
        # 重置攻击计时器
        attack_timer = 0.0

# 受到伤害
func take_damage(damage: int):
    current_health -= damage
    current_health = max(0, current_health)
    
    # 发出生命值变化信号
    health_changed.emit(current_health, data.health)
    
    # 检查是否死亡
    if current_health <= 0:
        die()

# 死亡处理
func die():
    print("英雄 ", data.name, " 死亡")
    _play_animation(death_animation)
    
    # 发出死亡信号
    hero_died.emit(self)
    
    # 禁用碰撞和移动
    set_physics_process(false)
    collision_shape.disabled = true

# 更新生命值标签
func _update_health_label():
    if health_label:
        health_label.text = str(current_health) + "/" + str(data.health)

# 生命值变化回调
func _on_health_changed(new_health: int, max_health: int):
    _update_health_label()

# 设置目标敌人
func set_target(enemy: BattleHero):
    target_enemy = enemy
    if target_enemy:
        set_state(HeroState.MOVING)

# 物理处理
func _physics_process(delta):
    match current_state:
        HeroState.IDLE:
            # 检测敌人
            var enemy = detect_enemy()
            if enemy:
                set_target(enemy)
            
        HeroState.MOVING:
            if target_enemy:
                # 计算移动方向
                var direction = (target_enemy.global_position - global_position).normalized()
                
                # 移动到敌人位置
                var velocity = direction * speed * delta
                move_and_collide(velocity)
                
                # 检查是否到达攻击范围
                var distance_to_target = global_position.distance_to(target_enemy.global_position)
                if distance_to_target < 50.0:  # 攻击范围
                    set_state(HeroState.ATTACKING)
            else:
                set_state(HeroState.IDLE)
            
        HeroState.ATTACKING:
            if target_enemy:
                # 更新攻击计时器
                attack_timer += delta
                
                # 检查攻击冷却
                if attack_timer >= attack_cooldown:
                    attack_enemy()
                
                # 检查目标是否死亡或超出范围
                if not is_instance_valid(target_enemy) or global_position.distance_to(target_enemy.global_position) > 100.0:
                    set_state(HeroState.IDLE)
                    target_enemy = null
            else:
                set_state(HeroState.IDLE)

# 获取英雄信息
func get_hero_info() -> String:
    if data:
        return data.get_info()
    return "未设置英雄数据"

# 检查是否存活
func is_alive() -> bool:
    return current_health > 0

# 重置英雄状态
func reset():
    if data:
        current_health = data.health
    current_state = HeroState.IDLE
    target_enemy = null
    attack_timer = 0.0
    collision_shape.disabled = false
    set_physics_process(true)
    _update_health_label()
    set_state(HeroState.IDLE)

# 设置动画播放器
func set_animation_player(anim_player: AnimationPlayer):
    animation_player = anim_player

# 获取当前状态名称
func get_state_name() -> String:
    match current_state:
        HeroState.IDLE: return "待机"
        HeroState.MOVING: return "移动"
        HeroState.ATTACKING: return "攻击"
        _: return "未知"

# === 羁绊系统buff相关方法 ===

# Buff相关变量
var base_attack: int = 0
var base_health: int = 0
var base_speed: float = 100.0
var base_defense: float = 0.0
var base_attack_range: float = 50.0
var base_skill_cooldown: float = 2.0
var base_critical_chance: float = 0.0
var base_critical_damage: float = 1.5

# 当前buff效果
var attack_buff_multiplier: float = 1.0
var health_buff_multiplier: float = 1.0
var speed_buff_multiplier: float = 1.0
var defense_buff_multiplier: float = 1.0
var attack_range_buff_multiplier: float = 1.0
var skill_cooldown_reduction: float = 0.0
var skill_power_buff_multiplier: float = 1.0
var critical_chance_buff: float = 0.0
var critical_damage_buff: float = 0.0
var charge_damage_buff: float = 0.0
var immune_control: bool = false

# 初始化基础属性
func _initialize_base_attributes():
    if data:
        base_attack = data.attack
        base_health = data.health
        base_speed = speed
        # 其他基础属性可以根据需要设置

# 重置所有buff效果
func reset_buffs():
    attack_buff_multiplier = 1.0
    health_buff_multiplier = 1.0
    speed_buff_multiplier = 1.0
    defense_buff_multiplier = 1.0
    attack_range_buff_multiplier = 1.0
    skill_cooldown_reduction = 0.0
    skill_power_buff_multiplier = 1.0
    critical_chance_buff = 0.0
    critical_damage_buff = 0.0
    charge_damage_buff = 0.0
    immune_control = false
    
    # 重新计算当前属性
    _recalculate_attributes()

# 重新计算当前属性
func _recalculate_attributes():
    if data:
        # 计算当前攻击力
        data.attack = int(base_attack * attack_buff_multiplier)
        
        # 计算当前生命值
        var max_health = int(base_health * health_buff_multiplier)
        # 保持当前生命值比例
        var health_ratio = float(current_health) / float(data.health) if data.health > 0 else 1.0
        data.health = max_health
        current_health = int(max_health * health_ratio)
        
        # 计算当前速度
        speed = base_speed * speed_buff_multiplier
        
        # 更新生命值标签
        _update_health_label()

# === Buff应用方法 ===

func apply_attack_buff(multiplier: float):
    attack_buff_multiplier *= (1.0 + multiplier)
    _recalculate_attributes()

func apply_health_buff(multiplier: float):
    health_buff_multiplier *= (1.0 + multiplier)
    _recalculate_attributes()

func apply_speed_buff(multiplier: float):
    speed_buff_multiplier *= (1.0 + multiplier)
    _recalculate_attributes()

func apply_defense_buff(multiplier: float):
    defense_buff_multiplier *= (1.0 + multiplier)

func apply_attack_range_buff(multiplier: float):
    attack_range_buff_multiplier *= (1.0 + multiplier)

func apply_cooldown_reduction(reduction: float):
    skill_cooldown_reduction += reduction
    attack_cooldown = base_skill_cooldown * (1.0 - skill_cooldown_reduction)

func apply_skill_power_buff(multiplier: float):
    skill_power_buff_multiplier *= (1.0 + multiplier)

func apply_critical_chance(chance: float):
    critical_chance_buff += chance

func apply_critical_damage(damage: float):
    critical_damage_buff += damage

func apply_charge_damage(damage: float):
    charge_damage_buff += damage

func apply_immune_control():
    immune_control = true

# 获取当前buff信息（用于调试）
func get_buff_info() -> String:
    var info = ""
    info += "攻击力: +" + str(int((attack_buff_multiplier - 1.0) * 100)) + "%\n"
    info += "生命值: +" + str(int((health_buff_multiplier - 1.0) * 100)) + "%\n"
    info += "速度: +" + str(int((speed_buff_multiplier - 1.0) * 100)) + "%\n"
    info += "冷却缩减: " + str(int(skill_cooldown_reduction * 100)) + "%\n"
    if immune_control:
        info += "免疫控制\n"
    return info

# === 对象池支持方法 ===

# 对象池激活时调用
func on_pool_activate():
    # 重置英雄状态
    reset()
    # 确保可见
    visible = true
    # 启用物理处理
    set_physics_process(true)

# 对象池回收时调用
func on_pool_return():
    # 停止所有动作
    set_physics_process(false)
    # 隐藏英雄
    visible = false
    # 重置所有状态
    reset()

# 重置英雄状态（对象池重用）
func reset():
    if data:
        current_health = data.health
    current_state = HeroState.IDLE
    target_enemy = null
    attack_timer = 0.0
    
    # 重置碰撞
    if collision_shape:
        collision_shape.disabled = false
    
    # 重置buff效果
    reset_buffs()
    
    # 更新生命值标签
    _update_health_label()
    
    # 设置初始状态
    set_state(HeroState.IDLE)