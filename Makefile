.PHONY: fixtures
.SILENT: clean
.PRECIOUS: lint

COMPOSE := @docker compose -f docker-compose.yml

ARG=

lock:
	$(COMPOSE) run --rm django poetry lock

build:
	$(COMPOSE) build

up:
	$(COMPOSE) up

watch_logs:
	$(COMPOSE) logs -t -f django

down:
	@echo "Server up..."
	$(COMPOSE) down

run:
	$(COMPOSE) run --rm django $(ARG)

tunnel:
	cloudflared tunnel --config ./tunnel.yml run

command:
	$(COMPOSE) run --rm django python manage.py $(ARG)

debug:
	@echo "Launchings Server for debbugging..."
	$(COMPOSE) run --service-ports django

superuser:
	@echo "Creating superuser..."
	$(COMPOSE) run --rm django python manage.py createsuperuser

migrate:
	@echo "Applying migrations ..."
	$(COMPOSE) run --rm django python manage.py migrate $(ARG)

migrations:
	@echo "Creating migrations ..."
	$(COMPOSE) run --rm django python manage.py makemigrations $(ARG)

squashmigrations:
	@echo "Creating migrations ..."
	$(COMPOSE) run --rm django python manage.py squashmigrations $(APP)

settings:
	@echo "Opening django compiled settings ..."
	$(COMPOSE) run --rm django python manage.py diffsettings

# Window version: docker ps -aq |  %{docker stop $_}
clean:
	@echo "Cleaning containers ..."
	docker ps -aq | xargs docker stop
	docker ps -aq | xargs docker rm
	docker image prune -f --filter "dangling=true"

clean_volumes:
	@echo "Cleaning volumes ..."
	docker volume ls -q | grep wa-reminders | xargs docker volume rm
	docker images | grep "^<none>" | awk '{print $3}' | xargs docker rmi

stop:
	@echo "Stopping containers"
	docker ps -qa | xargs docker stop

restart: stop up
	@echo "Containers restarted"

test:
	$(COMPOSE_TEST) run --rm django bash -c "DJANGO_ENV=testing pytest --pyargs $(ARG)"

test_single:
	$(COMPOSE_TEST) run --rm django bash -c "DJANGO_ENV=testing pytest --pyargs -m single"

bash:
	@echo "Opening a shell session"
	$(COMPOSE) run --rm backend bash

lint:
	@echo "Linting..."
	@$(COMPOSE) run --rm --no-deps django ruff check .
	@$(COMPOSE) run --rm --no-deps django mypy .
	@$(COMPOSE) run --rm django refurb .
	@$(COMPOSE) run --rm django vulture .

format:
	@echo "Formatting..."
	@$(COMPOSE) run --rm django isort .
	@$(COMPOSE) run --rm django black --config=pyproject.toml .

#review: isort typing vulture refurb lint test
code_review: format lint test
	@echo "Review Finished"

locales:
	@echo "Generate traslations"
	$(COMPOSE) run --rm django python manage.py makemessages -l en
	$(COMPOSE) run --rm django python manage.py makemessages -l es

serve_coverage_report:
	@echo "Running coverage report"
	$(COMPOSE_TEST) run --rm django coverage run -m pytest
	$(COMPOSE_TEST) run --rm django coverage html
	cd reports/coverage && python3 -m http.server 3000

compile_locales:
	@echo "Compile traslations"
	$(COMPOSE) run --rm django python manage.py compilemessages

fixtures:
	$(COMPOSE) run --rm django python manage.py loaddata users tenants tenant_users

dumpdata:
	$(COMPOSE) run --rm django python manage.py dumpdata $(ARG)
