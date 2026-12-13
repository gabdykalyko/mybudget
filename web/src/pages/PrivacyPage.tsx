import { Link } from 'react-router-dom';

// Public page, linked from the sign-in screen and Settings. Russian only on purpose:
// it is the legal text; keep it in step with what the app really stores.
export function PrivacyPage() {
  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-50 via-white to-purple-50 px-4 py-10">
      <article className="mx-auto max-w-2xl space-y-6 rounded-2xl bg-white/80 p-6 sm:p-10 shadow-sm text-[15px] leading-relaxed text-gray-700">
        <div>
          <Link to="/" className="text-sm text-indigo-600 hover:underline">← MyBudget</Link>
          <h1 className="mt-3 text-2xl font-bold text-gray-900">Политика конфиденциальности</h1>
          <p className="text-sm text-gray-500">Hokage Budget, budget.hokage.dev · обновлено 14 декабря 2026</p>
        </div>

        <Section title="Кто мы">
          Hokage Budget — некоммерческий личный проект для учёта доходов и расходов. Данные обрабатывает
          владелец сервиса. Вопросы о ваших данных — в Telegram:{' '}
          <a href="https://t.me/gabdykalyk" className="text-indigo-600 hover:underline">@gabdykalyk</a>.
        </Section>

        <Section title="Какие данные мы храним">
          <ul className="list-disc space-y-1 pl-5">
            <li>Из Telegram при входе: ваш ID, имя и username. Номер телефона мы не получаем.</li>
            <li>То, что вы вводите сами: счета, операции, категории, бюджеты, цели и повторяющиеся платежи.</li>
            <li>При входе — тип браузера и устройства, чтобы показать их в боте для подтверждения.</li>
            <li>В журналах сервера — IP-адреса и адреса запросов, для защиты от атак и поиска ошибок.</li>
          </ul>
        </Section>

        <Section title="Зачем">
          Только чтобы сервис работал: впускать вас в аккаунт и хранить и показывать ваши записи. Мы не продаём
          и не передаём данные третьим лицам, не показываем рекламу и не подключаем счётчики и трекеры.
        </Section>

        <Section title="Где хранятся">
          На сервере Hetzner в Финляндии (Хельсинки). Ежедневные резервные копии
          хранятся в Cloudflare R2 в Европе. Входя в сервис, вы соглашаетесь с обработкой и хранением этих
          данных за пределами Казахстана.
        </Section>

        <Section title="Сколько храним">
          Пока существует ваш аккаунт. После удаления аккаунта данные сразу стираются из базы, а из резервных
          копий исчезают в течение 60 дней.
        </Section>

        <Section title="Ваши права">
          Вы можете посмотреть и исправить свои данные в приложении, а удалить аккаунт со всеми данными — в
          Настройках, кнопкой «Удалить аккаунт». Если что-то не получается, напишите нам в Telegram.
        </Section>

        <Section title="Telegram">
          Вход работает через бота @hokage_budget_bot. Бот видит только то, что вы пишете ему сами, и не читает
          ваши переписки. Telegram при этом знает, что вы пользовались ботом.
        </Section>

        <Section title="Изменения">
          Если мы изменим эту политику, новая версия появится на этой странице с новой датой.
        </Section>
      </article>
    </div>
  );
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="space-y-2">
      <h2 className="text-lg font-semibold text-gray-900">{title}</h2>
      <div>{children}</div>
    </section>
  );
}
