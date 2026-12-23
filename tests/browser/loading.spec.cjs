const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('@playwright/test');
const { installGamepad, pressGamepad } = require('./gamepad.cjs');
const { inlineMascot } = require('../../tools/prepare-godot.cjs');

const root = path.resolve(__dirname, '..', '..');
const config = JSON.parse(fs.readFileSync(path.join(root, 'build', 'web', 'index.html'), 'utf8')
  .match(/const config = (\{[^\r\n]*\});/)[1]);

async function enterGame(page) {
  await expect(page.locator('#enter-game')).toBeEnabled({ timeout: 60000 });
  await page.locator('#enter-game').click();
}

async function useMaintainedShell(page) {
  const shell = inlineMascot(fs.readFileSync(path.join(root, 'web', 'shell.html'), 'utf8'))
    .replace('$GODOT_HEAD_INCLUDE', '')
    .replace('$GODOT_URL', `${config.executable}.js`)
    .replace('$GODOT_CONFIG', JSON.stringify(config));
  await page.route('**/loader-test*', route => route.fulfill({ contentType: 'text/html', body: shell }));
}

async function progressShell(page, engineScript = `window.Engine = class {
  static getMissingFeatures() { return []; }
  static load() { return Promise.resolve(); }
  startGame({ onProgress }) { window.reportDownload = onProgress; return Promise.resolve(); }
};`) {
  await useMaintainedShell(page);
  await page.route(/\/engine-[a-f0-9]{16}\.js$/, route => route.fulfill({
    contentType: 'application/javascript',
    body: engineScript
  }));
  await page.goto('/loader-test');
}

test('launch cover displays the 3D Storybook showcase, clean progress readout, and fits all viewports', async ({ page }, testInfo) => {
  await progressShell(page);
  await expect(page.locator('#loading-showcase')).toBeVisible();
  await expect(page.locator('#loading-showcase img.diorama-piece')).toHaveCount(7);
  await expect(page.locator('#loading-title')).toHaveText("Pip's world");
  await expect(page.locator('#enter-game')).toBeDisabled();
  await page.evaluate(() => window.reportDownload(50, 100));
  await expect(page.locator('#loading-percent')).toHaveText(/\d+%/);
  for (const viewport of [{ width: 1366, height: 768 }, { width: 390, height: 844 }, { width: 320, height: 568 }, { width: 844, height: 390 }, { width: 320, height: 320 }]) {
    await page.setViewportSize(viewport);
    for (const selector of ['#loading-showcase', '#progress', '#enter-game']) {
      const box = await page.locator(selector).boundingBox();
      expect(box.x, selector).toBeGreaterThanOrEqual(0);
      expect(box.y, selector).toBeGreaterThanOrEqual(0);
      expect(box.x + box.width, selector).toBeLessThanOrEqual(viewport.width + 1);
      expect(box.y + box.height, selector).toBeLessThanOrEqual(viewport.height + 1);
    }
    expect(await page.locator('#status').evaluate(element => element.scrollHeight <= element.clientHeight + 1)).toBe(true);
    await page.screenshot({ path: testInfo.outputPath(`launch-cover-${viewport.width}x${viewport.height}.png`), scale: 'css' });
  }
});

for (const reduced of [true, false]) test(`loading uses system motion ${reduced} despite a legacy saved override`, async ({ page }) => {
  await page.emulateMedia({ reducedMotion: reduced ? 'reduce' : 'no-preference' });
  await page.addInitScript(value => localStorage.setItem('pipAndWords.presentation.v1',
    JSON.stringify({ muted: true, reduced_motion: !value })), reduced);
  await progressShell(page);
  await expect(page.locator('html')).toHaveAttribute('data-reduced-motion', String(reduced));
  await page.emulateMedia({ reducedMotion: reduced ? 'no-preference' : 'reduce' });
  await expect(page.locator('html')).toHaveAttribute('data-reduced-motion', String(!reduced));
});

test('runtime initialization waits until the staged 98 percent has been painted', async ({ page }) => {
  await page.clock.install();
  await page.clock.pauseAt(new Date());
  await progressShell(page, `window.Engine = class {
    static getMissingFeatures() { return []; }
    static load() { return Promise.resolve(); }
    startGame({ onProgress }) { onProgress(1, 1); return this.start(); }
    start() {
      window.runtimeStartedAt = document.getElementById('loading-percent').textContent;
      window.wordBuddiesHost.ready();
      return Promise.resolve();
    }
  };`);
  expect(await page.evaluate(() => window.runtimeStartedAt)).toBeUndefined();
  await page.clock.runFor(1600);
  expect(await page.evaluate(() => window.runtimeStartedAt)).toBe('98%');
  await enterGame(page);
  await expect(page.locator('body')).toHaveAttribute('data-engine-ready', 'true');
});

