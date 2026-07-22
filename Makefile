.PHONY: help dev build test clean docker-up docker-down db-reset

# Variables
APP_NAME := aimessage
GO_VERSION := 1.22
FLUTTER_VERSION := 3.22

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# Development
dev: ## Run development server
	@echo "Starting API server..."
	cd server && go run cmd/api-gateway/main.go

dev-flutter: ## Run Flutter app in development
	@echo "Starting Flutter app..."
	cd client/mobile && flutter run

# Build
build: build-server build-flutter ## Build all

build-server: ## Build Go server
	@echo "Building server..."
	cd server && go build -o bin/api-gateway cmd/api-gateway/main.go

build-flutter: ## Build Flutter app
	@echo "Building Flutter app..."
	cd client/mobile && flutter build apk --release

# Test
test: test-server test-flutter ## Run all tests

test-server: ## Run Go tests
	cd server && go test -v ./...

test-flutter: ## Run Flutter tests
	cd client/mobile && flutter test

# Docker
docker-up: ## Start Docker services (database, redis, nats)
	docker-compose -f scripts/dev/docker-compose.yaml up -d

docker-down: ## Stop Docker services
	docker-compose -f scripts/dev/docker-compose.yaml down

docker-logs: ## Show Docker logs
	docker-compose -f scripts/dev/docker-compose.yaml logs -f

# Database
db-reset: ## Reset database
	@echo "Resetting database..."
	docker-compose -f scripts/dev/docker-compose.yaml down -v
	docker-compose -f scripts/dev/docker-compose.yaml up -d postgres

db-migrate: ## Run database migrations
	@echo "Running migrations..."
	@echo "TODO: implement migrations"

db-shell: ## Open database shell
	docker exec -it aimessage-db psql -U aimessage -d aimessage

# Code generation
gen: ## Run code generators
	cd client/mobile && flutter pub run build_runner build --delete-conflicting-outputs

# Clean
clean: ## Clean build artifacts
	rm -rf server/bin
	rm -rf client/mobile/build
	cd client/mobile && flutter clean

# Install
install-go: ## Install Go dependencies
	cd server && go mod download

install-flutter: ## Install Flutter dependencies
	cd client/mobile && flutter pub get

install: install-go install-flutter ## Install all dependencies

# Lint
lint-server: ## Lint Go code
	cd server && go vet ./...

lint-flutter: ## Lint Flutter code
	cd client/mobile && flutter analyze

lint: lint-server lint-flutter ## Lint all code