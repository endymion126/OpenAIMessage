// WebSocket 测试脚本
// 用于验证 WebSocket 连接和消息处理

const WS_URL = 'ws://localhost:8080/ws';
const JWT_TOKEN = process.argv[2] || '';

if (!JWT_TOKEN) {
  console.error('Usage: node test_ws.js <jwt_token>');
  process.exit(1);
}

const WebSocket = require('ws');

const ws = new WebSocket(`${WS_URL}?token=${JWT_TOKEN}`);

ws.on('open', () => {
  console.log('[WS] Connected');
  
  // 发送心跳
  ws.send(JSON.stringify({ type: 'ping' }));
  
  // 发送测试消息（需要先创建会话）
  // ws.send(JSON.stringify({
  //   type: 'message',
  //   data: {
  //     conversation_id: '<conv_id>',
  //     content: 'Hello from WebSocket',
  //     client_msg_id: 'test_001'
  //   }
  // }));
});

ws.on('message', (data) => {
  try {
    const msg = JSON.parse(data.toString());
    console.log('[WS] Received:', JSON.stringify(msg, null, 2));
  } catch (e) {
    console.log('[WS] Received:', data.toString());
  }
});

ws.on('error', (err) => {
  console.error('[WS] Error:', err.message);
});

ws.on('close', (code, reason) => {
  console.log(`[WS] Closed: code=${code} reason=${reason}`);
});

// 心跳定时器
setInterval(() => {
  if (ws.readyState === WebSocket.OPEN) {
    ws.send(JSON.stringify({ type: 'ping' }));
  }
}, 30000);