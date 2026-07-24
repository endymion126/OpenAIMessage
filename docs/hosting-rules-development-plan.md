# 托管规则开发计划

## 一、需求分析

### 核心功能
- 托管规则按联系人/群配置
- 支持分时段切换（如：工作时间用工作分身，晚上用生活分身）
- 数据存储在用户手机端（本地存储）

### 数据结构
```
托管规则 {
  规则ID
  目标类型（联系人/群）
  目标名称
  目标ID（联系人ID或群ID）
  分身ID
  时间段列表（全天或指定时段）
  是否启用
  创建时间
  更新时间
}
```

## 二、技术方案

### 本地存储
- 使用 `shared_preferences` 存储简单配置
- 或使用 `hive` 存储结构化数据（推荐）

### 数据模型
```dart
// 托管规则
class HostingRule {
  String id;              // UUID
  String targetType;      // 'contact' | 'group'
  String targetName;      // 显示名称
  String? targetId;       // 联系人ID或群ID（可选，支持手动选择）
  String agentId;         // 绑定的分身ID
  List<TimeSlot> slots;   // 时间段列表
  bool enabled;           // 是否启用
  DateTime createdAt;
  DateTime updatedAt;
}

// 时间段
class TimeSlot {
  int startHour;    // 开始小时 (0-23)
  int startMinute;  // 开始分钟 (0-59)
  int endHour;      // 结束小时
  int endMinute;    // 结束分钟
  List<int> days;   // 星期几 (1-7, 1=周一)
}
```

## 三、开发任务

### Phase 1: 数据层 (2-3小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 1.1 添加依赖 | `pubspec.yaml` | 添加 `hive`, `hive_flutter` |
| 1.2 创建数据模型 | `lib/features/rules/models/hosting_rule.dart` | HostingRule, TimeSlot |
| 1.3 创建存储服务 | `lib/features/rules/services/rule_storage_service.dart` | Hive CRUD 操作 |
| 1.4 初始化 Hive | `lib/main.dart` | 应用启动时初始化 |

### Phase 2: 规则列表页 (2小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 2.1 创建规则列表页 | `lib/features/rules/pages/rules_list_page.dart` | 显示所有托管规则 |
| 2.2 添加路由 | `lib/core/router/app_router.dart` | `/agents/:id/rules` |
| 2.3 空状态UI | - | 无规则时显示引导 |

### Phase 3: 规则编辑页 (3-4小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 3.1 创建规则编辑页 | `lib/features/rules/pages/rule_edit_page.dart` | 新建/编辑规则 |
| 3.2 目标选择器 | - | 选择联系人/群（支持手动输入） |
| 3.3 时间段选择器 | - | 时间选择UI，支持多时段 |
| 3.4 分身选择器 | - | 选择绑定的分身 |
| 3.5 保存/删除逻辑 | - | 本地存储操作 |

### Phase 4: 规则执行逻辑 (待定)

| 任务 | 说明 |
|------|------|
| 4.1 后台监听 | 监听消息事件，匹配规则 |
| 4.2 时间匹配 | 判断当前时间是否匹配规则 |
| 4.3 分身切换 | 自动切换分身处理消息 |

## 四、UI 设计参考

### 规则列表页
```
┌─────────────────────────────┐
│ 托管规则                     │
├─────────────────────────────┤
│ + 新建规则                   │
├─────────────────────────────┤
│ 📋 老板（联系人）            │
│    分身: 工作助手            │
│    ⏰ 工作日 09:00-18:00     │
│    [启用] [编辑]             │
├─────────────────────────────┤
│ 👥 产品群（群）              │
│    分身: 技术顾问            │
│    ⏰ 全天                    │
│    [暂停] [编辑]             │
└─────────────────────────────┘
```

### 规则编辑页
```
┌─────────────────────────────┐
│ 新建规则              [保存] │
├─────────────────────────────┤
│ 目标类型                     │
│ ○ 联系人  ● 群              │
├─────────────────────────────┤
│ 名称                         │
│ [产品讨论群            ]     │
├─────────────────────────────┤
│ 绑定分身                     │
│ [技术顾问          ▼]        │
├─────────────────────────────┤
│ 时间段                       │
│ ┌─────────────────────────┐ │
│ │ 工作日 09:00 - 18:00  [×]│ │
│ │ 周六   10:00 - 12:00  [×]│ │
│ └─────────────────────────┘ │
│ [+ 添加时间段]               │
├─────────────────────────────┤
│ [删除规则]                   │
└─────────────────────────────┘
```

## 五、文件结构

```
client/mobile/lib/features/rules/
├── models/
│   └── hosting_rule.dart        # 数据模型
├── services/
│   └── rule_storage_service.dart # 本地存储服务
├── pages/
│   ├── rules_list_page.dart     # 规则列表页
│   └── rule_edit_page.dart      # 规则编辑页
├── widgets/
│   ├── time_slot_editor.dart    # 时间段编辑器
│   └── target_selector.dart     # 目标选择器
└── providers/
    └── rules_provider.dart      # Riverpod Provider
```

## 六、预估工时

| 阶段 | 工时 |
|------|------|
| Phase 1: 数据层 | 2-3 小时 |
| Phase 2: 规则列表页 | 2 小时 |
| Phase 3: 规则编辑页 | 3-4 小时 |
| Phase 4: 规则执行 | 待定 |
| **总计** | **7-9 小时** |

## 七、技术要点

### Hive 初始化
```dart
// main.dart
await Hive.initFlutter();
Hive.registerAdapter(HostingRuleAdapter());
Hive.registerAdapter(TimeSlotAdapter());
```

### 时间匹配逻辑
```dart
bool isTimeSlotActive(TimeSlot slot, DateTime now) {
  if (!slot.days.contains(now.weekday)) return false;
  
  final start = TimeOfDay(hour: slot.startHour, minute: slot.startMinute);
  final end = TimeOfDay(hour: slot.endHour, minute: slot.endMinute);
  final current = TimeOfDay(hour: now.hour, minute: now.minute);
  
  return _isAfterOrEqual(current, start) && _isBeforeOrEqual(current, end);
}
```

### 规则优先级
- 精确匹配优先于模糊匹配
- 联系人规则优先于群规则
- 启用状态优先于禁用状态