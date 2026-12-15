import { defineConfig, devices } from '@playwright/test';

// Автотесты интерфейса (Playwright). Запуск: npm run test:e2e
//   • сайт должен уже работать: E2E_BASE_URL (по умолчанию http://localhost:3000 — docker compose или npm run dev);
//   • браузер — установленный Google Chrome (channel: 'chrome'), отдельные браузеры Playwright скачивать не нужно;
//   • тесты с входом в кабинет запускаются, только если заданы E2E_EMAIL и E2E_PASSWORD (тестовый пациент).
export default defineConfig({
  testDir: './e2e',
  timeout: 60_000,
  expect: { timeout: 10_000 },
  fullyParallel: true,
  retries: process.env.CI ? 1 : 0,
  reporter: [['list'], ['html', { open: 'never', outputFolder: 'playwright-report' }]],
  use: {
    baseURL: process.env.E2E_BASE_URL ?? 'http://localhost:3000',
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
  },
  projects: [
    { name: 'desktop', use: { ...devices['Desktop Chrome'], channel: 'chrome', viewport: { width: 1366, height: 820 } } },
    { name: 'mobile', use: { ...devices['Pixel 7'], channel: 'chrome' } },
  ],
});
