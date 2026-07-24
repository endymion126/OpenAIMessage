# AIMessage API Gateway
FROM golang:1.22-alpine AS builder

WORKDIR /app

# 安装依赖
RUN apk add --no-cache git ca-certificates tzdata

# 复制 go.mod 和 go.sum
COPY go.mod go.sum ./
RUN go mod download

# 复制源代码
COPY . .

# 构建
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-w -s" -o /aimessage-api ./cmd/api-gateway

# 最终镜像
FROM alpine:3.19

RUN apk --no-cache add ca-certificates tzdata

WORKDIR /app

# 从 builder 复制二进制
COPY --from=builder /aimessage-api /app/
COPY --from=builder /app/configs ./configs

EXPOSE 8080

CMD ["/app/aimessage-api"]