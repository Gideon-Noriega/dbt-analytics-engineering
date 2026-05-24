.PHONY: run test build docs snapshot freshness incremental marts lint clean deps seed setup

all: build

deps:
	dbt deps

seed:
	dbt seed

setup: deps seed
	dbt run-operation create_udfs

run:
	dbt run

test:
	dbt test

build:
	dbt build

docs:
	dbt docs generate
	dbt docs serve --port 8080

docs-generate:
	dbt docs generate

snapshot:
	dbt snapshot

freshness:
	dbt source freshness

incremental:
	dbt run --select config.materialized:incremental

marts:
	dbt run --select marts

staging:
	dbt run --select staging

intermediate:
	dbt run --select intermediate

finance:
	dbt run --select marts.finance

marketing:
	dbt run --select marts.marketing

product:
	dbt run --select marts.product

daily:
	dbt run --select tag:daily

hourly:
	dbt run --select tag:hourly

test-critical:
	dbt test --select tag:critical

full-refresh:
	dbt run --full-refresh --select config.materialized:incremental

lint:
	sqlfluff lint models/ --dialect postgres

lint-fix:
	sqlfluff fix models/ --dialect postgres

clean:
	dbt clean
	rm -rf target/
	rm -rf dbt_packages/
	rm -rf logs/

debug:
	dbt debug

ls-models:
	dbt ls --resource-type model

unit-test:
	dbt test --select test_type:unit

compile:
	dbt compile

docker-up:
	docker-compose up -d

docker-down:
	docker-compose down

docker-reset:
	docker-compose down -v
	docker-compose up -d
	sleep 3
	python scripts/seed_database.py
