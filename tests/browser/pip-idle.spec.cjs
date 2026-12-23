const { test, expect } = require('@playwright/test');
const { metrics, tap, rendered, openGame, headerPoint } = require('./game-ui.cjs');

test.use({ viewport: { width: 390, height: 844 } });

async function gameState(page) {
  return page.evaluate(() => ({
    selection: document.getElementById('selection-status').textContent,
    saves: ['wordBuddies.medalProgress', 'wordBuddies.playroom', 'wordBuddies.favoriteReward']
      .map(key => [key, localStorage.getItem(key)])
  }));
}

test('Pip offers six direct reactions in the Jelly Words header without changing saved progress', async ({ page }, testInfo) => {
  const errors = await openGame(page, { mode: 'word_jelly' });
  const original = await gameState(page);
  const pip = headerPoint(await metrics(page), 'pip');
  const captions = ["Pip's happy dance!", 'Crunch! A carrot for Pip!', 'Pop! Bubble party!',
    'High five, friend!', 'Peekaboo! Here is Pip!', 'Flutter, flutter! Hello!'];
  for (const [index, caption] of captions.entries()) {
    if (index > 0) await page.waitForTimeout(1950);
    await tap(page, pip.x, pip.y);
    await expect(page.locator('#game-status')).toContainText(caption);
    expect((await gameState(page)).saves).toEqual(original.saves);
    if (index >= 3) await page.screenshot({ path: testInfo.outputPath(`pip-new-reaction-${index}.png`), scale: 'css' });
  }
  await rendered(page);
  expect(errors).toEqual([]);
});
