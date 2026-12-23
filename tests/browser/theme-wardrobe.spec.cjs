const { test, expect } = require('@playwright/test');
const {
  metrics, tap, rendered, openGame, enterGame, chooseMode, libraryControl,
  openRewards, openModeMenu, collectionHeaderRect, growthView,
  contentBounds, pipHeaderRect
} = require('./game-ui.cjs');

const PRESENTATION_KEY = 'pipAndWords.presentation.v1';
const MEDAL_KEY = 'wordBuddies.medalProgress';
const GROWTH_PALETTE = { background: '#effbef', accent: '#237a57' };

async function record(page, key = PRESENTATION_KEY) {
  return page.evaluate(key => localStorage.getItem(key), key);
}

function cssClip(bounds, rect, padding = 0) {
  return {
    x: bounds.x + rect.x * bounds.scale - padding,
    y: bounds.y + rect.y * bounds.scale - padding,
    width: rect.width * bounds.scale + padding * 2,
    height: rect.height * bounds.scale + padding * 2
  };
}

async function closeRewards(page) {
  const back = collectionHeaderRect(await metrics(page), 'back');
  await tap(page, back.x + back.width / 2, back.y + back.height / 2);
  await expect.poll(async () => (await growthView(page)).visible).toBe(false);
  await rendered(page);
}

async function settled(page) {
  await page.mouse.move(0, 0);
  await page.waitForTimeout(1800);
  await rendered(page);
}

async function seedHistoricalTheme(page) {
  await page.addInitScript(key => {
    if (localStorage.getItem(key) === null) localStorage.setItem(key, JSON.stringify({ muted: false, preferred_theme: 'candy' }));
  }, PRESENTATION_KEY);
}

async function expectGrowthPalette(page) {
  await expect(page.locator('meta[name="theme-color"]')).toHaveAttribute('content', GROWTH_PALETTE.background);
  await expect.poll(() => page.locator('#game').evaluate(element => element.style.getPropertyValue('--voice-accent').toLowerCase()))
    .toBe(GROWTH_PALETTE.accent);
}

async function foregroundDifference(page, first, second, firstColor, secondColor) {
  return page.evaluate(async ({ sources, colors }) => {
    const pictures = await Promise.all(sources.map(async source => {
      const image = new Image();
      image.src = `data:image/png;base64,${source}`;
      await image.decode();
      const canvas = document.createElement('canvas');
      canvas.width = image.width; canvas.height = image.height;
      const context = canvas.getContext('2d');
      context.drawImage(image, 0, 0);
      return { width: image.width, height: image.height,
        data: context.getImageData(0, 0, image.width, image.height).data };
    }));
    if (pictures[0].width !== pictures[1].width || pictures[0].height !== pictures[1].height) {
      throw new Error('Wardrobe comparison requires identically sized Pip crops.');
    }
    const backgrounds = colors.map(color => [1, 3, 5].map(start => parseInt(color.slice(start, start + 2), 16)));
    const distance = (data, offset, other) => Math.sqrt([0, 1, 2]
      .reduce((sum, channel) => sum + (data[offset + channel] - other[channel]) ** 2, 0));
    let commonForeground = 0, changed = 0;
    for (let index = 0; index < pictures[0].data.length; index += 4) {
      const a = pictures[0].data, b = pictures[1].data;
      if (distance(a, index, backgrounds[0]) <= 60 || distance(b, index, backgrounds[1]) <= 60) continue;
      commonForeground++;
      if (distance(a, index, [b[index], b[index + 1], b[index + 2]]) > 55) changed++;
    }
    return { commonForeground, changed, fraction: changed / Math.max(1, commonForeground) };
  }, { sources: [first, second].map(buffer => buffer.toString('base64')), colors: [firstColor, secondColor] });
}

