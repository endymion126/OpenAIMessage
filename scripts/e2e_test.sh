#!/bin/bash
# 端到端测试脚本

set -e

API_BASE="http://localhost:8080"
PHONE="13900139001"

echo "=== AIMessage 端到端测试 ==="
echo ""

# 1. 健康检查
echo "1. 健康检查..."
curl -s $API_BASE/health | python3 -m json.tool
echo ""

# 2. 发送验证码
echo "2. 发送验证码..."
RESPONSE=$(curl -s -X POST $API_BASE/v1/auth/send-code \
  -H "Content-Type: application/json" \
  -d "{\"phone\":\"$PHONE\",\"purpose\":\"login\"}")
echo $RESPONSE | python3 -m json.tool

# 提取验证码
CODE=$(echo $RESPONSE | grep -o '"dev_code":"[^"]*"' | cut -d'"' -f4)
echo "验证码: $CODE"
echo ""

# 3. 登录
echo "3. 登录..."
LOGIN_RESPONSE=$(curl -s -X POST $API_BASE/v1/auth/login \
  -H "Content-Type: application/json" \
  -d "{\"phone\":\"$PHONE\",\"code\":\"$CODE\"}")
echo $LOGIN_RESPONSE | python3 -m json.tool

# 提取 token
TOKEN=$(echo $LOGIN_RESPONSE | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
echo ""
echo "Token: ${TOKEN:0:20}..."
echo ""

# 4. 获取会话列表
echo "4. 获取会话列表..."
curl -s $API_BASE/v1/conversations \
  -H "Authorization: Bearer $TOKEN" | python3 -m json.tool
echo ""

# 5. 创建会话
echo "5. 创建会话..."
CONV_RESPONSE=$(curl -s -X POST $API_BASE/v1/conversations \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"type":"direct","name":"测试会话"}')
echo $CONV_RESPONSE | python3 -m json.tool

CONV_ID=$(echo $CONV_RESPONSE | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
echo "会话 ID: $CONV_ID"
echo ""

# 6. 获取消息列表
echo "6. 获取消息列表..."
curl -s "$API_BASE/v1/conversations/$CONV_ID/messages" \
  -H "Authorization: Bearer $TOKEN" | python3 -m json.tool
echo ""

# 7. 发送消息
echo "7. 发送消息..."
curl -s -X POST "$API_BASE/v1/conversations/$CONV_ID/messages" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"body":{"type":"text","content":"你好，这是测试消息"}}' | python3 -m json.tool
echo ""

echo "=== 测试完成 ==="