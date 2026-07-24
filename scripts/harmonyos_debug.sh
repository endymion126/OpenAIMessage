#!/bin/bash
# 鸿蒙系统网络调试脚本

echo "=========================================="
echo "鸿蒙系统网络调试"
echo "=========================================="
echo ""

PROJECT_DIR="/Users/endymionyang/Documents/Codex/AIMessage/client/mobile"
cd "$PROJECT_DIR"

echo "1. 检查配置文件"
echo "---"
echo "API 地址:"
cat .env | grep API_BASE_URL
echo ""

echo "2. 测试后端连接"
echo "---"
echo "本地测试:"
curl -s http://127.0.0.1:8080/health | python3 -m json.tool 2>/dev/null || echo "❌ 连接失败"
echo ""

echo "局域网测试:"
curl -s http://192.168.1.13:8080/health | python3 -m json.tool 2>/dev/null || echo "❌ 连接失败"
echo ""

echo "3. 检查网络安全配置"
echo "---"
echo "AndroidManifest:"
cat android/app/src/main/AndroidManifest.xml | grep -E "usesCleartextTraffic|networkSecurityConfig"
echo ""

echo "网络安全配置:"
cat android/app/src/main/res/xml/network_security_config.xml
echo ""

echo "4. 查看应用日志方法"
echo "---"
echo "运行应用时，使用以下命令查看详细日志："
echo ""
echo "  flutter run --verbose"
echo ""
echo "或使用 adb logcat："
echo ""
echo "  adb logcat | grep -E 'DioException|SocketException|AIMessage'"
echo ""

echo "5. 建议尝试的解决方案"
echo "---"
echo "方案 1: 使用模拟器测试"
echo "  - 启动 Android Studio 模拟器"
echo "  - 修改 .env 为: API_BASE_URL=http://10.0.2.2:8080"
echo "  - flutter run"
echo ""
echo "方案 2: 查看详细错误日志"
echo "  - flutter run --verbose"
echo "  - 观察完整的错误堆栈"
echo ""
echo "方案 3: 测试 HTTPS"
echo "  - 给后端配置 HTTPS"
echo "  - 鸿蒙可能对 HTTPS 更友好"
echo ""

echo "=========================================="
echo "现在运行应用并查看详细日志"
echo "=========================================="
echo ""

# 运行应用并显示详细日志
flutter run --verbose 2>&1 | tee /tmp/flutter_debug.log