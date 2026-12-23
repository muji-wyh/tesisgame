const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { AGES, vocabularyCatalog, importedEntries, writeVocabularyPlan } = require('../tools/vocabulary-packs.cjs');

const root = path.resolve(__dirname, '..');

test('each real age pack contains its exact words without cumulative downloads', () => {
  const catalog = vocabularyCatalog(root);
  const words = JSON.parse(fs.readFileSync(path.join(root, 'words.json')));
  assert.deepEqual(catalog, JSON.parse(fs.readFileSync(path.join(root, 'data/vocabulary-packs.json'))));
  assert.deepEqual(Object.keys(catalog.ages), AGES);
  for (const age of AGES) {
    const cohort = words.filter(word => word.min_age === Number(age));
    const expected = cohort.map(word => word.id).sort();
    assert.deepEqual(catalog.ages[age].word_ids, expected);
  }
  assert.equal(catalog.ages['3'].word_ids.length, 80);
  assert.ok(catalog.ages['12'].word_ids.length < words.length / 2,
    'Even the oldest age bundle must not turn into a cumulative download of every earlier picture');
});

function fixture(t) {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'age-vocabulary-packs-'));
  t.after(() => fs.rmSync(directory, { recursive: true, force: true }));
  const write = (name, text) => {
    const filename = path.join(directory, name);
    fs.mkdirSync(path.dirname(filename), { recursive: true });
    fs.writeFileSync(filename, text);
  };
  const words = AGES.map(age => ({ id: `item${age}`, min_age: Number(age),
    image: `assets/images/words/item${age}.svg`, audio: `assets/audio/voice/word-item${age}.wav` }));
  write('words.json', JSON.stringify(words));
  fs.mkdirSync(path.join(directory, 'data'));
  const sources = words.flatMap(word => [word.audio,
    `assets/images/word-library/${word.id}.webp`, `assets/images/word-motion/${word.id}.webp`]);
  for (const source of sources) {
    const extension = source.endsWith('.webp') ? 'ctex' : 'sample';
    const imported = `.godot/imported/${path.basename(source)}-${createHash('md5').update(source).digest('hex')}.${extension}`;
    write(`${source}.import`, `[remap]\npath="res://${imported}"\n`);
    write(imported, `imported bytes for ${source}`);
  }
  return { directory, words, write, sources };
}

test('pack plans preserve remaps and partition exact age consumers without shipping raw media or local filesystem paths', t => {
  const { directory, sources } = fixture(t);
  const plan = writeVocabularyPlan(directory);
  for (const [age, pack] of Object.entries(plan.packs)) {
    assert.equal(pack.entries.length, pack.sources.length * 2);
    assert.equal(new Set(pack.entries.map(entry => entry.path)).size, pack.entries.length);
    assert.ok(pack.file.startsWith(path.join(directory, 'build', 'vocabulary-packs')));
    assert.ok(pack.entries.every(entry => entry.path.startsWith('res://') && fs.existsSync(entry.source)));
    assert.ok(pack.entries.every(entry => entry.path.endsWith('.import') || entry.path.startsWith('res://.godot/imported/')));
    assert.equal(pack.sources.includes('res://assets/audio/voice/word-item12.wav'), age === '12');
    assert.deepEqual(pack.dependencies, []);
  }
  const runtime = fs.readFileSync(path.join(directory, 'data/vocabulary-packs.json'), 'utf8');
  assert.doesNotMatch(runtime, /source|file|build|[A-Z]:/);
  const first = fs.readFileSync(plan.manifest);
  writeVocabularyPlan(directory);
  assert.deepEqual(fs.readFileSync(plan.manifest), first, 'Identical inputs produce deterministic pack plans');
  assert.equal(Object.values(plan.packs).reduce((sum, pack) => sum + pack.sources.length, 0), sources.length,
    'Every source is stored once');
  const allPaths = Object.values(plan.packs).flatMap(pack => pack.entries.map(entry => entry.path));
  assert.equal(new Set(allPaths).size, allPaths.length, 'No imported media or remap is duplicated across bundles');
  for (const age of AGES) {
    const expected = sources.filter(source => Number(source.match(/item(\d+)/)[1]) === Number(age))
      .map(source => `res://${source}`).sort();
    assert.deepEqual(plan.packs[age].sources.slice().sort(), expected,
      `Age ${age} receives all and only its exact source membership`);
  }
});

test('invalid remaps and duplicate word IDs fail before publishing pack metadata', t => {
  const { directory, words, write } = fixture(t);
  const source = 'assets/images/word-library/item3.webp';
  for (const imported of ['.godot/imported/../outside.ctex', '.godot/imported/subdir/outside.ctex', 'assets/unrelated.ctex']) {
    write(`${source}.import`, `[remap]\npath="res://${imported}"\n`);
    assert.throws(() => importedEntries(directory, source), /Import.*before creating/);
  }
  assert.throws(() => importedEntries(directory, '../private.wav'), /Unexpected deferred/);
  write('words.json', JSON.stringify([...words, words[0]]));
  assert.throws(() => vocabularyCatalog(directory), /unique word IDs/);
});
