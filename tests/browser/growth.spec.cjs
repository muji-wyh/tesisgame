const { test, expect } = require('@playwright/test');
const words = require('../../words.json');
const { openGame, enterGame, metrics, tap, rendered, chooseMode,
  pipHeaderRect } = require('./game-ui.cjs');

const KEY = 'growWithPip.growth.v1';
const MASTERY_STREAK = 3;
// The 0..100 ProgressBar snaps to its default 0.01 step before its value is published.
const GROWTH_BAR_RATIO_TOLERANCE = 0.01 / 100 / 2 + 1e-12;
const cohort = words.filter(word => word.min_age === 3);
const growth = page => page.locator('#growth-status').evaluate(node => JSON.parse(node.dataset.snapshot || '{}'));
const view = page => page.locator('#growth-status').evaluate(node => JSON.parse(node.dataset.view || '{}'));

async function seedRecord(page, record) {
  await page.addInitScript(({ key, record }) => {
    if (!sessionStorage.getItem('growth-test-seeded')) {
      localStorage.setItem(key, record);
      sessionStorage.setItem('growth-test-seeded', 'true');
    }
  }, { key: KEY, record });
}

async function seedLegacyCohort(page, learningAge, streaks) {
  // Deliberately exercise the production migration from the previous cohort-based level save.
  await seedRecord(page, `[growth]\nversion=1\nlevel=${learningAge}\nstreaks=${JSON.stringify(streaks)}\nreceipts=[]\n`);
}

async function seedCurrentState(page, { level = 0, age = 0, streaks = {}, masteredWords = [] }) {
  await seedRecord(page, `[growth]\nversion=3\nlevel=${level}\nage=${age}\nstreaks=${JSON.stringify(streaks)}\nmastered_words=${JSON.stringify(masteredWords)}\nreceipts=[]\n`);
}

async function press(page, control) {
  expect(control?.visible).toBe(true);
  const [x, y, width, height] = control.rect;
  await tap(page, x + width / 2, y + height / 2);
  await rendered(page);
}

async function pressNamed(page, name) {
  await expect.poll(async () => (await view(page)).controls?.some(control => control.name === name)).toBe(true);
  await press(page, (await view(page)).controls.find(control => control.name === name));
}

