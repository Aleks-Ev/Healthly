import { expect, test } from '@playwright/test';

// Кабинет пациента. Нужен тестовый пациент с анализами: E2E_EMAIL / E2E_PASSWORD (не коммитить, передавать через окружение)
const email = process.env.E2E_EMAIL;
const password = process.env.E2E_PASSWORD;

test.describe('patient dashboard', () => {
  test.skip(!email || !password, 'Set E2E_EMAIL and E2E_PASSWORD to run the signed-in tests');

  test.beforeEach(async ({ page }) => {
    await page.goto('/login');
    await page.getByLabel('Email').fill(email!);
    await page.getByLabel('Password', { exact: true }).fill(password!);
    await page.getByRole('button', { name: 'Sign In' }).click();
    await expect(page).toHaveURL(/\/dashboard/);
  });

  test('shows results with explanations and the trend chart', async ({ page }) => {
    await expect(page.getByRole('heading', { name: 'Latest indicators' })).toBeVisible();
    const explanation = page.getByText('What is this test?').first();
    await explanation.click();
    await expect(page.locator('details[open] p').first()).not.toBeEmpty();
    await expect(page.getByRole('heading', { name: 'Health Trends' })).toBeVisible();
  });

  test('downloads the PDF report', async ({ page }) => {
    const downloadPromise = page.waitForEvent('download');
    await page.getByRole('button', { name: 'Download PDF' }).click();
    const download = await downloadPromise;
    expect(download.suggestedFilename()).toMatch(/^healthly-report-\d{4}-\d{2}-\d{2}\.pdf$/);
  });

  test('chart does not overflow the page on a laptop screen', async ({ page }) => {
    const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
    expect(overflow).toBeLessThanOrEqual(0);
  });
});
