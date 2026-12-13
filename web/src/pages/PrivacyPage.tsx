import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';

// Public page, linked from the sign-in screen and Settings. The Russian text is the
// binding one; keep all three in step with what the app really stores.

type Lang = 'ru' | 'en' | 'kk';

interface Policy {
  title: string;
  updated: string;
  note?: string;
  sections: { title: string; body: React.ReactNode }[];
}

const contact = (
  <a href="https://t.me/gabdykalyk" className="text-indigo-600 hover:underline">
    @gabdykalyk
  </a>
);

const POLICIES: Record<Lang, Policy> = {
  ru: {
    title: 'Политика конфиденциальности',
    updated: 'Hokage Budget, budget.hokage.dev · обновлено 14 декабря 2026',
    sections: [
      {
        title: 'Кто мы',
        body: <>Hokage Budget — некоммерческий личный проект для учёта доходов и расходов. Данные обрабатывает владелец сервиса. Вопросы о ваших данных — в Telegram: {contact}.</>,
      },
      {
        title: 'Какие данные мы храним',
        body: (
          <ul className="list-disc space-y-1 pl-5">
            <li>Из Telegram при входе: ваш ID, имя и username. Номер телефона мы не получаем.</li>
            <li>То, что вы вводите сами: счета, операции, категории, бюджеты, цели и повторяющиеся платежи.</li>
            <li>При входе — тип браузера и устройства, чтобы показать их в боте для подтверждения.</li>
            <li>В журналах сервера — IP-адреса и адреса запросов, для защиты от атак и поиска ошибок.</li>
          </ul>
        ),
      },
      {
        title: 'Зачем',
        body: 'Только чтобы сервис работал: впускать вас в аккаунт и хранить и показывать ваши записи. Мы не продаём и не передаём данные третьим лицам, не показываем рекламу и не подключаем счётчики и трекеры.',
      },
      {
        title: 'Где хранятся',
        body: 'На сервере Hetzner в Финляндии (Хельсинки). Ежедневные резервные копии хранятся в Cloudflare R2 в Европе. Входя в сервис, вы соглашаетесь с обработкой и хранением этих данных за пределами Казахстана.',
      },
      {
        title: 'Сколько храним',
        body: 'Пока существует ваш аккаунт. После удаления аккаунта данные сразу стираются из базы, а из резервных копий исчезают в течение 60 дней.',
      },
      {
        title: 'Ваши права',
        body: 'Вы можете посмотреть и исправить свои данные в приложении, а удалить аккаунт со всеми данными — в Настройках, кнопкой «Удалить аккаунт». Если что-то не получается, напишите нам в Telegram.',
      },
      {
        title: 'Telegram',
        body: 'Вход работает через бота @hokage_budget_bot. Бот видит только то, что вы пишете ему сами, и не читает ваши переписки. Telegram при этом знает, что вы пользовались ботом.',
      },
      {
        title: 'Изменения',
        body: 'Если мы изменим эту политику, новая версия появится на этой странице с новой датой.',
      },
    ],
  },
  en: {
    title: 'Privacy policy',
    updated: 'Hokage Budget, budget.hokage.dev · updated 14 December 2026',
    note: 'This is a translation. If it differs from the Russian version, the Russian version applies.',
    sections: [
      {
        title: 'Who we are',
        body: <>Hokage Budget is a non-commercial personal project for tracking income and expenses. Your data is processed by the owner of the service. Questions about your data: Telegram {contact}.</>,
      },
      {
        title: 'What we store',
        body: (
          <ul className="list-disc space-y-1 pl-5">
            <li>From Telegram when you sign in: your ID, name and username. We do not receive your phone number.</li>
            <li>What you enter yourself: accounts, transactions, categories, budgets, goals and recurring payments.</li>
            <li>When you sign in: your browser and device type, shown in the bot so you can confirm.</li>
            <li>In server logs: IP addresses and requested addresses, to protect against attacks and find errors.</li>
          </ul>
        ),
      },
      {
        title: 'Why',
        body: 'Only to run the service: to let you into your account and to store and show your records. We do not sell or share data with third parties, show ads, or use analytics or trackers.',
      },
      {
        title: 'Where it is stored',
        body: 'On a Hetzner server in Finland (Helsinki). Daily backups are kept in Cloudflare R2 in Europe. By using the service you agree to this data being processed and stored outside Kazakhstan.',
      },
      {
        title: 'How long we keep it',
        body: 'For as long as your account exists. When you delete your account, the data is erased from the database at once and disappears from backups within 60 days.',
      },
      {
        title: 'Your rights',
        body: 'You can view and correct your data in the app, and delete your account with all its data in Settings with the “Delete account” button. If something does not work, message us on Telegram.',
      },
      {
        title: 'Telegram',
        body: 'Sign-in works through the bot @hokage_budget_bot. The bot only sees what you write to it and does not read your chats. Telegram itself knows that you used the bot.',
      },
      {
        title: 'Changes',
        body: 'If we change this policy, the new version will appear on this page with a new date.',
      },
    ],
  },
  kk: {
    title: 'Құпиялық саясаты',
    updated: 'Hokage Budget, budget.hokage.dev · 2026 жылғы 14 желтоқсанда жаңартылды',
    note: 'Бұл — аударма. Орыс тіліндегі нұсқадан айырмашылық болса, орыс тіліндегі нұсқа қолданылады.',
    sections: [
      {
        title: 'Біз кімбіз',
        body: <>Hokage Budget — кірістер мен шығыстарды есепке алуға арналған коммерциялық емес жеке жоба. Деректерді сервис иесі өңдейді. Деректеріңіз туралы сұрақтар — Telegram-да: {contact}.</>,
      },
      {
        title: 'Қандай деректерді сақтаймыз',
        body: (
          <ul className="list-disc space-y-1 pl-5">
            <li>Кірген кезде Telegram-нан: ID, атыңыз және username. Телефон нөміріңізді алмаймыз.</li>
            <li>Өзіңіз енгізетін деректер: шоттар, операциялар, санаттар, бюджеттер, мақсаттар және тұрақты төлемдер.</li>
            <li>Кірген кезде — растау үшін ботта көрсетілетін браузер мен құрылғы түрі.</li>
            <li>Сервер журналдарында — шабуылдардан қорғау және қателерді табу үшін IP-мекенжайлар мен сұраулар.</li>
          </ul>
        ),
      },
      {
        title: 'Не үшін',
        body: 'Тек сервис жұмыс істеуі үшін: аккаунтыңызға кіргізу, жазбаларыңызды сақтау және көрсету. Деректерді сатпаймыз, үшінші тұлғаларға бермейміз, жарнама көрсетпейміз, санауыштар мен трекерлер қоспаймыз.',
      },
      {
        title: 'Қайда сақталады',
        body: 'Финляндиядағы (Хельсинки) Hetzner серверінде. Күнделікті сақтық көшірмелер Еуропадағы Cloudflare R2-де сақталады. Сервиске кіру арқылы сіз бұл деректердің Қазақстаннан тыс жерде өңделуіне және сақталуына келісесіз.',
      },
      {
        title: 'Қанша уақыт сақтаймыз',
        body: 'Аккаунтыңыз бар болғанша. Аккаунт жойылғаннан кейін деректер дерекқордан бірден өшіріледі, ал сақтық көшірмелерден 60 күн ішінде жойылады.',
      },
      {
        title: 'Сіздің құқықтарыңыз',
        body: 'Деректеріңізді қолданбада көріп, түзете аласыз, ал аккаунтты барлық деректерімен бірге Баптауларда «Аккаунтты жою» батырмасы арқылы жоя аласыз. Бірдеңе болмаса, бізге Telegram-да жазыңыз.',
      },
      {
        title: 'Telegram',
        body: 'Кіру @hokage_budget_bot боты арқылы жұмыс істейді. Бот тек өзіңіз жазған хабарламаларды көреді және хат алмасуларыңызды оқымайды. Telegram ботты пайдаланғаныңызды біледі.',
      },
      {
        title: 'Өзгерістер',
        body: 'Саясатты өзгертсек, жаңа нұсқасы жаңа күнімен осы бетте пайда болады.',
      },
    ],
  },
};

export function PrivacyPage() {
  const { i18n } = useTranslation();
  const code = i18n.language?.split('-')[0];
  const policy = POLICIES[(code === 'en' || code === 'kk' ? code : 'ru') as Lang];

  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-50 via-white to-purple-50 px-4 py-10">
      <article className="mx-auto max-w-2xl space-y-6 rounded-2xl bg-white/80 p-6 sm:p-10 shadow-sm text-[15px] leading-relaxed text-gray-700">
        <div>
          <div className="flex items-center justify-between">
            <Link to="/" className="text-sm text-indigo-600 hover:underline">← MyBudget</Link>
            <LanguageSwitcher />
          </div>
          <h1 className="mt-3 text-2xl font-bold text-gray-900">{policy.title}</h1>
          <p className="text-sm text-gray-500">{policy.updated}</p>
          {policy.note && <p className="mt-2 text-sm italic text-gray-500">{policy.note}</p>}
        </div>

        {policy.sections.map((section) => (
          <section key={section.title} className="space-y-2">
            <h2 className="text-lg font-semibold text-gray-900">{section.title}</h2>
            <div>{section.body}</div>
          </section>
        ))}
      </article>
    </div>
  );
}