test('late download totals cannot reset final runtime preparation', async ({ page }) => {
  await page.clock.install();
  await page.clock.pauseAt(new Date());
  await progressShell(page, `window.Engine = class {
    static getMissingFeatures() { return []; }
    static load() { return Promise.resolve(); }
    startGame({ onProgress }) {
      const starting = this.start();
      requestAnimationFrame(() => onProgress(1, 0));
      return starting;
    }
    start() { window.wordBuddiesHost.ready(); return Promise.resolve(); }
  };`);
  await page.clock.runFor(2000);
  await enterGame(page);
  await expect(page.locator('body')).toHaveAttribute('data-engine-ready', 'true', { timeout: 1000 });
});

for (const stage of ['features', 'constructor', 'load', 'start']) {
  test(`synchronous engine ${stage} failure leaves an actionable retry`, async ({ page }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    await progressShell(page, `window.Engine = class {
      static getMissingFeatures() { ${stage === 'features' ? "throw new Error('Feature check failed.');" : 'return [];'} }
      constructor() { ${stage === 'constructor' ? "throw new Error('Engine setup failed.');" : ''} }
      static load() { ${stage === 'load' ? "throw new Error('Download setup failed.');" : 'return Promise.resolve();'} }
      startGame() { ${stage === 'start' ? "throw new Error('Game setup failed.');" : 'return Promise.resolve();'} }
    };`);
    await expect(page.locator('#message')).toContainText('The game could not start.', { timeout: 3000 });
    await expect(page.locator('#retry')).toBeFocused();
    await expect(page.locator('#loading-showcase')).toBeHidden();
    await expect(page.locator('#canvas')).toHaveAttribute('inert');
    expect(errors).toEqual([]);
    if (stage === 'constructor') await page.screenshot({ path: testInfo.outputPath('startup-failure-retry.png'), scale: 'css' });
  });
}

test('an empty startup rejection still gives a clear failure and preserves its first cause', async ({ page }) => {
  await progressShell(page, `window.Engine = class {
    static getMissingFeatures() { return []; }
    static load() { return Promise.reject(null); }
    startGame() { return Promise.resolve(); }
  };`);
  await expect(page.locator('#message')).toContainText('The game could not start.', { timeout: 3000 });
  await expect(page.locator('#retry')).toBeFocused();
  const first = await page.locator('#message').textContent();
  await page.evaluate(() => window.wordBuddiesHost.fail('A later shutdown message.'));
  await expect(page.locator('#message')).toHaveText(first);
  await page.evaluate(() => window.wordBuddiesHost.ready());
  await expect(page.locator('#status')).toBeVisible();
});

test('a slow download keeps waiting cleanly without premature retry or overflow', async ({ page }) => {
  await page.clock.install();
  await page.clock.pauseAt(new Date());
  await progressShell(page, `window.Engine = class {
    static getMissingFeatures() { return []; }
    static load() { return new Promise(() => {}); }
    startGame() { return new Promise(() => {}); }
  };`);
  await page.setViewportSize({ width: 320, height: 320 });
  await page.clock.runFor(17000);
  await expect(page.locator('#retry')).toBeHidden();
  await expect(page.locator('#loading-note')).toContainText('Still loading');
  expect(await page.locator('#status').evaluate(el => el.scrollHeight <= el.clientHeight + 1)).toBe(true);
});

for (const input of ['touch', 'keyboard', 'mouse']) test(`ready launch screen waits for deliberate ${input} entry`, async ({ page }) => {
  await page.clock.install();
  await page.clock.pauseAt(new Date());
  await progressShell(page);
  const button = page.locator('#enter-game');
  await expect(button).toBeDisabled();
  await button.dispatchEvent('click');
  await expect(page.locator('#status')).toBeVisible();
  await page.evaluate(() => {
    window.reveals = 0;
    wordBuddiesHost.ready(() => { window.reveals++; });
    wordBuddiesHost.ready(() => { throw new Error('Duplicate readiness replaced the callback'); });
  });
  await page.clock.runFor(2000);
  await expect(button).toBeEnabled();
  await expect(page.locator('#status')).toHaveAttribute('data-state', 'ready');
  await expect(page.locator('#loading-percent')).toHaveText('100%');
  await expect(page.locator('#canvas')).toHaveAttribute('inert');
  expect(await page.evaluate(() => window.reveals)).toBe(0);
  if (input === 'touch') {
    await button.tap();
  } else if (input === 'keyboard') {
    await button.focus();
    await page.keyboard.press('Enter');
  } else {
    await button.click();
  }
  await expect(page.locator('#status')).toBeHidden();
  await expect(page.locator('#canvas')).toBeFocused();
  await expect(page.locator('#canvas')).not.toHaveAttribute('inert');
  await page.evaluate(() => { document.getElementById('enter-game').dispatchEvent(new Event('click')); wordBuddiesHost.ready(); });
  expect(await page.evaluate(() => window.reveals)).toBe(1);
});

