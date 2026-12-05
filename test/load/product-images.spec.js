const { test, expect } = require('@playwright/test');

const products = [
  { permalink: 'duckworth-jacket',    title: 'Duckworth Woolfill Jacket' },
  { permalink: '5-panel-camp-cap',    title: '5 Panel Camp Cap' },
  { permalink: 'ranger-boot',         title: 'Red Wing Iron Ranger Boot' },
  { permalink: 'whitney-pullover',    title: 'Whitney pullover' },
  { permalink: 'scout-backpack',      title: 'Scout Backpack' },
  { permalink: 'hudderton-backpack',  title: 'Hudderton Backpack' },
  { permalink: 'ayres-chambray',      title: 'Ayres Chambray' },
  { permalink: 'gym-membership',      title: 'Gym membership' },
];

test.describe('Product images validation', () => {
  for (const product of products) {
    test(`Product images load for "${product.title}"`, async ({ page }) => {
      const response = await page.goto(`/product/${product.permalink}`, { waitUntil: 'domcontentloaded' });
      expect(response.ok()).toBeTruthy();
      await expect(page.locator('h1.product-title')).toContainText(product.title);

      const mainImage = page.locator('#product-title-image');
      await expect(mainImage).toHaveAttribute('src', `/uploads/${product.permalink}/${product.permalink}.jpg`);
      await expectImageLoaded(mainImage);

      const localThumbnails = page.locator('.thumbnail-image[src^="/uploads/"]');
      for (const thumbnail of await localThumbnails.all()) {
        await expectImageLoaded(thumbnail);
      }
      await expect(page.locator('.thumbnail-image[src=""]')).toHaveCount(0);
    });
  }

  test('Homepage product images load', async ({ page }) => {
    const response = await page.goto('/', { waitUntil: 'domcontentloaded' });
    expect(response.ok()).toBeTruthy();
    const images = await page.locator('.thumbnail img.img-fluid').all();
    expect(images.length).toBeGreaterThan(0);
    for (const image of images) {
      await expectImageLoaded(image);
    }
  });
});

async function expectImageLoaded(image) {
  await expect(image).toBeVisible();
  await expect(image).toHaveAttribute('src', /^(?!\/uploads\/placeholder\.png$).+/);
  await expect.poll(() => image.evaluate(element => element.naturalWidth)).toBeGreaterThan(0);
}
