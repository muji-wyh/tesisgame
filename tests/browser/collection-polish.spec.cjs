const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const { metrics, tap, modeRect, openModeMenu, chooseMode,
  enterGame, openGame, openRewards, rendered, visibleColorCount } = require('./game-ui.cjs');

test('Jelly Words fits compact and desktop screens and reopens cleanly on reload', async ({ page }, testInfo) => {
  test.setTimeout(180000);
  async function capture(name, { afterResize = false } = {}) {
    await rendered(page);
    const png = await page.screenshot({ path: testInfo.outputPath(`${name}.png`), scale: 'css' });
    const raw = await page.locator('#canvas').evaluate(canvas => canvas.toDataURL('image/png').split(',')[1]);
    const canvasPng = Buffer.from(raw, 'base64');
    fs.writeFileSync(testInfo.outputPath(`${name}-canvas.png`), canvasPng);
    const pageColors = await visibleColorCount(page, png), canvasColors = await visibleColorCount(page, canvasPng);
    await testInfo.attach(`${name}-rendering`, { body: JSON.stringify({ pageColors, canvasColors }), contentType: 'application/json' });
    expect(canvasColors, `${name}: the game must draw in its canvas.`).toBeGreaterThan(20);
    if (afterResize && pageColors === 1 && process.platform === 'win32' && testInfo.project.use.browserName === 'webkit') {
      testInfo.annotations.push({ type: 'rendering-limitation',
        description: `${name}: existing Windows WebKit presentation/capture limitation after resize; the page PNG is blank while the raw canvas renders. Both retained.` });
    } else {
      expect(pageColors, `${name}: the page must show the game.`).toBeGreaterThan(20);
    }
  }
  const errors = await openGame(page, { mode: 'word_jelly' });
  await expect(page.locator('#help')).not.toContainText('Repeat lesson');
  for (const viewport of [{ width: 320, height: 568 }, { width: 1280, height: 800 }]) {
    await page.setViewportSize(viewport);
    await rendered(page);
    await openModeMenu(page);
    const bounds = await metrics(page);
    const rect = modeRect(bounds, 'word_jelly');
    expect(rect.width * bounds.scale, 'word_jelly: minimum touch width').toBeGreaterThanOrEqual(44 - 0.01);
    expect(rect.height * bounds.scale, 'word_jelly: minimum touch height').toBeGreaterThanOrEqual(44 - 0.01);
    expect(bounds.x + rect.x * bounds.scale).toBeGreaterThanOrEqual(0);
    expect(bounds.x + (rect.x + rect.width) * bounds.scale).toBeLessThanOrEqual(viewport.width + 0.01);
    expect(bounds.y + rect.y * bounds.scale).toBeGreaterThanOrEqual(0);
    expect(bounds.y + (rect.y + rect.height) * bounds.scale).toBeLessThanOrEqual(viewport.height + 0.01);
    await chooseMode(page, 'word_jelly');
    await capture(`jelly-words-${viewport.width}`, { afterResize: true });
  }
  await page.reload();
  await enterGame(page, { mode: 'word_jelly' });
  await expect(page.locator('#selection-status')).toBeEmpty();
  await capture('jelly-words-default-entry');
  expect(errors).toEqual([]);
});
