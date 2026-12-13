import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAuthStore } from '@/store/authStore';
import { authApi } from '@/api/auth';
import { telegramApi } from '@/api/telegram';
import { TelegramAuthButton } from '@/components/TelegramAuthButton';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Separator } from '@/components/ui/separator';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { User, Globe, LogOut, Languages, Send } from 'lucide-react';
import { toast } from 'sonner';
import { useNavigate } from 'react-router-dom';

const LANGUAGES = [
  { code: 'en', name: 'English', flag: '🇬🇧' },
  { code: 'ru', name: 'Русский', flag: '🇷🇺' },
  { code: 'kk', name: 'Қазақша', flag: '🇰🇿' },
];

export function SettingsPage() {
  const { t, i18n } = useTranslation();
  const navigate = useNavigate();
  const { user, signOut, setUser } = useAuthStore();
  const [name, setName] = useState(user?.name || '');
  const [saving, setSaving] = useState(false);

  // Get base language code (e.g., 'en-US' -> 'en')
  const currentLang = i18n.language?.split('-')[0] || 'ru';

  const handleSave = async () => {
    if (!name.trim()) {
      toast.error(t('errors.required'));
      return;
    }

    setSaving(true);
    try {
      await authApi.getCurrentUser();
      toast.success(t('common.save'));
    } catch (error) {
      console.error('Failed to save settings:', error);
      toast.error(t('errors.generic'));
    } finally {
      setSaving(false);
    }
  };

  const reloadUser = async () => setUser(await authApi.getCurrentUser());

  const handleUnlinkTelegram = async () => {
    if (!confirm(t('telegram.unlinkConfirm'))) return;
    try {
      setUser(await telegramApi.unlink());
    } catch {
      toast.error(t('errors.generic'));
    }
  };

  const handleSignOut = async () => {
    if (!confirm(t('nav.logout') + '?')) return;
    await signOut();
    navigate('/login');
  };

  const handleLanguageChange = (lang: string) => {
    i18n.changeLanguage(lang);
  };

  return (
    <div className="max-w-2xl mx-auto space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-2xl font-bold text-foreground">{t('settings.title')}</h1>
        <p className="text-muted-foreground">{t('settings.profile')} & {t('settings.preferences')}</p>
      </div>

      {/* Language */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Languages className="w-5 h-5 text-muted-foreground" />
            <CardTitle>{t('settings.language')}</CardTitle>
          </div>
        </CardHeader>
        <CardContent>
          <Select value={currentLang} onValueChange={handleLanguageChange}>
            <SelectTrigger className="w-full">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {LANGUAGES.map((lang) => (
                <SelectItem key={lang.code} value={lang.code}>
                  <div className="flex items-center gap-2">
                    <span>{lang.flag}</span>
                    <span>{lang.name}</span>
                  </div>
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </CardContent>
      </Card>

      {/* Profile */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <User className="w-5 h-5 text-muted-foreground" />
            <CardTitle>{t('settings.profile')}</CardTitle>
          </div>
          <CardDescription>{t('auth.email')} & {t('auth.name')}</CardDescription>
        </CardHeader>
        <CardContent className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="email">{t('auth.email')}</Label>
            <Input id="email" value={user?.email || t('telegram.noEmail')} disabled className="bg-muted" />
          </div>
          <div className="space-y-2">
            <Label htmlFor="name">{t('auth.name')}</Label>
            <Input
              id="name"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder={t('auth.name')}
            />
          </div>
          <Button onClick={handleSave} disabled={saving}>
            {saving ? t('common.loading') : t('common.save')}
          </Button>
        </CardContent>
      </Card>

      {/* Telegram */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Send className="w-5 h-5 text-muted-foreground" />
            <CardTitle>Telegram</CardTitle>
          </div>
          <CardDescription>{t('telegram.linkDescription')}</CardDescription>
        </CardHeader>
        <CardContent>
          {user?.telegram_linked ? (
            <div className="flex flex-wrap items-center justify-between gap-3">
              <p className="text-sm">
                ✅ {t('telegram.linked')}
                {user.telegram_username && <span className="font-medium"> @{user.telegram_username}</span>}
              </p>
              {user.email && (
                <Button variant="outline" size="sm" onClick={handleUnlinkTelegram}>
                  {t('telegram.unlink')}
                </Button>
              )}
            </div>
          ) : (
            <TelegramAuthButton
              purpose="link"
              label={t('telegram.linkButton')}
              onDone={async () => {
                await reloadUser();
                toast.success(t('telegram.linkedToast'));
              }}
            />
          )}
        </CardContent>
      </Card>

      {/* Currency Info */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Globe className="w-5 h-5 text-muted-foreground" />
            <CardTitle>{t('settings.currency')}</CardTitle>
          </div>
        </CardHeader>
        <CardContent>
          <p className="text-muted-foreground">KZT (Tenge / Теңге)</p>
        </CardContent>
      </Card>

      {/* Account */}
      <Card>
        <CardHeader>
          <CardTitle>{t('nav.logout')}</CardTitle>
        </CardHeader>
        <CardContent>
          <Separator className="mb-4" />
          <Button variant="destructive" onClick={handleSignOut}>
            <LogOut className="w-4 h-4 mr-2" />
            {t('nav.logout')}
          </Button>
        </CardContent>
      </Card>

      {/* App Info */}
      <div className="text-center text-sm text-muted-foreground py-4">
        MyBudget v1.0.0
      </div>
    </div>
  );
}
