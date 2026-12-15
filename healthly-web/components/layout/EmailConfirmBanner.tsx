'use client';

// Напоминание «подтвердите e-mail» над содержимым кабинета, пока пользователь не перешёл по ссылке из письма.
// «Send again» — новое письмо (API не чаще раза в минуту: 429 → «подождите минуту»)
import { useState } from 'react';
import { MailWarning } from 'lucide-react';
import { ApiError, authApi, getErrorMessage } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';

export default function EmailConfirmBanner() {
  const { user } = useAuth();
  const { t } = useI18n();
  const b = t.account.banner;
  const [message, setMessage] = useState<string | null>(null);
  const [isSending, setIsSending] = useState(false);

  if (!user || user.emailConfirmed) {
    return null;
  }

  const resend = async () => {
    setIsSending(true);
    try {
      await authApi.resendConfirmation();
      setMessage(b.sent);
    } catch (err) {
      setMessage(err instanceof ApiError && err.status === 429 ? b.tooSoon : getErrorMessage(err));
    } finally {
      setIsSending(false);
    }
  };

  return (
    <div role="status" className="mb-6 flex flex-wrap items-center gap-x-3 gap-y-2 rounded-2xl border border-[#ecd9c6] bg-[#fbf3ea] px-4 py-3 text-sm text-[#7a4a2a]">
      <MailWarning className="h-4 w-4 shrink-0" />
      <span className="min-w-0 flex-1">
        {b.text} <strong className="font-semibold break-all">{user.email}</strong>
      </span>
      {message ? (
        <span className="font-medium">{message}</span>
      ) : (
        <button onClick={resend} disabled={isSending} className="rounded-full bg-white px-3 py-1.5 font-medium text-[#7a4a2a] shadow-sm transition hover:bg-[#fffaf4] disabled:opacity-60">
          {b.resend}
        </button>
      )}
    </div>
  );
}
