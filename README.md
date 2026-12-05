# API пользователей с балансировкой Nginx

Nginx принимает запросы по HTTPS и распределяет их между пятью экземплярами ASP.NET Core 8. Все они используют одну PostgreSQL через EF Core. Блокировка в PostgreSQL сериализует создание схемы и начальных записей.

[API и модель данных](server/Program.cs) · [Маршрутизация и TLS](nginx/nginx.conf) · [Состав стенда](docker-compose.yml)

## Запуск

Нужны Docker Compose, Bash, OpenSSL с поддержкой `-addext` и свободные порты 80 и 443. Скрипт создаёт локальный самоподписанный сертификат.

```sh
bash start.sh
for i in 1 2 3 4 5; do curl --cacert nginx/local-certs/server.crt https://localhost/instance; done
```

После запуска сравните поле `instance` и число пользователей в ответах. В [Swagger](https://localhost/swagger) создайте пользователя с полями `name` и `email`. Повторный email возвращает 409, некорректные данные — 400. В браузере потребуется доверие к локальному сертификату.

Остановите стенд командой `docker compose down`. Данные сохраняются в томе PostgreSQL.
