# MyBudget

Персональное приложение для управления финансами. Отслеживайте доходы и расходы, анализируйте свои траты по категориям.

## 🚀 Технологии

### Backend
- **Ruby 3.3 + Rails 8.1** — API
- **Solid Queue** — фоновые и повторяющиеся задачи (`api/config/recurring.yml`)
- **PostgreSQL** — база данных
- **Devise + JWT** — аутентификация
- **JSONAPI::Serializer** — сериализация

### Frontend
- **React 19** + **TypeScript**
- **Vite** — сборка
- **shadcn/ui** — UI компоненты
- **Tailwind CSS v4** — стили
- **Zustand** — state management
- **Recharts** — графики
- **React Router** — роутинг

## 📁 Структура проекта

```
budget-app/
├── api/                    # Rails API
│   ├── app/
│   │   ├── controllers/    # API контроллеры
│   │   ├── models/         # Модели
│   │   └── serializers/    # JSON сериализаторы
│   └── config/
│
└── web/                    # React фронтенд
    ├── src/
    │   ├── api/            # API клиенты
    │   ├── components/     # UI компоненты
    │   ├── pages/          # Страницы
    │   ├── store/          # Zustand stores
    │   ├── types/          # TypeScript типы
    │   └── lib/            # Утилиты
    └── ...
```

## 🛠 Установка

### Требования
- Ruby 3.3 (`api/.ruby-version`)
- Node.js 24
- PostgreSQL 16

### Backend

```bash
cd api

# Установка зависимостей
bundle install

# Настройка базы данных
rails db:create db:migrate db:seed

# Запуск сервера
rails s -b 0.0.0.0
```

### Frontend

```bash
cd web

# Установка зависимостей
npm install

# Запуск dev сервера
npm run dev
```

## 🌐 Запуск

1. Запустите Rails API на порту 3000:
   ```bash
   cd api && rails s -b 0.0.0.0
   ```

2. Запустите React frontend:
   ```bash
   cd web && npm run dev
   ```

3. Откройте http://localhost:5173

## 📱 Функционал

- ✅ Регистрация и авторизация (JWT)
- ✅ Dashboard с обзором финансов
- ✅ Управление транзакциями (доходы/расходы)
- ✅ Категории с цветами
- ✅ Аналитика по категориям и периодам
- ✅ Графики (круговая диаграмма, столбчатая)
- ✅ Адаптивный дизайн

## 🔗 API Endpoints

### Аутентификация
- `POST /api/v1/auth/sign_up` — регистрация
- `POST /api/v1/auth/sign_in` — вход
- `DELETE /api/v1/auth/sign_out` — выход

### Пользователь
- `GET /api/v1/user` — текущий пользователь
- `PATCH /api/v1/user` — обновление профиля

### Транзакции
- `GET /api/v1/transactions` — список транзакций
- `POST /api/v1/transactions` — создание
- `PATCH /api/v1/transactions/:id` — обновление
- `DELETE /api/v1/transactions/:id` — удаление

### Категории
- `GET /api/v1/categories` — список категорий
- `POST /api/v1/categories` — создание
- `DELETE /api/v1/categories/:id` — удаление

### Аналитика
- `GET /api/v1/analytics/dashboard` — дашборд
- `GET /api/v1/analytics/by_category` — по категориям
- `GET /api/v1/analytics/by_period` — по периодам

## 📄 Лицензия

MIT
