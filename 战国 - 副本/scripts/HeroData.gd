extends Resource
class_name HeroData

# 英雄唯一ID
@export var id: int = 0

# 英雄名称
@export var name: String = ""

# 英雄费用（1-5费）
@export_range(1, 5) var cost: int = 1

# 初始生命值
@export_range(100, 1000) var health: int = 100

# 初始攻击力
@export_range(10, 200) var attack: int = 20

# 英雄羁绊（数组）
@export var synergies: Array[String] = []

# 英雄技能（字典）
@export var skill: Dictionary = {
    "name": "",
    "damage": 0,
    "cooldown": 0,
    "description": ""
}

# 构造函数 - 方便创建英雄数据
func _init(
    p_id: int = 0,
    p_name: String = "",
    p_cost: int = 1,
    p_health: int = 100,
    p_attack: int = 20,
    p_synergies: Array = [],
    p_skill: Dictionary = {}
):
    id = p_id
    name = p_name
    cost = p_cost
    health = p_health
    attack = p_attack
    synergies = p_synergies
    skill = p_skill

# 获取英雄信息字符串
func get_info() -> String:
    var info = "英雄: %s (ID: %d)\n" % [name, id]
    info += "费用: %d费\n" % cost
    info += "生命值: %d\n" % health
    info += "攻击力: %d\n" % attack
    info += "羁绊: %s\n" % ", ".join(synergies)
    info += "技能: %s (伤害: %d, 冷却: %d回合)\n" % [skill.get("name", ""), skill.get("damage", 0), skill.get("cooldown", 0)]
    info += "技能描述: %s" % skill.get("description", "")
    return info

# 检查是否包含特定羁绊
func has_synergy(synergy_name: String) -> bool:
    return synergies.has(synergy_name)

# 获取战斗力评分（简单的评分算法）
func get_power_score() -> int:
    var base_score = health + attack * 2
    var cost_multiplier = 1.0 + (cost - 1) * 0.2  # 费用越高，基础评分越高
    return int(base_score * cost_multiplier)

# 静态方法：创建示例英雄数据
static func create_sample_hero(hero_type: String) -> HeroData:
    match hero_type:
        "baqi":
            return HeroData.new(
                1, "白起", 3, 800, 120,
                ["秦国", "骑兵", "将军"],
                {
                    "name": "血战到底",
                    "damage": 180,
                    "cooldown": 3,
                    "description": "对敌方全体造成大量伤害，自身获得吸血效果"
                }
            )
        "sunbin":
            return HeroData.new(
                2, "孙膑", 2, 500, 80,
                ["齐国", "谋士", "兵法"],
                {
                    "name": "围魏救赵",
                    "damage": 100,
                    "cooldown": 2,
                    "description": "对单个目标造成伤害并使其眩晕一回合"
                }
            )
        _:
            return HeroData.new()

# 转换为字典格式（用于保存或网络传输）
func to_dict() -> Dictionary:
    return {
        "id": id,
        "name": name,
        "cost": cost,
        "health": health,
        "attack": attack,
        "synergies": synergies,
        "skill": skill
    }

# 从字典加载数据
func from_dict(data: Dictionary):
    id = data.get("id", 0)
    name = data.get("name", "")
    cost = data.get("cost", 1)
    health = data.get("health", 100)
    attack = data.get("attack", 20)
    synergies = data.get("synergies", [])
    skill = data.get("skill", {})