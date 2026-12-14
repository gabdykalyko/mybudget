# Budget

Личные финансы в тенге: счета, доходы и расходы по категориям, переводы между
счетами, аналитика. Интерфейс на русском, казахском и английском. Работает на
https://budget.hokage.dev, вход только через Telegram-бота.

## Устройство

```
api/   Rails 8.1 (API), Postgres 16, Solid Queue внутри Puma
web/   React + Vite (SPA) — уходит по ADR 0001, см. docs/decisions.md
```

Клиентская архитектура описана в ADR 0001 (`gabdykalyko/hokage-ops`):
публичные страницы на Rails, продукт после входа — одно Expo-приложение для
iOS, Android и веба под `/app`. Почему так и в каком порядке идёт переход —
`docs/decisions.md`. Правила для агентов и команды — `CLAUDE.md`.

## Запуск

```bash
cd api && bin/setup --skip-server && bin/rails server   # API на :3000
cd web && npm install && npm run dev                    # SPA на :5173, /api проксируется на :3000
```

Без `TELEGRAM_BOT_TOKEN` кнопки входа нет. Проверки: `cd api && bin/ci`.

## Деплой

Merge в `main` = деплой: CI собирает образ, кладёт в GHCR и вызывает Coolify
(`.github/workflows/image.yml`). Подробности — раздел Deploy в `CLAUDE.md`.
