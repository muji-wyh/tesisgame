const { test, expect } = require('@playwright/test');
const { openGame, openRewards, metrics, growthView,
  activateGrowthControl, chooseMode, openModeMenu, THEME_NAMES } = require('./game-ui.cjs');
const GROWTH_ACCENT = '#237a57';

test('the growth notebook and Home visits preserve the active game', async ({ page }, info) => {
  const errors = await openGame(page, { mode: 'word_jelly' });
  const keys = ['wordBuddies.medalProgress', 'growWithPip.growth.v1'];
  const saved = await page.evaluate(keys => keys.map(key => localStorage.getItem(key)), keys);
  await openRewards(page);
  expect((await growthView(page)).controls.filter(control => control.visible &&
    [...THEME_NAMES, 'NextWorld'].includes(control.name))).toEqual([]);
  await page.screenshot({ path: info.outputPath('growth-notebook.png'), scale: 'css' });
  await activateGrowthControl(page, 'GrowthBack');
  await openModeMenu(page);
  expect((await metrics(page)).library.controls.filter(control => control.visible && THEME_NAMES.includes(control.name))).toEqual([]);
  expect((await metrics(page)).library.visible).toBe(true);
  await chooseMode(page, 'word_jelly');
  await expect.poll(async () => (await metrics(page)).library.visible).toBe(false);
  expect((await metrics(page)).library.current).toBe('word_jelly');
  await expect.poll(() => page.locator('#game').evaluate(element => element.style.getPropertyValue('--voice-accent').toLowerCase()))
    .toBe(GROWTH_ACCENT);
  expect(await page.evaluate(keys => keys.map(key => localStorage.getItem(key)), keys)).toEqual(saved);
  expect(errors).toEqual([]);
});
