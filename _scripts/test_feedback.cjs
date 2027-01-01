const assert = require('node:assert/strict');
const puppeteer = require('puppeteer');

async function testFeedback(siteUrl) {
  const browser = await puppeteer.launch();
  try {
    const page = await browser.newPage();
    const response = await page.goto(new URL('/feedback/', siteUrl).href, {
      waitUntil: 'domcontentloaded',
    });
    assert.equal(response.status(), 200, 'Feedback page did not load');

    async function choose(name, value) {
      await page.focus(`input[name="${name}"][value="${value}"]`);
      await page.keyboard.press('Space');
    }

    async function tabFrom(start, expected) {
      await page.focus(start);
      await page.keyboard.press('Tab');
      const focus = await page.evaluate(() => document.activeElement.name || document.activeElement.localName);
      assert.equal(focus, expected, `Tab from ${start} reached ${focus}, expected ${expected}`);
    }

    const rating = 'input[name="overall_rating"]';
    const returning = 'input[name="would_return"]:checked';
    await tabFrom(rating, 'summary');
    await choose('first_time', 'yes');
    await tabFrom(rating, 'felt_welcome');
    await choose('would_return', 'maybe');
    await tabFrom(returning, 'return_maybe_reason');
    await choose('would_return', 'no');
    await tabFrom(returning, 'return_no_reason');
    await choose('would_return', 'yes');
    await tabFrom(returning, 'summary');
    await choose('attendance_mode', 'online');
    await choose('first_time', 'no');
    await tabFrom(rating, 'av_quality');
    await choose('attendance_mode', 'in-person');
    await tabFrom(rating, 'summary');
    console.log('Feedback keyboard navigation passed.');
  } finally {
    await browser.close();
  }
}

testFeedback(process.argv[2]).catch(error => {
  console.error(error);
  process.exitCode = 1;
});
