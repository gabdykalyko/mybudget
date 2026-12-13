import { useTranslation } from 'react-i18next';
import { Button } from '@/components/ui/button';
import { useTelegramAuth } from '@/hooks/useTelegramAuth';
import type { TelegramPollResult, TelegramPurpose } from '@/api/telegram';

function TelegramIcon({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 24 24" className={className} aria-hidden="true" fill="currentColor">
      <path d="M21.94 4.3 18.7 19.6c-.24 1.08-.88 1.35-1.79.84l-4.94-3.64-2.38 2.3c-.26.26-.48.48-.99.48l.35-5.03 9.16-8.27c.4-.35-.09-.55-.62-.2L6.17 13.2l-4.87-1.52c-1.06-.33-1.08-1.06.22-1.57L20.55 2.8c.88-.32 1.65.2 1.39 1.5Z" />
    </svg>
  );
}

interface Props {
  purpose?: TelegramPurpose;
  label?: string;
  onDone: (result: TelegramPollResult) => void;
}

/** "Войти через Telegram" with its waiting state. Renders nothing if the server has no bot. */
export function TelegramAuthButton({ purpose = 'login', label, onDone }: Props) {
  const { t } = useTranslation();
  const { available, state, link, begin, cancel } = useTelegramAuth(purpose, onDone);

  if (!available) return null;

  if (state === 'waiting' || state === 'done') {
    return (
      <div className="rounded-lg border border-sky-200 bg-sky-50 p-4 text-sm text-sky-900 space-y-2">
        <div className="flex items-center gap-2 font-medium">
          <span className="inline-block h-3 w-3 animate-pulse rounded-full bg-sky-500" />
          {state === 'done' ? t('telegram.done') : t('telegram.waiting')}
        </div>
        {state === 'waiting' && (
          <>
            <p className="text-sky-800">{t('telegram.waitingHint')}</p>
            <div className="flex gap-4">
              {link && (
                <a href={link} target="_blank" rel="noopener noreferrer" className="font-medium text-sky-700 underline">
                  {t('telegram.openAgain')}
                </a>
              )}
              <button type="button" onClick={cancel} className="text-sky-700/80 hover:underline">
                {t('common.cancel')}
              </button>
            </div>
          </>
        )}
      </div>
    );
  }

  return (
    <div className="space-y-2">
      <Button type="button" onClick={begin} className="w-full bg-[#2AABEE] hover:bg-[#229ED9] text-white">
        <TelegramIcon className="w-5 h-5 mr-2" />
        {label ?? t('telegram.loginButton')}
      </Button>
      {state === 'rejected' && <p className="text-sm text-red-600">{t('telegram.rejected')}</p>}
      {state === 'expired' && <p className="text-sm text-red-600">{t('telegram.expired')}</p>}
      {state === 'error' && <p className="text-sm text-red-600">{t('errors.generic')}</p>}
    </div>
  );
}
