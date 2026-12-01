.PHONY: start stop test

start:
	docker compose up --build -d

stop:
	docker compose down

test:
	docker compose run --build --rm backend pytest -q
