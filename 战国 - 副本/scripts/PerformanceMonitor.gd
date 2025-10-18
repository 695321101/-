extends Node

# 性能监控器脚本
class_name PerformanceMonitor

# 监控指标
var frame_times: Array[float] = []
var max_frame_samples = 60  # 记录60帧数据
var current_frame_time: float = 0.0
var frame_count: int = 0
var last_report_time: float = 0.0
var report_interval: float = 1.0  # 每秒报告一次

# 性能阈值
const MAX_FRAME_TIME = 16.67  # 60FPS对应的每帧时间(ms)
const CRITICAL_FRAME_TIME = 33.33  # 30FPS对应的每帧时间(ms)

# 信号定义
signal performance_report(fps: float, frame_time: float, memory_usage: int)
signal performance_warning(warning_type: String, details: Dictionary)

func _ready():
    # 设置物理处理优先级
    set_physics_process_priority(1000)  # 高优先级
    print("性能监控器已启动")

func _physics_process(delta):
    # 记录当前帧时间
    current_frame_time = Performance.get_monitor(Performance.TIME_PROCESS)
    
    # 添加到帧时间数组
    frame_times.append(current_frame_time)
    if frame_times.size() > max_frame_samples:
        frame_times.pop_front()
    
    frame_count += 1
    last_report_time += delta
    
    # 定期报告性能数据
    if last_report_time >= report_interval:
        report_performance()
        last_report_time = 0.0
    
    # 检测性能问题
    check_performance_issues()

# 报告性能数据
func report_performance():
    var avg_frame_time = calculate_average_frame_time()
    var fps = 1.0 / avg_frame_time if avg_frame_time > 0 else 0
    var memory_usage = Performance.get_monitor(Performance.MEMORY_STATIC)
    
    # 发出性能报告信号
    performance_report.emit(fps, avg_frame_time, memory_usage)
    
    # 控制台输出（调试时启用）
    if OS.is_debug_build():
        print("性能报告 - FPS: %.1f, 帧时间: %.2fms, 内存: %.2fMB" % [fps, avg_frame_time * 1000, memory_usage / 1024.0 / 1024.0])

# 计算平均帧时间
func calculate_average_frame_time() -> float:
    if frame_times.is_empty():
        return 0.0
    
    var total = 0.0
    for time in frame_times:
        total += time
    
    return total / frame_times.size()

# 检测性能问题
func check_performance_issues():
    var issues_detected = false
    
    # 检查帧时间
    if current_frame_time > CRITICAL_FRAME_TIME / 1000.0:  # 转换为秒
        emit_performance_warning("LOW_FPS", {
            "current_fps": 1.0 / current_frame_time,
            "frame_time": current_frame_time * 1000
        })
        issues_detected = true
    
    # 检查内存使用
    var memory_usage = Performance.get_monitor(Performance.MEMORY_STATIC)
    if memory_usage > 200 * 1024 * 1024:  # 200MB阈值
        emit_performance_warning("HIGH_MEMORY", {
            "memory_usage_mb": memory_usage / 1024.0 / 1024.0
        })
        issues_detected = true
    
    # 检查对象数量
    var object_count = Performance.get_monitor(Performance.OBJECT_COUNT)
    if object_count > 5000:
        emit_performance_warning("HIGH_OBJECT_COUNT", {
            "object_count": object_count
        })
        issues_detected = true

# 发出性能警告
func emit_performance_warning(warning_type: String, details: Dictionary):
    performance_warning.emit(warning_type, details)
    
    if OS.is_debug_build():
        var warning_msg = "性能警告: "
        match warning_type:
            "LOW_FPS":
                warning_msg += "低帧率 (%.1f FPS)" % details["current_fps"]
            "HIGH_MEMORY":
                warning_msg += "高内存使用 (%.1f MB)" % details["memory_usage_mb"]
            "HIGH_OBJECT_COUNT":
                warning_msg += "对象数量过多 (%d)" % details["object_count"]
        
        print(warning_msg)

# 获取详细性能数据
func get_detailed_performance_info() -> Dictionary:
    return {
        "fps": 1.0 / calculate_average_frame_time(),
        "frame_time_ms": calculate_average_frame_time() * 1000,
        "memory_usage_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0 / 1024.0,
        "object_count": Performance.get_monitor(Performance.OBJECT_COUNT),
        "node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
        "resource_count": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
        "render_objects": Performance.get_monitor(Performance.RENDER_OBJECTS_IN_FRAME),
        "render_vertices": Performance.get_monitor(Performance.RENDER_VERTICES_IN_FRAME)
    }

# 静态方法：快速性能检查
static func quick_performance_check() -> bool:
    var frame_time = Performance.get_monitor(Performance.TIME_PROCESS)
    return frame_time <= MAX_FRAME_TIME / 1000.0