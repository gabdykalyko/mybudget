import { Link, useNavigate } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useAuthStore } from '@/store/authStore';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { TelegramAuthButton } from '@/components/TelegramAuthButton';
import logo from '@/assets/logo.png';

// Telegram is the only way in: new people get an account on their first confirmation.
export function LoginPage() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const { setSession } = useAuthStore();

  return (
    <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-indigo-50 via-white to-purple-50 p-4 relative">
      <div className="absolute top-4 right-4">
        <LanguageSwitcher />
      </div>
      <Card className="w-full max-w-md">
        <CardHeader className="text-center">
          <img src={logo} alt="MyBudget" className="mx-auto w-16 h-16 mb-4" />
          <CardTitle className="text-2xl">MyBudget</CardTitle>
          <CardDescription>{t('telegram.intro')}</CardDescription>
        </CardHeader>
        <CardContent className="space-y-4">
          <TelegramAuthButton
            onDone={(result) => {
              if (result.token && result.user) {
                setSession(result.token, result.user);
                navigate('/');
              }
            }}
          />
          <p className="text-center text-xs text-muted-foreground">
            {t('telegram.footnote')}{' '}
            <Link to="/privacy" className="underline hover:text-foreground">
              {t('telegram.privacy')}
            </Link>
          </p>
        </CardContent>
      </Card>
    </div>
  );
}
