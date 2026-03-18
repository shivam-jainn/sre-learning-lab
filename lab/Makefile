.PHONY: dev prod down logs build

dev:
	docker compose -f docker-compose.base.yml -f docker-compose.dev.yml up --build -d

prod:
	docker compose -f docker-compose.base.yml -f docker-compose.prod.yml up -d

down:
	docker compose -f docker-compose.base.yml -f docker-compose.dev.yml down

logs:
	docker compose -f docker-compose.base.yml -f docker-compose.dev.yml logs -f

build:
	docker build -t user-service:latest ./apps/user-service
	docker build -t api-gateway:latest ./apps/api-gateway
	docker build -t frontend:latest ./apps/frontend