# 《战国风云》新手引导UI配置说明

## 遮罩UI节点配置

### 1. 遮罩层级结构

在Godot编辑器中创建以下UI节点结构：

```
CanvasLayer (TutorialManager)
├── ColorRect (MaskLayer) - 半透明遮罩层
├── ColorRect (HighlightRect) - 高亮区域
└── Panel (TutorialPanel)
    ├── Label (TutorialText) - 引导文本
    └── Button (ContinueButton) - 继续按钮
```

### 2. 节点详细配置

#### MaskLayer (ColorRect)
- **锚点**: 全屏 (0,0 到 1,1)
- **颜色**: RGBA(0, 0, 0, 0.7) - 70%透明度的黑色
- **鼠标过滤**: Ignore - 允许点击穿透到下层UI
- **Z索引**: 1000 - 确保在最上层

#### HighlightRect (ColorRect)
- **颜色**: RGBA(1, 0.8, 0, 0.3) - 30%透明度的橙色高亮
- **边框**: 添加2像素的白色边框
- **Z索引**: 1001 - 在遮罩层之上

#### TutorialPanel (Panel)
- **位置**: 屏幕底部 (X:50, Y:屏幕高度-200)
- **尺寸**: 400x150像素
- **样式**: 使用半透明背景
- **Z索引**: 1002 - 在最上层

#### TutorialText (Label)
- **位置**: (10, 10)
- **尺寸**: 380x100像素
- **自动换行**: 启用
- **字体**: 使用游戏主字体
- **对齐**: 居中对齐

#### ContinueButton (Button)
- **位置**: (150, 110)
- **尺寸**: 100x30像素
- **文本**: "继续"
- **样式**: 使用游戏按钮样式

## 3. 场景集成配置

### 主场景集成
在Main.tscn场景中添加TutorialManager：

```gdscript
# 在MainUI.gd中添加
var tutorial_manager: TutorialManager

func _ready():
    # 创建新手引导管理器
    tutorial_manager = preload("res://scripts/TutorialManager.gd").new()
    add_child(tutorial_manager)
    
    # 连接信号
    tutorial_manager.tutorial_completed.connect(_on_tutorial_completed)

func _on_tutorial_completed():
    print("新手引导完成，开始正常游戏")
```

### 目标节点路径配置
确保以下节点路径在场景中存在：

```gdscript
# 商店按钮路径
"商店按钮"  # 例如: "MainUI/ShopButton"

# 英雄购买按钮路径  
"英雄购买按钮"  # 例如: "ShopUI/HeroBuyButton"

# 英雄卡牌路径
"英雄卡牌"  # 例如: "HeroSelection/HeroCard"

# 开始战斗按钮路径
"开始战斗按钮"  # 例如: "BattleUI/StartBattleButton"
```

## 4. 高级遮罩效果（可选）

### 使用Shader实现圆形高亮
创建自定义Shader实现更美观的高亮效果：

```glsl
// highlight_shader.gdshader
shader_type canvas_item;

uniform vec2 center;
uniform float radius;
uniform float feather;

void fragment() {
    vec2 uv = UV;
    float dist = distance(uv, center);
    float alpha = smoothstep(radius - feather, radius + feather, dist);
    COLOR = vec4(1.0, 0.8, 0.0, alpha * 0.3);
}
```

### 动画效果
添加平滑的动画过渡：

```gdscript
# 在TutorialManager.gd中添加动画方法
func animate_highlight(target_position: Vector2, target_size: Vector2):
    var tween = create_tween()
    tween.tween_property(highlight_rect, "position", target_position, 0.3)
    tween.parallel().tween_property(highlight_rect, "size", target_size, 0.3)
```

## 5. 响应式设计

### 屏幕适配
确保UI在不同分辨率下正常显示：

```gdscript
func _notification(what):
    if what == NOTIFICATION_RESIZED:
        # 更新UI位置和大小
        update_ui_layout()

func update_ui_layout():
    var viewport_size = get_viewport().size
    
    # 更新遮罩层大小
    mask_layer.size = viewport_size
    
    # 更新引导面板位置
    tutorial_panel.position.y = viewport_size.y - 200
    
    # 更新高亮位置（如果需要）
    if current_step_index < tutorial_steps.size():
        var current_step = tutorial_steps[current_step_index]
        highlight_target_node(current_step["target_node"])
```

## 6. 性能优化建议

1. **对象池**: 复用UI节点避免频繁创建销毁
2. **纹理压缩**: 使用压缩格式减少内存占用
3. **批处理**: 合并相似的绘制调用
4. **LOD**: 根据距离调整UI细节级别

## 7. 测试要点

- 在不同分辨率下测试UI布局
- 测试点击穿透功能
- 验证信号连接正确性
- 检查内存泄漏情况
- 测试引导流程的完整性

这个配置提供了完整的新手引导UI系统，可以根据实际游戏UI结构调整节点路径和样式。