async function expectHeaderBadge(page) {
  const state = await growth(page);
  await expect.poll(async () => {
    const bar = (await view(page)).controls?.find(control => control.name === 'GrowthProgressBar');
    return bar ? Math.abs(bar.value / bar.max_value - state.level_progress) : Infinity;
  }, { message: 'The visible growth bar follows the next Lv goal independently of the age cohort' }).toBeLessThanOrEqual(GROWTH_BAR_RATIO_TOLERANCE);
  const layout = await view(page), bounds = await metrics(page);
  const badge = layout.controls.find(control => control.name === 'GrowthProgressButton');
  const bar = layout.controls.find(control => control.name === 'GrowthProgressBar');
  const age = layout.controls.find(control => control.name === 'PipAgeLabel');
  expect(badge.visible).toBe(true);
  expect(badge.disabled).toBe(false);
  expect(badge.description).toContain(state.label);
  expect(badge.description).not.toContain(state.age_label);
  expect(badge.description).not.toContain('current age set');
  expect(badge.description).toContain('View your words');
  if (state.level_completed) expect(badge.description).toContain('Maximum level reached');
  else {
    expect(badge.description).toContain(`Master ${state.level_remaining} new`);
    expect(badge.description).toContain(`Lv${state.level + 1}`);
  }
  expect(age, 'Pip communicates age through artwork without a header caption').toBeUndefined();
  expect(layout.pip?.visible).toBe(true);
  expect(layout.pip.age).toBe(state.age);
  expect(layout.pip.description).toContain(state.age_label);
  expect(layout.pip.description).toContain('Press for a new move');
  expect(bar.visible).toBe(true);
  const [x, y, width, height] = badge.rect;
  const [barX, barY, barWidth, barHeight] = bar.rect;
  expect(x).toBeGreaterThanOrEqual(0);
  expect(y).toBeGreaterThanOrEqual(0);
  expect(x + width).toBeLessThanOrEqual(bounds.width + 0.5);
  expect(y + height).toBeLessThanOrEqual(bounds.height + 0.5);
  expect(width * bounds.scale, 'Growth has a compact header footprint').toBeLessThanOrEqual(180);
  expect(width * bounds.scale).toBeGreaterThanOrEqual(43.5);
  expect(height * bounds.scale).toBeGreaterThanOrEqual(43.5);
  expect(height * bounds.scale).toBeLessThanOrEqual(56.5);
  expect(barWidth).toBeGreaterThan(0);
  expect(barHeight).toBeGreaterThan(0);
  expect(barX).toBeGreaterThanOrEqual(x - 0.5);
  expect(barY).toBeGreaterThanOrEqual(y - 0.5);
  expect(barX + barWidth, 'The progress track stays inside its entry button').toBeLessThanOrEqual(x + width + 0.5);
  expect(barY + barHeight).toBeLessThanOrEqual(y + height + 0.5);
  const pip = pipHeaderRect(bounds);
  expect(pip.width * bounds.scale, 'Pip remains a reachable menu target').toBeGreaterThanOrEqual(43.5);
  expect(pip.height * bounds.scale).toBeGreaterThanOrEqual(43.5);
  expect((x - pip.x - pip.width) * bounds.scale, 'Mastery stays directly beside Pip').toBeLessThanOrEqual(9);
  expect(Math.abs(y + height / 2 - pip.y - pip.height / 2) * bounds.scale,
    'Pip and growth share one centered companion cluster').toBeLessThanOrEqual(2);
  expect(pip.x + pip.width).toBeLessThan(x);
  const targets = [layout.pip, ...layout.controls.filter(item => item.visible &&
    ['GrowthProgressButton', 'Home', 'Voice', 'Hint', 'StudyGarden'].includes(item.name))];
  const wallet = layout.controls.find(item => item.name === 'CoinBalance');
  const overlaps = (a, b) => a[0] < b[0] + b[2] - 0.5 && a[0] + a[2] > b[0] + 0.5 &&
    a[1] < b[1] + b[3] - 0.5 && a[1] + a[3] > b[1] + 0.5;
  expect(wallet.visible).toBe(true);
  expect(wallet.rect[0]).toBeGreaterThan(x + width);
  expect(layout.controls.find(item => item.name === 'Home').visible, 'The Home action stays visible on narrow screens').toBe(true);
  for (const [index, target] of targets.entries()) {
    expect(target.rect[2] * bounds.scale).toBeGreaterThanOrEqual(43.5);
    expect(target.rect[3] * bounds.scale).toBeGreaterThanOrEqual(43.5);
    expect(overlaps(target.rect, wallet.rect), `${target.name} leaves the wallet clear`).toBe(false);
    for (const other of targets.slice(index + 1)) expect(overlaps(target.rect, other.rect),
      `${target.name} and ${other.name} have separate hit targets`).toBe(false);
  }
  return { state, layout, badge, bar, bounds };
}

test('new device starts at Lv0 with Baby Pip, an age 3 lesson, and a complete notebook', async ({ page }, info) => {
  const errors = await openGame(page);
  await expect(page).toHaveTitle("Pip's world");
  await expect.poll(async () => (await growth(page)).level).toBe(0);
  expect((await growth(page)).age).toBe(0);
  expect((await growth(page)).age_label).toBe('Baby');
  expect((await growth(page)).learning_age).toBe(3);
  expect((await growth(page)).level_required).toBe(1);
  expect((await growth(page)).total).toBe(80);
  expect(await page.evaluate(() => ['leaderboardState', 'playroomState'].some(name => name in window.wordBuddiesHost))).toBe(false);
  await expect.poll(async () => Boolean((await view(page)).board)).toBe(true);
  const { layout, badge, bounds } = await expectHeaderBadge(page);
  expect(badge.rect[1] + badge.rect[3]).toBeLessThanOrEqual(layout.board.rect[1] - 2);
  const headerBottom = Math.max(badge.rect[1] + badge.rect[3],
    layout.pip.rect[1] + layout.pip.rect[3]);
  const rewardStripHeight = bounds.height * bounds.scale <= 440 ? 34 : 46;
  const actionsBottom = Math.max(headerBottom, ...layout.controls.filter(item => item.visible &&
    ['Home', 'Voice', 'Hint', 'StudyGarden'].includes(item.name)).map(item => item.rect[1] + item.rect[3]));
  expect((layout.board.rect[1] - actionsBottom) * bounds.scale - rewardStripHeight,
    'The board follows the header and chest feedback strip without an extra growth row').toBeLessThanOrEqual(20);
  await page.screenshot({ path: info.outputPath('growth-board.png'), scale: 'css' });
  await pressNamed(page, 'GrowthProgressButton');
  await expect.poll(async () => (await view(page)).catalog?.word_count).toBe(80);
  expect((await view(page)).catalog.visible_word_ids).toContain('a');
  await pressNamed(page, 'GrowthAge4');
  await expect.poll(async () => (await view(page)).catalog?.age_band).toBe('4');
  expect((await view(page)).notice).toContain('Preview only');
  expect((await growth(page)).level).toBe(0);
  expect((await growth(page)).age).toBe(0);
  await page.screenshot({ path: info.outputPath('growth-notebook.png'), scale: 'css' });
  await pressNamed(page, 'GrowthBack');
  await expect.poll(async () => (await view(page)).visible).toBe(false);
  expect(errors).toEqual([]);
});

