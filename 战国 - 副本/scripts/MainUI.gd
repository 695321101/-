extends CanvasLayer

# 界面节点引用
@onready var margin_container: MarginContainer = $MarginContainer
@onready var vbox_container: VBoxContainer = $MarginContainer/VBoxContainer
@onready var top_info: PanelContainer = $MarginContainer/VBoxContainer/TopInfo
@onready var battle_area: PanelContainer = $MarginContainer/VBoxContainer/BattleArea
@onready var bottom_actions: PanelContainer = $MarginContainer/VBoxContainer/BottomActions
@onready var formation_button: Button = $MarginContainer/VBoxContainer/BottomActions/HBoxContainer2/ButtonArea/FormationButton
@onready var equipment_button: Button = $MarginContainer/VBoxContainer/BottomActions/HBoxContainer2/ButtonArea/EquipmentButton

# 屏幕尺寸
var screen_width: int = 1080
var screen_height: int = 1920

func _ready():
	# 连接按钮信号
	formation_button.pressed.connect(_on_formation_button_pressed)
	equipment_button.pressed.connect(_on_equipment_button_pressed)
	
	# 初始化屏幕适配
	_setup_screen_adaptation()
	
	# 初始化界面数据
	_initialize_ui_data()

# 屏幕适配设置
func _setup_screen_adaptation():
	# 获取当前窗口尺寸
	var window_size = get_viewport().get_visible_rect().size
	
	# 设置CanvasLayer的缩放
	scale = Vector2(window_size.x / screen_width, window_size.y / screen_height)
	
	# 设置MarginContainer的边距
	var margin = 20 * min(scale.x, scale.y)
	margin_container.add_theme_constant_override("margin_left", margin)
	margin_container.add_theme_constant_override("margin_top", margin)
	margin_container.add_theme_constant_override("margin_right", margin)
	margin_container.add_theme_constant_override("margin_bottom", margin)
	
	# 设置各区域的最小高度
	var top_height = window_size.y * 0.1
	var battle_height = window_size.y * 0.6
	var bottom_height = window_size.y * 0.3
	
	top_info.custom_minimum_size.y = top_height
	battle_area.custom_minimum_size.y = battle_height
	bottom_actions.custom_minimum_size.y = bottom_height
	
	print("屏幕适配完成 - 窗口尺寸: ", window_size, " 缩放比例: ", scale)

# 初始化界面数据
func _initialize_ui_data():
	# 这里可以设置初始的游戏数据
	# 例如：金币数量、等级、回合数等
	print("界面数据初始化完成")

# 阵容按钮点击事件
func _on_formation_button_pressed():
	print("打开阵容界面")
	# 这里可以添加打开阵容界面的逻辑
	# 例如：加载阵容场景、显示阵容面板等

# 装备按钮点击事件
func _on_equipment_button_pressed():
	print("打开装备界面")
	# 这里可以添加打开装备界面的逻辑

# 更新金币显示
func update_coin_amount(amount: int):
	var coin_label = $MarginContainer/VBoxContainer/TopInfo/HBoxContainer/CoinInfo/CoinLabel
	coin_label.text = str(amount)

# 更新等级显示
func update_level(level: int):
	var level_label = $MarginContainer/VBoxContainer/TopInfo/HBoxContainer/LevelInfo
	level_label.text = "等级 " + str(level)

# 更新回合数显示
func update_round(round_num: int):
	var round_label = $MarginContainer/VBoxContainer/TopInfo/HBoxContainer/RoundInfo
	round_label.text = "回合 " + str(round_num)

# 窗口尺寸变化时的处理
func _notification(what):
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		# 窗口尺寸变化时重新适配屏幕
		_setup_screen_adaptation()

# 设置战斗场景
func set_battle_scene(scene_path: String):
	var battle_viewport = $MarginContainer/VBoxContainer/BattleArea/BattleViewport
	var battle_scene = battle_viewport.get_child(0)
	
	# 移除现有场景
	if battle_scene:
		battle_scene.queue_free()
	
	# 加载新场景
	var new_scene = load(scene_path).instantiate()
	battle_viewport.add_child(new_scene)

# 更新商店英雄卡片
func update_shop_cards(card_data: Array):
	var shop_area = $MarginContainer/VBoxContainer/BottomActions/HBoxContainer2/ShopArea
	var cards = shop_area.get_children()
	
	for i in range(min(cards.size(), card_data.size())):
		var card = cards[i]
		var data = card_data[i]
		# 这里可以设置卡片的纹理、名称等
		# card.texture = load(data.texture_path)
		print("更新商店卡片 ", i, ": ", data)