test('a controller Start held before readiness cannot enter on release', async ({ page }) => {
  await installGamepad(page, { connected: true, heldButtons: [9] });
  await progressShell(page);
  await page.evaluate(() => wordBuddiesHost.ready());
  await expect(page.locator('#enter-game')).toBeEnabled();
  await page.evaluate(() => gamepadFixture.button(9, false));
  await page.waitForTimeout(120);
  await expect(page.locator('#status')).toBeVisible();
  await pressGamepad(page, 9);
  await expect(page.locator('#status')).toBeHidden();
});

test('an engine failure while waiting for entry removes entry and keeps Retry actionable', async ({ page }) => {
  await progressShell(page);
  await page.evaluate(() => { window.reveals = 0; wordBuddiesHost.ready(() => { window.reveals++; }); });
  await expect(page.locator('#enter-game')).toBeEnabled();
  await page.evaluate(() => window.dispatchEvent(new PromiseRejectionEvent('unhandledrejection', {
    promise: Promise.resolve(), reason: new WebAssembly.RuntimeError('Runtime stopped while waiting')
  })));
  await expect(page.locator('#message')).toContainText('Runtime stopped while waiting');
  await expect(page.locator('#enter-game')).toBeHidden();
  await expect(page.locator('#retry')).toBeFocused();
  await expect(page.locator('#canvas')).toHaveAttribute('inert');
  await page.evaluate(() => document.getElementById('enter-game').dispatchEvent(new Event('click')));
  expect(await page.evaluate(() => window.reveals)).toBe(0);
});

test('a reveal callback error shows retry instead of leaving the completed loader stuck', async ({ page }) => {
  await page.clock.install();
  await page.clock.pauseAt(new Date());
  await progressShell(page);
  await page.evaluate(() => window.wordBuddiesHost.ready(() => { throw new Error('Game resume failed.'); }));
  await page.clock.runFor(2000);
  await enterGame(page);
  await expect(page.locator('#message')).toContainText('Game resume failed.');
  await expect(page.locator('#status')).toBeVisible();
  await expect(page.locator('#canvas')).toHaveAttribute('inert');
  await expect(page.locator('#retry')).toBeVisible();
});

test('dark theme launch cover meets accessible contrast and handles network abort cleanly', async ({ page }) => {
  await useMaintainedShell(page);
  let release;
  const held = new Promise(resolve => { release = resolve; });
  await page.route('**/*.pck.br', async route => {
    await held;
    await route.abort();
  });
  try {
    await page.goto('/loader-test?scoutTheme=dark');
    await expect(page.locator('html')).toHaveAttribute('data-theme', 'dark');
    for (const selector of ['#loading-title', '#message']) {
      const contrast = await page.locator(selector).evaluate((element, sel) => {
        function luminance(color) {
          const channels = color.match(/[\d.]+/g).slice(0, 3).map(value => {
            const channel = Number(value) / 255;
            return channel <= 0.04045 ? channel / 12.92 : ((channel + 0.055) / 1.055) ** 2.4;
          });
          return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722;
        }
        const text = luminance(getComputedStyle(element).color);
        const bgSource = sel === '#message' ? element.closest('.loading-download') : document.getElementById('status');
        const background = luminance(getComputedStyle(bgSource).backgroundColor);
        return (Math.max(text, background) + 0.05) / (Math.min(text, background) + 0.05);
      }, selector);
      expect(contrast, selector).toBeGreaterThanOrEqual(4.5);
    }
  } finally {
    release();
  }
  await expect(page.locator('#message')).toContainText('The game could not start.', { timeout: 15000 });
  await expect(page.locator('#retry')).toBeVisible();
  await expect(page.locator('#loading-showcase')).toBeHidden();
});
