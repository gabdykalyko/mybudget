import { useCallback, useEffect, useRef, useState } from 'react';
import { telegramApi, type TelegramPollResult, type TelegramPurpose } from '@/api/telegram';

const POLL_MS = 2000;
const TIMEOUT_MS = 10 * 60 * 1000;

function randomString(bytes: number): string {
  const data = crypto.getRandomValues(new Uint8Array(bytes));
  return btoa(String.fromCharCode(...data)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export type TelegramAuthState = 'idle' | 'waiting' | 'done' | 'rejected' | 'expired' | 'error';

/**
 * "Войти через Telegram": make a token (goes into the t.me link) and a secret (stays here),
 * open the bot right inside the click so no popup blocker interferes, then poll until the
 * person confirms in Telegram.
 */
export function useTelegramAuth(purpose: TelegramPurpose, onDone: (result: TelegramPollResult) => void) {
  const [bot, setBot] = useState<string | null>(null);
  const [state, setState] = useState<TelegramAuthState>('idle');
  const [link, setLink] = useState<string | null>(null);
  const timer = useRef<number | null>(null);
  const onDoneRef = useRef(onDone);
  useEffect(() => {
    onDoneRef.current = onDone;
  }, [onDone]);

  useEffect(() => {
    telegramApi.status().then((s) => setBot(s.enabled ? s.bot : null)).catch(() => setBot(null));
    return () => {
      if (timer.current) window.clearTimeout(timer.current);
    };
  }, []);

  const stop = useCallback(() => {
    if (timer.current) window.clearTimeout(timer.current);
    timer.current = null;
  }, []);

  const cancel = useCallback(() => {
    stop();
    setState('idle');
  }, [stop]);

  const begin = useCallback(async () => {
    if (!bot) return;
    stop();
    const token = randomString(24); // 32 characters
    const secret = randomString(32);
    const url = `https://t.me/${bot}?start=${purpose}_${token}`;
    setLink(url);
    window.open(url, '_blank', 'noopener');
    setState('waiting');

    try {
      await telegramApi.start(purpose, token, secret);
    } catch {
      setState('error');
      return;
    }

    const startedAt = Date.now();
    const tick = async () => {
      if (Date.now() - startedAt > TIMEOUT_MS) return setState('expired');
      try {
        const result = await telegramApi.poll(token, secret);
        if (result.status === 'confirmed' || result.status === 'linked') {
          setState('done');
          onDoneRef.current(result);
          return;
        }
        if (result.status === 'rejected' || result.status === 'expired') return setState(result.status);
      } catch {
        // Network hiccup (e.g. phone switching back from Telegram): keep trying.
      }
      timer.current = window.setTimeout(tick, POLL_MS);
    };
    timer.current = window.setTimeout(tick, POLL_MS);
  }, [bot, purpose, stop]);

  return { available: !!bot, state, link, begin, cancel };
}
