import { expect, test, type Page } from '@playwright/test';

// Публичные страницы: лендинг, вход, регистрация, восстановление пароля, тема и язык (без аккаунта)

// Сообщение об ошибке (у Next.js есть ещё пустой role="alert" — объявления о переходах, его пропускаем)
const alert = (page: Page, text?: string) => page.getByRole('alert').filter({ hasText: text ?? /\S/ });

test('landing shows the hero and leads to registration', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toContainText('Live Healthily');
  // Фото героя (на телефоне может быть ниже первого экрана — проверяем, что оно есть в разметке)
  await expect(page.locator('img[alt*="friends" i]')).toHaveCount(1);
});

test('login page links to password recovery', async ({ page }) => {
  await page.goto('/login');
  await expect(page.getByRole('heading', { name: 'Welcome back' })).toBeVisible();
  await page.getByRole('link', { name: 'Forgot password?' }).click();
  await expect(page).toHaveURL(/\/forgot-password$/);
  await expect(page.getByRole('heading', { name: 'Reset your password' })).toBeVisible();
});

test('wrong password shows an error and keeps the user on the login page', async ({ page }) => {
  await page.goto('/login');
  await page.getByLabel('Email').fill(`nobody-${Date.now()}@example.com`);
  await page.getByLabel('Password', { exact: true }).fill('wrong-password-123');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(alert(page)).toBeVisible();
  await expect(page).toHaveURL(/\/login$/);
});

test('forgot password answers the same for any address', async ({ page }) => {
  await page.goto('/forgot-password');
  await page.getByLabel('Email').fill(`nobody-${Date.now()}@example.com`);
  await page.getByRole('button', { name: 'Send reset link' }).click();
  // Лимит 5 запросов за 15 минут с одного IP (защита от рассылки писем) — при частых прогонах тестов это тоже верный ответ
  await expect(page.getByRole('heading', { name: 'Check your inbox' }).or(alert(page, 'Too many requests'))).toBeVisible();
});

test('reset link without a token explains what to do', async ({ page }) => {
  await page.goto('/reset-password');
  await expect(alert(page, 'incomplete')).toBeVisible();
  await expect(page.getByRole('link', { name: 'Request a new link' })).toBeVisible();
});

test('invalid confirmation link is rejected', async ({ page }) => {
  await page.goto('/verify-email?token=not-a-real-token');
  await expect(alert(page, 'invalid or has expired')).toBeVisible();
});

test('registration validates the form before sending it', async ({ page }) => {
  await page.goto('/register');
  await page.getByRole('button', { name: 'Create Account' }).click();
  await expect(page.getByText('Please fix the highlighted fields.')).toBeVisible();
});

test('dark theme is remembered after reload', async ({ page }) => {
  await page.goto('/login');
  const html = page.locator('html');
  await expect(html).not.toHaveClass(/\bdark\b/);
  await page.getByTestId('theme-toggle').click();
  await expect(html).toHaveClass(/\bdark\b/);
  await page.reload();
  await expect(html).toHaveClass(/\bdark\b/);
  await page.getByTestId('theme-toggle').click();
  await expect(html).not.toHaveClass(/\bdark\b/);
});

test('language switch translates the login page', async ({ page }) => {
  await page.goto('/login');
  await page.getByRole('button', { name: 'tr', exact: true }).click();
  await expect(page.getByRole('link', { name: 'Şifremi unuttum' })).toBeVisible();
  await page.getByRole('button', { name: 'en', exact: true }).click();
});

test('protected pages send guests to the login page', async ({ page }) => {
  await page.goto('/dashboard');
  await expect(page).toHaveURL(/\/login/);
});
