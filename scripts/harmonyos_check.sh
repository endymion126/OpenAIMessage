#!/bin/bash
# 鸿蒙系统网络权限检查清单

echo "=========================================="
echo "鸿蒙系统 (HarmonyOS) 网络权限配置"
echo "=========================================="
echo ""
echo "📱 在手机上执行以下步骤："
echo ""
echo "步骤 1: 打开应用信息"
echo "  → 长按 'AIMessage' 应用图标"
echo "  → 点击 '应用信息' 或 '应用详情'"
echo ""

echo "步骤 2: 开启网络权限"
echo "  → 找到 '权限管理'"
echo "  → 确保 '网络' 已开启"
echo ""

echo "步骤 3: 开启流量权限"
echo "  → 找到 '流量使用情况'"
echo "  → 开启 '允许使用移动数据'"
echo "  → 开启 '允许使用 WLAN'"
echo "  → 开启 '后台数据'"
echo ""

echo "步骤 4: 关闭电池优化"
echo "  → 找到 '电池优化' 或 '省电策略'"
echo "  → 选择 '不限制' 或 '关闭'"
echo ""

echo "步骤 5: 检查系统设置"
echo "  → 设置 → 移动网络 → 流量管理"
echo "  → 找到 'AIMessage'"
echo "  → 确保所有选项已开启"
echo ""

echo "步骤 6: 关闭省流量模式"
echo "  → 设置 → 移动网络"
echo "  → 确保 '省流量模式' 已关闭"
echo ""

echo "=========================================="
echo "完成后重新运行应用"
echo "=========================================="
echo ""

echo "配置文件检查："
echo ""
cat .env
echo ""

echo "网络安全配置："
cat android/app/src/main/res/xml/network_security_config.xml | grep "192.168.1.13"
echo ""

echo "AndroidManifest 配置："
cat android/app/src/main/AndroidManifest.xml | grep -E "usesCleartextTraffic|networkSecurityConfig"
echo ""

echo "现在运行应用："
echo "flutter run"
echo ""

# 运行应用
flutter run