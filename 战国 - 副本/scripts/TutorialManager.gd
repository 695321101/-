extends CanvasLayer

# 新手引导步骤定义
var tutorial_steps = [
    {
        "text": "欢迎来到《战国风云》！首先点击商店按钮购买英雄",
        "target_node": "商店按钮",
        "action": "click",
        "completed": false
    },
    {
        "text": "很好！现在在商店中选择一个英雄并购买",
        "target_node": "英雄购买按钮",
        "action": "click",
        "completed": false
    },
    {
        "text": "购买成功！现在将英雄拖动到战场上进行布阵",
        "target_node": "英雄卡牌",
        "action": "drag",
        "completed": false
    },
    {
        "text": "布阵完成！点击开始战斗按钮开始游戏",
        "target_node": "开始战斗按钮",
        "action": "click",
        "completed": false
    }
]

# 当前步骤索引
var current_step_index = 0

# UI节点引用
var tutorial_panel: Panel
var tutorial_text: Label
var mask_layer: ColorRect
var highlight_rect: ColorRect
var continue_button: Button

# 遮罩颜色
var mask_color = Color(0, 0, 0, 0.7)
var highlight_color = Color(1, 0.8, 0, 0.3)

# 信号定义
signal tutorial_started()
signal tutorial_step_changed(step_index, step_data)
signal tutorial_completed()

func _ready():
    # 初始化UI节点
    initialize_ui()
    
    # 开始新手引导
    start_tutorial()

# 初始化UI组件
func initialize_ui():
    # 创建遮罩层
    mask_layer = ColorRect.new()
    mask_layer.color = mask_color
    mask_layer.size = get_viewport().size
    mask_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(mask_layer)
    
    # 创建高亮矩形
    highlight_rect = ColorRect.new()
    highlight_rect.color = highlight_color
    highlight_rect.size = Vector2(100, 100)
    highlight_rect.position = Vector2.ZERO
    highlight_rect.visible = false
    add_child(highlight_rect)
    
    # 创建引导面板
    tutorial_panel = Panel.new()
    tutorial_panel.size = Vector2(400, 150)
    tutorial_panel.position = Vector2(50, get_viewport().size.y - 200)
    tutorial_panel.visible = false
    add_child(tutorial_panel)
    
    # 创建引导文本
    tutorial_text = Label.new()
    tutorial_text.size = Vector2(380, 100)
    tutorial_text.position = Vector2(10, 10)
    tutorial_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tutorial_text.text = ""
    tutorial_panel.add_child(tutorial_text)
    
    # 创建继续按钮
    continue_button = Button.new()
    continue_button.text = "继续"
    continue_button.size = Vector2(100, 30)
    continue_button.position = Vector2(150, 110)
    continue_button.visible = false
    continue_button.connect("pressed", Callable(self, "_on_continue_button_pressed"))
    tutorial_panel.add_child(continue_button)

# 开始新手引导
func start_tutorial():
    emit_signal("tutorial_started")
    current_step_index = 0
    show_current_step()

# 显示当前步骤
func show_current_step():
    if current_step_index >= tutorial_steps.size():
        complete_tutorial()
        return
    
    var current_step = tutorial_steps[current_step_index]
    emit_signal("tutorial_step_changed", current_step_index, current_step)
    
    # 显示引导文本
    tutorial_text.text = current_step["text"]
    tutorial_panel.visible = true
    
    # 高亮目标节点
    highlight_target_node(current_step["target_node"])
    
    # 根据操作类型设置交互
    setup_interaction_for_step(current_step["action"])

# 高亮目标节点
func highlight_target_node(node_path: String):
    var target_node = get_node_or_null(node_path)
    if target_node and target_node is Control:
        var target_control = target_node as Control
        var global_pos = target_control.global_position
        var size = target_control.size
        
        # 设置高亮矩形位置和大小
        highlight_rect.size = size + Vector2(20, 20)  # 稍微放大一点
        highlight_rect.position = global_pos - Vector2(10, 10)
        highlight_rect.visible = true
        
        # 在遮罩上挖洞
        create_mask_hole(global_pos, size)
    else:
        print("警告：找不到目标节点: ", node_path)
        highlight_rect.visible = false

