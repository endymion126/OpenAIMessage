#!/bin/bash
# 测试网络连接脚本

echo "=== 网络连接诊断 ==="
echo ""

echo "1. 检查本机 IP 地址："
ifconfig | grep "inet " | grep -v "127.0.0.1"
echo ""

echo "2. 检查后端进程："
ps aux | grep api-gateway | grep -v grep
echo ""

echo "3. 检查端口监听："
lsof -i :8080 | grep LISTEN
echo ""

echo "4. 测试本地连接 (localhost)："
curl -s http://localhost:8080/health | python3 -m json.tool 2>/dev/null || echo "❌ 连接 localhost 失败"
echo ""

echo "5. 测试 127.0.0.1 连接："
curl -s http://127.0.0.1:8080/health | python3 -m json.tool 2>/dev/null || echo "❌ 连接 127.0.0.1 失败"
echo ""

echo "6. 获取本机局域网 IP："
IP=$(ifconfig | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print $2}')
echo "本机 IP: $IP"
echo ""

echo "7. 测试局域网 IP 连接："
curl -s http://$IP:8080/health 2>&1 | python3 -m json.tool 2>/dev/null || echo "❌ 连接 $IP 失败"
echo ""

echo "=== 诊断完成 ==="