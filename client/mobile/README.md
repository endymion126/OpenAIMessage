# AIMessage Client - Flutter App

## 目录结构

```
lib/
├── core/               # 核心基础设施
│   ├── network/        # API客户端、WebSocket
│   ├── storage/        # 本地数据库(Drift)、安全存储
│   ├── state/          # 全局状态管理(Riverpod)
│   └── utils/          # 工具函数、扩展
├── features/           # 功能模块(按领域划分)
│   ├── auth/           # 登录注册
│   ├── chat/           # 消息、会话
│   ├── agents/         # 分身管理、托管规则
│   ├── moments/        # 轻友圈
│   ├── relationships/  # 关系健康、社交日历
│   └── settings/       # 设置、隐私
└── shared/             # 共享UI组件
    ├── widgets/        # 通用组件
    ├── theme/          # 主题、颜色
    └── constants/      # 常量定义
```

## 技术栈

- **框架**: Flutter 3.x
- **状态管理**: Riverpod
- **本地数据库**: Drift (SQLite + SQLCipher加密)
- **网络**: Dio + web_socket_channel
- **路由**: go_router

## 快速开始

```bash
# 安装依赖
flutter pub get

# 运行开发
flutter run

# 构建APK/IPA
flutter build apk
flutter build ios
```