test('partial growth remains accessible in every mode on desktop, narrow, and short screens', async ({ page }, info) => {
  test.skip(info.project.name !== 'desktop-chromium', 'The responsive matrix runs once; device projects retain the real growth-flow coverage.');
  test.setTimeout(240000);
  const mastered = cohort.slice(0, 21);
  await seedLegacyCohort(page, 3, Object.fromEntries(mastered.map(word => [word.id, 6])));
  const errors = await openGame(page);
  const cases = [
    { mode: 'word_jelly', width: 1366, height: 768 },
    { mode: 'word_jelly', width: 390, height: 844 },
    { mode: 'word_jelly', width: 844, height: 390 },
    { mode: 'word_jelly', width: 320, height: 568 }
  ];
  for (const item of cases) {
    await page.setViewportSize({ width: item.width, height: item.height });
    await rendered(page);
    await chooseMode(page, item.mode);
    await expect.poll(async () => (await metrics(page)).library.current).toBe(item.mode);
    const badge = await expectHeaderBadge(page);
    expect(badge.state.level).toBe(8);
    expect(badge.state.age).toBe(0);
    expect(badge.state.level_mastered).toBe(1);
    expect(badge.state.level_required).toBe(4);
    expect(badge.state.mastered).toBe(mastered.length);
    expect(badge.state.progress).toBeCloseTo(mastered.length / cohort.length, 6);
    await page.screenshot({ path: info.outputPath(`growth-header-${item.mode}-${item.width}x${item.height}.png`), scale: 'css' });
    await pressNamed(page, 'GrowthProgressButton');
    await expect.poll(async () => (await view(page)).catalog?.age_band).toBe('3');
    expect((await view(page)).catalog.word_count).toBe(cohort.length);
    await pressNamed(page, 'GrowthBack');
    await expect.poll(async () => (await view(page)).visible).toBe(false);
    expect((await metrics(page)).library.current).toBe(item.mode);
  }
  expect(errors).toEqual([]);
});

test('existing six-answer saves adopt three-answer mastery without losing earned words or receipts', async ({ page }) => {
  const ids = cohort.slice(0, 6).map(word => word.id);
  const streaks = Object.fromEntries(ids.map((id, index) => [id, [3, 4, 5, 6, 2, 0][index]]));
  const masteredWords = [ids[3], ids[5]], receipt = 'previous-round:accepted-answer';
  await seedRecord(page, `[growth]\nversion=2\nlevel=1\nage=0\nstreaks=${JSON.stringify(streaks)}\nmastered_words=${JSON.stringify(masteredWords)}\nreceipts=["${receipt}"]\n`);
  const errors = await openGame(page, { mode: 'word_jelly' });
  const current = await growth(page);
  expect(ids.slice(0, 4).map(id => current.streaks[id])).toEqual([3, 3, 3, 3]);
  expect(current.streaks[ids[4]]).toBe(2);
  expect(current.streaks[ids[5]] || 0).toBe(0);
  expect(current.mastered).toBe(4);
  expect(current.lifetime_mastered).toBe(5);
  expect(current.level).toBe(3);
  expect(current.age).toBe(0);
  const saved = await page.evaluate(key => localStorage.getItem(key), KEY);
  expect(saved).toMatch(/version=4/);
  expect(saved).toContain(receipt);
  await page.reload();
  await enterGame(page, { mode: 'word_jelly' });
  const restored = await growth(page);
  expect(restored.streaks).toEqual(current.streaks);
  expect(restored.lifetime_mastered).toBe(5);
  expect(restored.level).toBe(3);
  expect(await page.evaluate(key => localStorage.getItem(key), KEY)).toBe(saved);
  expect(errors).toEqual([]);
});
