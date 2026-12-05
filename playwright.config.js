const { defineConfig, devices } = require('@playwright/test');

module.exports = defineConfig({
  testDir: './test/load',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: 0,
  workers: parseInt(process.env.CONCURRENT_USERS || '10', 10),
  reporter: [
    ['list'],
    ['json', { outputFile: 'playwright-report/load-test-results.json' }],
    ['html', { outputFolder: 'playwright-report/html' }]
  ],
  use: {
    baseURL: process.env.BASE_URL || 'http://localhost:8080',
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],
  timeout: parseInt(process.env.TEST_DURATION_MS || '60000', 10) + 60000,
  expect: {
    timeout: 10000
  },
});
