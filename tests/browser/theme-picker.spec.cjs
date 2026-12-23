const { test, expect } = require('@playwright/test');
const { openGame, metrics, openRewards, openModeMenu,
  activateGrowthControl, chooseMode, growthView, enterGame, THEME_NAMES } = require('./game-ui.cjs');
const KEY = 'pipAndWords.presentation.v1';
const GROWTH_PALETTE = { background: '#effbef', accent: '#237a57' };

async function expectGrowthPalette(page) {
  await expect(page.locator('meta[name="theme-color"]')).toHaveAttribute('content', GROWTH_PALETTE.background);
  await expect.poll(() => page.locator('#game').evaluate(element => element.style.getPropertyValue('--voice-accent').toLowerCase()))
    .toBe(GROWTH_PALETTE.accent);
}

test('Home hides retired theme controls and preserves historical preferences', async ({ page }, info) => {
  test.setTimeout(150000);
  await page.addInitScript(key => {
    if (localStorage.getItem(key) === null) localStorage.setItem(key, JSON.stringify({ muted: false, preferred_theme: 'candy' }));
    document.addEventListener('DOMContentLoaded', () => {
      window.initialHomeTheme = { theme: wordBuddiesHost.loadingTheme(),
        saved: JSON.parse(localStorage.getItem(key) || '{}').preferred_theme };
    });
  }, KEY);
  const errors = await openGame(page, { mode: 'word_jelly' });
  await expectGrowthPalette(page);
  const growth = await page.evaluate(() => localStorage.getItem('growWithPip.growth.v1'));
  await openRewards(page);
  expect((await growthView(page)).controls.filter(control => control.visible &&
    [...THEME_NAMES, 'NextWorld', 'WorldChoices'].includes(control.name))).toEqual([]);
  await activateGrowthControl(page, 'GrowthBack');
  await openModeMenu(page);
  expect((await metrics(page)).library.controls.filter(control => control.visible && THEME_NAMES.includes(control.name))).toEqual([]);
  expect(await page.evaluate(key => JSON.parse(localStorage.getItem(key)).preferred_theme, KEY)).toBe('candy');
  expect(await page.evaluate(() => localStorage.getItem('growWithPip.growth.v1'))).toBe(growth);
  await chooseMode(page, 'word_jelly');
  await expect.poll(async () => (await metrics(page)).library.visible).toBe(false);
  await expectGrowthPalette(page);
  await page.reload();
  expect(await page.evaluate(() => initialHomeTheme)).toEqual({ theme: 'spring', saved: 'candy' });
  expect(await page.evaluate(key => JSON.parse(localStorage.getItem(key)).preferred_theme, KEY)).toBe('candy');
  await expect(page.locator('#loading-themes')).toBeHidden();
  await enterGame(page, { mode: 'word_jelly' });
  await expectGrowthPalette(page);
  await page.screenshot({ path: info.outputPath('automatic-growth-after-reload.png'), scale: 'css' });
  expect(errors).toEqual([]);
});
