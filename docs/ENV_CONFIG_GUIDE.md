# 环境配置使用指南

## ✅ 已配置环境变量系统

### 配置文件

```
client/mobile/
├── .env          # 默认配置（已配置为你的地址）
├── .env.dev      # 开发环境配置
├── .env.prod     # 生产环境配置
└── .env.example  # 配置说明
```

---

## 🎯 使用方法

### 方式 1: 直接运行（推荐）

```bash
cd client/mobile
flutter run

# 会自动使用 .env 文件中的配置
# API_BASE_URL=http://192.168.1.13:8080
# WS_URL=ws://192.168.1.13:8080/ws
```

### 方式 2: 指定环境配置

```bash
# 开发环境
flutter run --dart-define-from-file=.env.dev

# 生产环境
flutter build apk --dart-define-from-file=.env.prod
```

### 方式 3: 命令行参数（临时）

```bash
flutter run \
  --dart-define=API_BASE_URL=http://192.168.1.13:8080 \
  --dart-define=WS_URL=ws://192.168.1.13:8080/ws
```

---

## 📝 当前配置

### `.env` 文件内容
```
API_BASE_URL=http://192.168.1.13:8080
WS_URL=ws://192.168.1.13:8080/ws
```

### `.env.dev` 文件内容
```
API_BASE_URL=http://192.168.1.13:8080
WS_URL=ws://192.168.1.13:8080/ws
```

---

## 🔧 工作原理

### 优先级顺序

1. **环境变量文件** (`.env`) - 最高优先级
2. **编译时常量** (`--dart-define`)
3. **代码默认值** - 最低优先级

### 代码实现

```dart
// lib/core/network/api_client.dart
final baseUrl = dotenv.env['API_BASE_URL'] ?? 
    const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://192.168.1.13:8080',
    );
```

---

## 📱 测试验证

### 1. 检查配置加载

运行应用后，在控制台查看：
```
API Base URL: http://192.168.1.13:8080
WebSocket URL: ws://192.168.1.13:8080/ws
```

### 2. 验证连接

```bash
# 测试 API 连接
curl http://192.168.1.13:8080/health

# 应该返回
{"status":"ok","time":"...","version":"0.1.0"}
```

---

## 🚀 快速启动

```bash
# 1. 确保后端运行
cd /Users/endymionyang/Documents/Codex/AIMessage/server
./bin/api-gateway

# 2. 启动前端（自动使用配置）
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter run

# 3. 查看控制台输出
# API Base URL: http://192.168.1.13:8080
```

---

## ⚠️ 注意事项

### 1. 配置文件格式
- 不要加引号
- 不要有空格
- 每行一个变量

### 2. 修改配置后
- 需要重新运行应用
- iOS/macOS 可能需要完全停止并重启

### 3. 网络要求
- 确保设备和服务器在同一局域网
- 确保防火墙允许访问

---

## 🎯 当前地址

你的配置已设置为：
- **API**: `http://192.168.1.13:8080`
- **WebSocket**: `ws://192.168.1.13:8080/ws`

现在运行应用会自动使用这些地址！