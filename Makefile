.PHONY: up down logs ps kind-up build deploy teardown kind-down

up:
	docker compose up --build -d
down:
	docker compose down
logs:
	docker compose logs -f
ps:
	docker compose ps

kind-up:
	./scripts/kind-up.sh
build:
	./scripts/build-and-load.sh
deploy:
	./scripts/deploy.sh
teardown:
	./scripts/teardown.sh
kind-down:
	./scripts/kind-down.sh