test('Home visits preserve Pip earned appearance in the header and growth notebook', async ({ page }, testInfo) => {
  test.setTimeout(240000);
  await page.setViewportSize({ width: 390, height: 1560 });
  await seedHistoricalTheme(page);
  const errors = await openGame(page, { reducedMotion: 'reduce' });
  await expectGrowthPalette(page);
  const originalMedals = await record(page, MEDAL_KEY);
  const originalSelection = await page.locator('#selection-status').textContent();
  const originalAge = (await metrics(page)).library.pip_age;
  await settled(page);
  const baselineBounds = await metrics(page);
  const baseline = await page.screenshot({ path: testInfo.outputPath('growth-pip-original.png'),
    clip: cssClip(baselineBounds, pipHeaderRect(baselineBounds), 2), scale: 'css' });
  await openModeMenu(page);
  expect((await metrics(page)).library.pip_age).toBe(originalAge);
  expect(JSON.parse(await record(page)).preferred_theme).toBe('candy');
  await chooseMode(page, 'word_jelly');
  await expect.poll(async () => (await metrics(page)).library.visible).toBe(false);
  await expectGrowthPalette(page);
  await settled(page);
  const bounds = await metrics(page), content = contentBounds(bounds);
  const clip = cssClip(bounds, pipHeaderRect(bounds), 2);
  const pip = await page.screenshot({ path: testInfo.outputPath('growth-pip-after-home.png'), clip, scale: 'css' });
  await page.waitForTimeout(180);
  expect((await page.screenshot({ clip, scale: 'css' })).equals(pip), 'The compared Pip has settled.').toBe(true);
  const difference = await foregroundDifference(page, baseline, pip, GROWTH_PALETTE.background, GROWTH_PALETTE.background);
  expect(difference.commonForeground, 'The crop contains the actual mascot').toBeGreaterThan(100);
  expect(difference.fraction, 'Visiting Home keeps the earned Pip appearance').toBeLessThan(0.02);
  await page.screenshot({ path: testInfo.outputPath('growth-header-after-home.png'), scale: 'css',
    clip: cssClip(bounds, { x: content.x, y: content.padding, width: content.width, height: content.header }) });
  await openRewards(page);
  await settled(page);
  await page.screenshot({ path: testInfo.outputPath('growth-notebook-after-home.png'), fullPage: true, scale: 'css' });
  await closeRewards(page);
  expect(await record(page, MEDAL_KEY), 'Home visits never award or remove medal pieces.').toBe(originalMedals);
  expect(await page.locator('#selection-status').textContent()).toBe(originalSelection);
  expect(errors).toEqual([]);
});

test('compact Home preserves historical preferences and chest reservation on reload', async ({ page }, testInfo) => {
  test.setTimeout(150000);
  await page.setViewportSize({ width: 320, height: 568 });
  await seedHistoricalTheme(page);
  await page.addInitScript(key => {
    document.addEventListener('DOMContentLoaded', () => {
      window.initialWardrobeTheme = { theme: wordBuddiesHost.loadingTheme(),
        saved: JSON.parse(localStorage.getItem(key) || '{}').preferred_theme };
    });
  }, PRESENTATION_KEY);
  const errors = await openGame(page, { reducedMotion: 'reduce' });
  await openModeMenu(page);
  const originalMedals = await record(page, MEDAL_KEY);
  const viewport = page.viewportSize();
  async function checkTouchTarget(name) {
    const control = await libraryControl(page, name), bounds = await metrics(page);
    const [x, y, width, height] = control.rect, rect = cssClip(bounds, { x, y, width, height });
    expect(rect.width, `${name}: minimum touch width`).toBeGreaterThanOrEqual(44 - 0.01);
    expect(rect.height, `${name}: minimum touch height`).toBeGreaterThanOrEqual(44 - 0.01);
    expect(rect.x, `${name}: left edge`).toBeGreaterThanOrEqual(-0.01);
    expect(rect.y, `${name}: top edge`).toBeGreaterThanOrEqual(-0.01);
    expect(rect.x + rect.width, `${name}: right edge`).toBeLessThanOrEqual(viewport.width + 0.01);
    expect(rect.y + rect.height, `${name}: bottom edge`).toBeLessThanOrEqual(viewport.height + 0.01);
  }
  for (const name of ['Mode_word_jelly', 'HomeCollection', 'LibrarySound']) await checkTouchTarget(name);
  expect(JSON.parse(await record(page)).preferred_theme).toBe('candy');
  expect(await record(page, MEDAL_KEY)).toBe(originalMedals);
  await chooseMode(page, 'word_jelly');
  await expect.poll(async () => (await metrics(page)).library.visible).toBe(false);
  await expectGrowthPalette(page);
  const saved = await record(page);
  await page.reload();
  expect(await page.evaluate(() => initialWardrobeTheme)).toEqual({ theme: 'spring', saved: 'candy' });
  expect(await record(page)).toBe(saved);
  await expect(page.locator('#enter-game')).toBeEnabled({ timeout: 60000 });
  await expect(page.locator('#loading-themes')).toBeHidden();
  await enterGame(page);
  await expectGrowthPalette(page);
  const reloaded = await record(page);
  expect(JSON.parse(reloaded).preferred_theme).toBe(JSON.parse(saved).preferred_theme);
  expect(await record(page, MEDAL_KEY)).toBe(originalMedals);
  await settled(page);
  await page.screenshot({ path: testInfo.outputPath('growth-pip-reloaded-320.png'), scale: 'css' });
  expect(errors).toEqual([]);
});
