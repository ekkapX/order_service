# Order Service

![Go](https://img.shields.io/badge/Go-1.25.1-00ADD8?logo=go&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Kafka](https://img.shields.io/badge/Kafka-4.4-231F20?logo=apachekafka&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-19-4169E1?logo=postgresql&logoColor=white)
![Redis](https://img.shields.io/badge/Redis-9-DC382D?logo=redis&logoColor=white)

Микросервис обработки заказов на Go, построенный по принципам чистой архитектуры. Сервис потребляет заказы из Kafka, валидирует их, сохраняет в PostgreSQL и кэширует в Redis для быстрого чтения по HTTP.

## Архитектура

```mermaid
flowchart LR
    P[Producer] --> K[(Kafka)]
    K --> C[Consumer]
    C --> DB[(PostgreSQL)]
    C --> R[(Redis)]
    U[Client / Web UI] --> API[HTTP Server / Gin]
    API --> R
    API -. cache miss .-> DB
```

Проект разделён на три слоя:
1. **Domain** — доменные сущности и интерфейсы репозиториев.
2. **Application** — бизнес-логика (сохранение, получение и валидация заказов).
3. **Infrastructure** — реализации для PostgreSQL, Redis, Kafka и HTTP-сервера (Gin).

## Ключевые возможности

- **Надёжность:**
  - **Graceful Shutdown** — корректное завершение HTTP-сервера и Kafka-консьюмера.
  - **Cache Warmup** — автоматическое восстановление кэша в Redis из БД при старте сервиса.
  - **Retry Policy** — повторные попытки при временных сбоях БД.
  - **Health Checks** — liveness (`/healthz`) и readiness (`/readyz`) пробы.
- **Kafka:** встроенный продюсер для генерации валидных и невалидных тестовых сообщений.
- **Валидация:** строгая проверка структуры входящего заказа, email и форматов телефонов.
- **Производительность:** индексированные SQL-запросы и чтение через Redis.
- **Контейнеризация:** multi-stage Dockerfiles и оркестрация через Docker Compose.
- **Тестирование:** unit-тесты с моками и интеграционные тесты на `testcontainers-go`.

## API Эндпоинты (REST-like)

| Метод | Путь | Описание | Коды ответа |
| :--- | :--- | :--- | :--- |
| `GET` | `/orders/:order_uid` | Получить заказ по ID (Redis → PostgreSQL) | `200`, `404` |
| `GET` | `/healthz` | Liveness-проба (процесс жив) | `200` |
| `GET` | `/readyz` | Readiness-проба (проверка соединения с БД) | `200`, `503` |

## Быстрый старт

### Требования
- Docker & Docker Compose
- Go 1.25+ (для локального запуска тестов)

### Запуск

1. Клонируйте репозиторий:
   ```bash
   git clone [https://github.com/ekkapX/order_service.git](https://github.com/ekkapX/order_service.git)
   cd order_service
   ```

2. Поднимите все сервисы:
   ```bash
   docker compose up -d --build
   ```

3. Проверьте статус контейнеров:
   ```bash
   docker compose ps
   ```

## Работа с системой

### Отправка заказа в Kafka
Откройте консоль продюсера:
```bash
docker exec -it l0-kafka kafka-console-producer --bootstrap-server kafka:9092 --topic orders
```

<details>
<summary>Пример JSON-сообщения</summary>

```json
{
  "order_uid": "test456",
  "track_number": "TEST456",
  "entry": "test",
  "delivery": {
    "name": "John Doe",
    "phone": "+1234567890",
    "zip": "123456",
    "city": "Moscow",
    "address": "Lenin St 10",
    "region": "Central",
    "email": "john@example.com"
  },
  "payment": {
    "transaction": "test456",
    "currency": "USD",
    "provider": "wbpay",
    "amount": 2000,
    "payment_dt": 1637907728,
    "bank": "sber",
    "delivery_cost": 1000,
    "goods_total": 1000,
    "custom_fee": 0
  },
  "items": [
    {
      "chrt_id": 9934931,
      "track_number": "TEST456",
      "price": 500,
      "rid": "item456",
      "name": "Lipstick",
      "sale": 20,
      "size": "0",
      "total_price": 400,
      "nm_id": 2389213,
      "brand": "Maybelline",
      "status": 202
    }
  ],
  "locale": "en",
  "customer_id": "test2",
  "delivery_service": "meest",
  "shardkey": "8",
  "sm_id": 98,
  "date_created": "2021-11-26T06:22:20Z",
  "oof_shard": "2"
}
```

</details>

### Проверка через API
```bash
# Существующий заказ
curl http://localhost:8080/orders/test456

# Несуществующий заказ -> {"error":"order not found"}
curl http://localhost:8080/orders/invalid123

# Проверка готовности сервиса
curl http://localhost:8080/readyz
```

### Веб-интерфейс
Откройте [http://localhost:8080](http://localhost:8080) в браузере и введите `order_uid` (например, `test456`) для просмотра деталей заказа.

## Тестирование

Для интеграционных тестов используется `testcontainers-go` (требуется запущенный Docker).

```bash
go test -v -race -count=1 ./...
```

## TODO

- [ ] Реализовать Dead Letter Queue (DLQ) для невалидных сообщений Kafka
- [ ] Добавить Swagger / OpenAPI документацию
- [ ] Подключить метрики (Prometheus) и распределённый трейсинг (OpenTelemetry)