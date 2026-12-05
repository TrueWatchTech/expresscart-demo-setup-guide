const { test, expect } = require('@playwright/test');

const BASE_URL = process.env.BASE_URL || 'http://localhost:8080';
const CONCURRENT_USERS = parseInt(process.env.CONCURRENT_USERS || '10', 10);
const TEST_DURATION_MS = parseInt(process.env.TEST_DURATION_MS || '60000', 10);
const PRODUCT_ID = process.env.LOAD_TEST_PRODUCT_ID || '6b140ae4e0d601002d720813';

async function checkout(request, userId) {
  const startedAt = Date.now();

  const addCartResponse = await request.post(`${BASE_URL}/product/addtocart`, {
    form: {
      productId: PRODUCT_ID,
      productQuantity: '1',
      productVariant: '',
      productComment: ''
    }
  });
  expect(addCartResponse.ok()).toBeTruthy();

  const customerResponse = await request.post(`${BASE_URL}/customer/save`, {
    form: {
      email: `loadtest-${userId}@example.com`,
      company: 'Load Test',
      firstName: 'Load',
      lastName: `Test${userId}`,
      address1: '123 Test St',
      address2: '',
      country: 'United States',
      state: 'CA',
      postcode: '90210',
      phone: '5555551234',
      password: '',
      orderComment: 'Playwright load test'
    }
  });
  expect(customerResponse.ok()).toBeTruthy();

  const setupResponse = await request.post(`${BASE_URL}/stripe/setup`);
  expect(setupResponse.ok()).toBeTruthy();
  const setup = await setupResponse.json();
  expect(setup.clientSecret).toContain('_secret');

  const paymentIntent = setup.clientSecret.split('_secret')[0];
  const checkoutResponse = await request.get(`${BASE_URL}/stripe/checkout_action?payment_intent=${paymentIntent}`, {
    maxRedirects: 0
  });
  expect([302, 303]).toContain(checkoutResponse.status());
  expect(checkoutResponse.headers().location).toContain('/payment/');

  const duration = Date.now() - startedAt;
  console.log(`User ${userId}: checkout completed in ${duration}ms`);
}

test.describe('Checkout load test', () => {
  for (let i = 0; i < CONCURRENT_USERS; i += 1) {
    test(`checkout worker ${i + 1}`, async ({ request }) => {
      const endAt = Date.now() + TEST_DURATION_MS;
      let completed = 0;

      while (Date.now() < endAt) {
        await checkout(request, `${Date.now()}-${i}-${completed}`);
        completed += 1;
      }

      console.log(`Worker ${i + 1}: completed ${completed} checkouts`);
    });
  }
});
