.PHONY: help up down reset mysql logs status clean

up:
	docker-compose up -d

down:
	docker-compose down

reset:
	docker-compose down -v
	docker-compose up -d

mysql:
	docker-compose exec mysql mysql -u root -proot tuning_practice

logs:
	docker-compose logs -f mysql

status:
	docker-compose ps

clean:
	docker-compose down -v
	docker-compose rm -f
