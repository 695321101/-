extends PanelContainer

# 英雄卡片数据
var hero_id: int = 0
var hero_name: String = ""
var hero_cost: int = 0

# 节点引用
@onready var hero_avatar: Sprite2D = $VBoxContainer/HeroAvatar
@onready var hero_name_label: Label = $VBoxContainer/HeroInfo/HeroName
@onready var hero_cost_label: Label = $VBoxContainer/HeroInfo/HeroCost

# 动画相关
var tween: Tween
var original_scale: Vector2 = Vector2.ONE
var hover_scale: Vector2 = Vector2(1.1, 1.1)

# 信号定义
signal hero_card_clicked(hero_id: int, hero_name: String, hero_cost: int)

func _ready():
	# 初始化卡片显示
	_update_card_display()
	
	# 连接鼠标事件
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)
	
	# 创建Tween实例
	tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)

# 初始化英雄卡片数据
func initialize_card(id: int, name: String, cost: int):
	hero_id = id
	hero_name = name
	hero_cost = cost
	
	if is_inside_tree():
		_update_card_display()

# 更新卡片显示
func _update_card_display():
	hero_name_label.text = hero_name
	hero_cost_label.text = str(hero_cost) + " 费"
	
	# 根据费用设置不同的颜色
	match hero_cost:
		1:
			hero_cost_label.add_theme_color_override("font_color", Color.GREEN)
		2:
			hero_cost_label.add_theme_color_override("font_color", Color.BLUE)
		3:
			hero_cost_label.add_theme_color_override("font_color", Color.PURPLE)
		4:
			hero_cost_label.add_theme_color_override("font_color", Color.ORANGE)
		5:
			hero_cost_label.add_theme_color_override("font_color", Color.RED)

# 鼠标进入事件
func _on_mouse_entered():
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", hover_scale, 0.2)

# 鼠标离开事件
func _on_mouse_exited():
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", original_scale, 0.2)

# GUI输入事件处理
func _on_gui_input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			# 点击动画效果
			_play_click_animation()
			
			# 发出点击信号
			hero_card_clicked.emit(hero_id, hero_name, hero_cost)
			
			# 打印购买信息
			print("购买英雄：", hero_name, "，花费 ", hero_cost, " 金币")

# 播放点击动画
func _play_click_animation():
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.set_parallel(true)
	
	# 缩放动画
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), 0.1)
	tween.tween_property(self, "scale", hover_scale, 0.1).set_delay(0.1)

# 设置英雄头像纹理
func set_hero_avatar(texture_path: String):
	var texture = load(texture_path)
	if texture:
		hero_avatar.texture = texture

# 获取英雄信息
func get_hero_info() -> Dictionary:
	return {
		"id": hero_id,
		"name": hero_name,
		"cost": hero_cost
	}

# 设置卡片是否可用（灰色显示）
func set_card_enabled(enabled: bool):
	modulate = Color.WHITE if enabled else Color.GRAY
	self_disabled = not enabled

# 高亮显示卡片（用于选中状态）
func highlight_card(highlight: bool):
	if highlight:
		add_theme_stylebox_override("panel", load("res://ui/styles/hero_card_highlighted.tres"))
	else:
		add_theme_stylebox_override("panel", load("res://ui/styles/hero_card_normal.tres"))