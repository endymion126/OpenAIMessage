#!/bin/bash

# AIMessage 开发环境启动脚本

set -e

echo "=== AIMessage 开发环境启动 ==="
echo ""

# 检查 Docker
if ! command -v docker &> /dev/null; then
    echo "错误: Docker 未安装"
    echo "请先安装 Docker: https://docs.docker.com/get-docker/"
    exit 1
fi

echo "✓ Docker 已安装"

# 检查 Docker Compose
if ! docker compose version &> /dev/null; then
    echo "错误: Docker Compose 未安装"
    exit 1
fi

echo "✓ Docker Compose 已安装"
echo ""

# 启动服务
echo "启动基础设施服务..."
docker compose -f scripts/dev/docker-compose.yaml up -d

echo ""
echo "等待服务就绪..."
sleep 5

# 检查服务状态
echo ""
echo "=== 服务状态 ==="
docker compose -f scripts/dev/docker-compose.yaml ps

echo ""
echo "=== 服务地址 ==="
echo "PostgreSQL:  localhost:5432"
echo "Redis:       localhost:6379"
echo "NATS:        localhost:4222"
echo ""
echo "数据库连接:"
echo "  postgresql://aimessage:aimessage@localhost:5432/aimessage"
echo ""
echo "API 服务:"
echo "  运行 'make dev' 启动 Go API 服务"
echo ""
echo "Flutter 客户端:"
echo "  运行 'make dev-flutter' 启动 Flutter 应用"