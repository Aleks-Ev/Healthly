'use client';

// Подтверждение e-mail по ссылке из письма (/verify-email?token=…).
// Запрос отправляется один раз при открытии; если пользователь уже вошёл — обновляем его данные (баннер исчезнет)
import { Suspense, useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'next/navigation';
import { Loader2 } from 'lucide-react';
import AuthLayout, { AuthSwitchLink } from '@/components/layout/AuthLayout';
import Alert from '@/components/ui/Alert';
import { authApi } from '@/lib/api';
import { homePath, useAuth } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';

export default function VerifyEmailPage() {
  const { t } = useI18n();
  return (
    <AuthLayout title={t.account.verify.title} subtitle="">
      <Suspense fallback={null}>
        <VerifyEmail />
      </Suspense>
    </AuthLayout>
  );
}

type State = 'checking' | 'done' | 'failed';

function VerifyEmail() {
  const { t } = useI18n();
  const v = t.account.verify;
  const { user, setUser } = useAuth();
  const token = useSearchParams().get('token') ?? '';
  const [state, setState] = useState<State>(token ? 'checking' : 'failed');
  const started = useRef(false);

  useEffect(() => {
    // StrictMode вызывает эффект дважды, а токен одноразовый — второй запрос получил бы 400
    if (!token || started.current) {
      return;
    }
    started.current = true;
    authApi
      .confirmEmail(token)
      .then(() => {
        setState('done');
        if (user) {
          setUser({ ...user, emailConfirmed: true });
        }
      })
      .catch(() => setState('failed'));
  }, [token, user, setUser]);

  if (state === 'checking') {
    return (
      <p className="flex items-center gap-2 text-sm text-[#6c736c]">
        <Loader2 className="h-4 w-4 animate-spin" />
        {v.checking}
      </p>
    );
  }

  return (
    <div className="space-y-5">
      <Alert variant={state === 'done' ? 'success' : 'error'}>{state === 'done' ? v.done : v.failed}</Alert>
      <AuthSwitchLink href={user ? homePath(user.role) : '/login'}>{v.continue}</AuthSwitchLink>
    </div>
  );
}
