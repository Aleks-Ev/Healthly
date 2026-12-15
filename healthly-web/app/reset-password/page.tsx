'use client';

// Новый пароль по ссылке из письма (/reset-password?token=…). Токен одноразовый, живёт 30 минут;
// после смены пароля API завершает все сессии пользователя
import { Suspense, useState, type FormEvent } from 'react';
import { useSearchParams } from 'next/navigation';
import AuthLayout, { AuthSwitchLink } from '@/components/layout/AuthLayout';
import { PasswordField } from '@/components/ui/Field';
import Button from '@/components/ui/Button';
import Alert from '@/components/ui/Alert';
import { authApi, getErrorMessage } from '@/lib/api';
import { useI18n } from '@/lib/i18n';

export default function ResetPasswordPage() {
  const { t } = useI18n();
  return (
    <AuthLayout title={t.account.reset.title} subtitle={t.account.reset.subtitle} below={<AuthSwitchLink href="/login">{t.account.reset.signIn}</AuthSwitchLink>}>
      {/* useSearchParams известен только во время запроса — нужен Suspense (cacheComponents) */}
      <Suspense fallback={null}>
        <ResetPasswordForm />
      </Suspense>
    </AuthLayout>
  );
}

function ResetPasswordForm() {
  const { t } = useI18n();
  const r = t.account.reset;
  const token = useSearchParams().get('token') ?? '';
  const [password, setPassword] = useState('');
  const [repeat, setRepeat] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [isDone, setIsDone] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);

  if (!token) {
    return (
      <div className="space-y-4">
        <Alert>{r.missingToken}</Alert>
        <AuthSwitchLink href="/forgot-password">{r.requestNew}</AuthSwitchLink>
      </div>
    );
  }

  if (isDone) {
    return <Alert variant="success">{r.done}</Alert>;
  }

  const handleSubmit = async (event: FormEvent) => {
    event.preventDefault();
    setError(null);
    if (password.length < 8) {
      setError(t.auth.register.errors.passwordShort);
      return;
    }
    if (password !== repeat) {
      setError(r.mismatch);
      return;
    }
    setIsSubmitting(true);
    try {
      await authApi.resetPassword({ token, newPassword: password });
      setIsDone(true);
    } catch (err) {
      setError(getErrorMessage(err));
    } finally {
      setIsSubmitting(false);
    }
  };

  const passwordProps = { showLabel: t.auth.showPassword, hideLabel: t.auth.hidePassword, autoComplete: 'new-password', required: true, minLength: 8 };

  return (
    <form onSubmit={handleSubmit} className="space-y-5">
      <PasswordField label={r.newPassword} id="new-password" {...passwordProps} value={password} onChange={(e) => setPassword(e.target.value)} />
      <PasswordField label={r.repeatPassword} id="repeat-password" {...passwordProps} value={repeat} onChange={(e) => setRepeat(e.target.value)} />
      {error && <Alert>{error}</Alert>}
      {error && error !== r.mismatch && error !== t.auth.register.errors.passwordShort && (
        <AuthSwitchLink href="/forgot-password">{r.requestNew}</AuthSwitchLink>
      )}
      <Button type="submit" className="w-full rounded-xl! py-4! text-[15px]!" isLoading={isSubmitting}>
        {r.submit}
      </Button>
    </form>
  );
}
