const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { brotliCompressSync } = require('node:zlib');
const { snapshotInputs, invalidateBuildReceipt, writeBuildReceipt, verifyBuildReceipt } = require('../tools/web-build-receipt.cjs');

function fixture(t) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'web-build-receipt-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const write = (name, contents) => {
    const filename = path.join(root, name);
    fs.mkdirSync(path.dirname(filename), { recursive: true });
    fs.writeFileSync(filename, contents);
    return filename;
  };
  write('project.godot', 'config_version=5');
  write('scripts/sanctum/ui/sanctum_game.gd', 'extends Control');
  write('assets/sanctum/art/gems/gem_crimson.webp', 'gem bytes');
  write('web/shell.html', 'source shell');
  const pack = Buffer.from('A complete native Sanctum of Runes game pack');
  const mainPack = `game-${createHash('sha256').update(pack).digest('hex').slice(0, 16)}.pck.br`;
  const config = { executable: 'engine-0123456789abcdef', mainPack, fileSizes: { [mainPack]: pack.length } };
  write('build/web/index.html', `<script>const config = ${JSON.stringify(config)};</script>`);
  write('build/web/staticwebapp.config.json', '{}');
  for (const file of ['js', 'wasm', 'audio.worklet.js', 'audio.position.worklet.js']
    .map(suffix => `${config.executable}.${suffix}`)) {
    write(`build/web/${file}`, `compiled ${file}`);
    write(`build/web/${file}.br`, `compressed ${file}`);
  }
  write(`build/web/${mainPack}`, brotliCompressSync(pack));
  return {
    root, write, config, pack, receipt: path.join(root, 'build/web-build.json'),
    record: () => writeBuildReceipt(root, snapshotInputs(root))
  };
}

test('a successful receipt verifies exact source and output bytes without relying on timestamps', t => {
  const { root, write, record, receipt } = fixture(t);
  const recorded = record();
  assert.deepEqual(verifyBuildReceipt(root), recorded);
  assert.equal(recorded.output.some(file => file.path.includes('web-build.json')), false);
  write('build/review/notes.txt', 'unrelated artifact');
  fs.utimesSync(path.join(root, 'scripts/sanctum/ui/sanctum_game.gd'), new Date(0), new Date(0));
  assert.deepEqual(verifyBuildReceipt(root), JSON.parse(fs.readFileSync(receipt, 'utf8')));
});

test('edits to assets, new scripts, and deleted inputs invalidate an older export', t => {
  const { root, write, record } = fixture(t);
  record();
  write('assets/sanctum/art/gems/gem_crimson.webp', 'revised gem bytes');
  assert.throws(() => verifyBuildReceipt(root), /Stale Web build.*gem_crimson\.webp/);
  record();
  write('scripts/sanctum/ui/new_panel.gd', 'extends Control');
  assert.throws(() => verifyBuildReceipt(root), /Stale Web build.*new_panel\.gd/);
  record();
  fs.unlinkSync(path.join(root, 'scripts/sanctum/ui/sanctum_game.gd'));
  assert.throws(() => verifyBuildReceipt(root), /Stale Web build.*sanctum_game\.gd/);
});

test('changed or missing deployed files fail verification even when source inputs are unchanged', t => {
  const { root, write, config, record } = fixture(t);
  record();
  write('build/web/index.html', fs.readFileSync(path.join(root, 'build/web/index.html'), 'utf8') + '<!-- changed -->');
  assert.throws(() => verifyBuildReceipt(root), /export changed.*index\.html/);
  record();
  write('build/web/unexpected.js', 'unexpected upload');
  assert.throws(() => verifyBuildReceipt(root), /export changed.*unexpected\.js/);
  record();
  fs.unlinkSync(path.join(root, `build/web/${config.mainPack}`));
  assert.throws(() => verifyBuildReceipt(root), /Missing Web export file/);
});

test('the compressed pack is validated against its decoded byte length, hash, and clean Brotli stream', t => {
  const { root, write, config, pack, record } = fixture(t);
  const packPath = `build/web/${config.mainPack}`;
  write(packPath, brotliCompressSync(Buffer.alloc(pack.length, 1)));
  assert.throws(record, /decoded size and content hash/);
  write(packPath, Buffer.from([0xff, 0x22]));
  assert.throws(record, /complete Brotli stream/);
  const compressed = brotliCompressSync(pack);
  write(packPath, Buffer.concat([compressed, Buffer.from('extra bytes')]));
  assert.throws(record, /decoded size and content hash/);
  write(packPath, compressed);
  for (const name of [config.mainPack.slice(0, -3), 'index.pck', 'index.pck.br', 'game-0123456789abcdef.pck.br']) {
    const filename = write(`build/web/${name}`, pack);
    assert.throws(record, /duplicate Web game packs/);
    fs.unlinkSync(filename);
  }
  const receipt = record();
  assert.deepEqual(verifyBuildReceipt(root), receipt);
});

test('failed builds, concurrent edits, and malformed receipts fail closed', t => {
  const { root, write, receipt, record } = fixture(t);
  record();
  invalidateBuildReceipt(root);
  assert.equal(fs.existsSync(receipt), false);
  assert.throws(() => verifyBuildReceipt(root), /Missing successful Web build receipt/);
  const before = snapshotInputs(root);
  write('scripts/sanctum/ui/sanctum_game.gd', 'extends Node');
  assert.throws(() => writeBuildReceipt(root, before), /inputs changed during export.*sanctum_game\.gd/);
  write('build/web/index.html', '<script>const config = {"executable":"index"};</script>');
  assert.throws(() => writeBuildReceipt(root, snapshotInputs(root)), /not been packaged/);
  fs.writeFileSync(receipt, '{');
  assert.throws(() => verifyBuildReceipt(root), /Invalid Web build receipt/);
});