# 在遮罩上创建洞（高亮区域）
func create_mask_hole(position: Vector2, size: Vector2):
    # 这里可以使用Shader来实现更复杂的遮罩效果
    # 当前使用简单的矩形高亮
    pass

# 根据步骤类型设置交互
func setup_interaction_for_step(action_type: String):
    match action_type:
        "click":
            # 对于点击操作，需要监听目标节点的点击事件
            setup_click_interaction()
        "drag":
            # 对于拖动操作，需要监听拖动事件
            setup_drag_interaction()
        _:
            # 默认显示继续按钮
            continue_button.visible = true

# 设置点击交互
func setup_click_interaction():
    var current_step = tutorial_steps[current_step_index]
    var target_node = get_node_or_null(current_step["target_node"])
    
    if target_node and target_node is BaseButton:
        var button = target_node as BaseButton
        # 临时连接按钮的按下信号
        if not button.is_connected("pressed", Callable(self, "_on_target_button_pressed")):
            button.connect("pressed", Callable(self, "_on_target_button_pressed"))
    
    continue_button.visible = false

# 设置拖动交互
func setup_drag_interaction():
    var current_step = tutorial_steps[current_step_index]
    var target_node = get_node_or_null(current_step["target_node"])
    
    if target_node and target_node is Control:
        # 监听拖动相关事件
        target_node.connect("gui_input", Callable(self, "_on_target_drag_input"))
    
    continue_button.visible = false

# 目标按钮被按下时的处理
func _on_target_button_pressed():
    complete_current_step()

# 目标拖动输入处理
func _on_target_drag_input(event: InputEvent):
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_LEFT:
        # 检测到拖动操作
        complete_current_step()

# 继续按钮按下
func _on_continue_button_pressed():
    complete_current_step()

# 完成当前步骤
func complete_current_step():
    if current_step_index < tutorial_steps.size():
        tutorial_steps[current_step_index]["completed"] = true
        current_step_index += 1
        
        # 清理当前步骤的交互连接
        cleanup_current_step()
        
        # 显示下一步
        show_current_step()

# 清理当前步骤的交互连接
func cleanup_current_step():
    if current_step_index < tutorial_steps.size():
        var current_step = tutorial_steps[current_step_index]
        var target_node = get_node_or_null(current_step["target_node"])
        
        if target_node:
            if target_node.is_connected("pressed", Callable(self, "_on_target_button_pressed")):
                target_node.disconnect("pressed", Callable(self, "_on_target_button_pressed"))
            
            if target_node.is_connected("gui_input", Callable(self, "_on_target_drag_input")):
                target_node.disconnect("gui_input", Callable(self, "_on_target_drag_input"))

# 完成整个引导
func complete_tutorial():
    tutorial_panel.visible = false
    highlight_rect.visible = false
    mask_layer.visible = false
    
    emit_signal("tutorial_completed")
    print("新手引导完成！")

# 跳过引导
func skip_tutorial():
    complete_tutorial()

# 重置引导
func reset_tutorial():
    for step in tutorial_steps:
        step["completed"] = false
    
    current_step_index = 0
    start_tutorial()

# 获取当前步骤信息
func get_current_step() -> Dictionary:
    if current_step_index < tutorial_steps.size():
        return tutorial_steps[current_step_index]
    return {}

# 检查引导是否完成
func is_tutorial_completed() -> bool:
    return current_step_index >= tutorial_steps.size()

# 处理窗口大小变化
func _notification(what):
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        # 窗口失去焦点时暂停引导
        pass
    elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
        # 窗口获得焦点时恢复引导
        pass
    elif what == NOTIFICATION_RESIZED:
        # 窗口大小变化时更新UI
        if mask_layer:
            mask_layer.size = get_viewport().size
        if tutorial_panel:
            tutorial_panel.position.y = get_viewport().size.y - 200