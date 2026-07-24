#!/bin/bash
# 完全清理并重新构建 Android 应用

set -e

echo "=== 完全清理并重新构建 ==="
echo ""

PROJECT_DIR="/Users/endymionyang/Documents/Codex/AIMessage/client/mobile"
cd "$PROJECT_DIR"

echo "1. 停止正在运行的应用..."
flutter devices
echo ""

echo "2. 清理 Flutter 缓存..."
flutter clean
echo ""

echo "3. 删除构建目录..."
rm -rf build/
rm -rf .dart_tool/
rm -rf android/.gradle/
rm -rf android/app/build/
rm -rf android/.idea/
rm -rf .flutter-plugins
rm -rf .flutter-plugins-dependencies
echo "清理完成"
echo ""

echo "4. 重新获取依赖..."
flutter pub get
echo ""

echo "5. 清理 Gradle 缓存..."
cd android
./gradlew clean
cd ..
echo ""

echo "6. 检查配置..."
echo ""
echo "API 配置:"
cat .env
echo ""
echo "网络安全配置:"
cat android/app/src/main/res/xml/network_security_config.xml | grep "192.168.1.13"
echo ""

echo "=== 清理完成 ==="
echo ""
echo "下一步:"
echo "1. 在手机上完全卸载旧应用"
echo "2. 运行: flutter run"
echo "3. 首次运行时点击'允许'网络权限"
echo ""
echo "现在运行应用..."
flutter run