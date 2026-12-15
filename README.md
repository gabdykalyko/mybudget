# Budget

Личные финансы в тенге: счета, доходы и расходы по категориям, переводы между
счетами, аналитика. Интерфейс на русском, казахском и английском. Работает на
https://budget.hokage.dev, вход только через Telegram-бота.

## Устройство

```
api/   Rails 8.1 (API), Postgres 16, Solid Queue внутри Puma
mobile/ Expo-приложение: iOS, Android и веб под /app
```

Клиентская архитектура описана в ADR 0002 (`gabdykalyko/hokage-ops`): сайт
на Rails — весь продукт, и публичные страницы, и всё после входа; приложение
Expo только для iOS и Android. Что где — `docs/surfaces.md`. Переход идёт
по шагам, пока страницы сайта нет, работает веб-сборка под `/app`. Почему так
и в каком порядке — `docs/decisions.md`. Правила для агентов и команды —
`CLAUDE.md`.

## Запуск

```bash
cd api && bin/setup --skip-server && bin/rails server   # API и публичные страницы на :3000
cd mobile && npm install && npx expo start              # приложение; w — веб-сборка
```

Без `TELEGRAM_BOT_TOKEN` кнопки входа нет. Проверки: `cd api && bin/ci`.

## Деплой

Merge в `main` = деплой: CI собирает образ, кладёт в GHCR и вызывает Coolify
(`.github/workflows/image.yml`). Подробности — раздел Deploy в `CLAUDE.md`.
