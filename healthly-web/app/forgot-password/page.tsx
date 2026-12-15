'use client';

// «Забыли пароль?»: просим e-mail, API всегда отвечает 202 (не раскрывает, есть ли такой пользователь),
// поэтому и сообщение после отправки одинаковое для всех
import { useState, type FormEvent } from 'react';
import { Mail } from 'lucide-react';
import AuthLayout, { AuthSwitchLink } from '@/components/layout/AuthLayout';
import { TextField } from '@/components/ui/Field';
import Button from '@/components/ui/Button';
import Alert from '@/components/ui/Alert';
import { authApi, getErrorMessage } from '@/lib/api';
import { useI18n } from '@/lib/i18n';

export default function ForgotPasswordPage() {
  const { t } = useI18n();
  const f = t.account.forgot;
  const [email, setEmail] = useState('');
  const [isSent, setIsSent] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  const handleSubmit = async (event: FormEvent) => {
    event.preventDefault();
    setError(null);
    setIsSubmitting(true);
    try {
      await authApi.forgotPassword(email.trim());
      setIsSent(true);
    } catch (err) {
      setError(getErrorMessage(err));
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <AuthLayout title={isSent ? f.sentTitle : f.title} subtitle={isSent ? '' : f.subtitle} below={<AuthSwitchLink href="/login">{f.back}</AuthSwitchLink>}>
      {isSent ? (
        <Alert variant="success">{f.sent}</Alert>
      ) : (
        <form onSubmit={handleSubmit} className="space-y-5">
          <TextField label={t.auth.login.email} id="email" type="email" autoComplete="email" placeholder={t.auth.login.emailPlaceholder} required value={email} onChange={(e) => setEmail(e.target.value)} />
          {error && <Alert>{error}</Alert>}
          <Button type="submit" className="w-full rounded-xl! py-4! text-[15px]!" isLoading={isSubmitting}>
            {!isSubmitting && <Mail className="h-4 w-4" />}
            {f.submit}
          </Button>
        </form>
      )}
    </AuthLayout>
  );
}
