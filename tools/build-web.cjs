const fs = require('node:fs');
const path = require('node:path');
const { runGodot } = require('./run-godot.cjs');
const { prepare, inlineMascot } = require('./prepare-godot.cjs');
const { packageWebExport, collectRequiredAudio } = require('./package-web.cjs');
const { snapshotInputs, invalidateBuildReceipt, writeBuildReceipt } = require('./web-build-receipt.cjs');
const { writeVocabularyPlan } = require('./vocabulary-packs.cjs');

const root = path.resolve(__dirname, '..');
invalidateBuildReceipt(root);
const webTemplates = require('./check-web-templates.cjs').checkWebTemplates({ rootDir: root });
console.log(`Verified Web export templates for Godot ${webTemplates.version}.`);
const growthMorphologyAudit = require('./validate-growth-morphology.cjs').auditGrowthMorphology({ rootDir: root });
if (!growthMorphologyAudit.ok) throw new Error('Growth morphology audit failed: ' + growthMorphologyAudit.errors.map(issue => issue.message).join('; '));
prepare();
require('./lv3-vocabulary-art.cjs').checkLv3Art(root);
require('./lv3-vocabulary-art.cjs').checkWordMotion(root);
require('./word-library-art.cjs').checkWordLibrary(root);
require('./word-library-motion.cjs').checkWordLibraryMotion(root);
require('./prepare-jelly-reward-art.cjs').checkJellyRewardArt(root);
require('./prepare-chest-milestone-art.cjs').checkChestMilestoneArt(root);
require('./prepare-coin-art.cjs').checkCoinArt(root);
require('./jelly-chest-icons.cjs').checkJellyChestIcons(root);
runGodot(['--headless', '--path', root, '--import']);
const vocabulary = writeVocabularyPlan(root);
console.log('Packing all age and shared vocabulary bundles.');
process.stdout.write(runGodot(['--headless', '--path', root, '--script',
  'res://tools/pack-vocabulary.gd', '--', vocabulary.manifest], { timeout: 1800000 }).stdout);
const audio = collectRequiredAudio(root);
const inputs = snapshotInputs(root);
runGodot(['--headless', '--path', root, '--export-release', 'Web', path.join(root, 'build', 'web', 'index.html')]);
for (const filename of ['index.html', 'index.js', 'index.wasm', 'index.pck']) {
  const output = path.join(root, 'build', 'web', filename);
  if (!fs.existsSync(output) || fs.statSync(output).size === 0) {
    throw new Error(`The Godot Web export did not produce ${filename}`);
  }
}
const output = path.join(root, 'build', 'web');
const htmlPath = path.join(output, 'index.html');
fs.writeFileSync(htmlPath, inlineMascot(fs.readFileSync(htmlPath, 'utf8')));
// The expanded phrase bank exceeds Windows' command-line limit as path pairs.
const audioManifest = path.join(root, 'build', 'required-web-audio.json');
fs.writeFileSync(audioManifest, JSON.stringify(audio.flatMap(file => [file.source, file.imported])));
// Native pack verification must finish before packaging removes the raw PCK.
const verification = runGodot([
  '--headless', '--path', output, '--main-pack', path.join(output, 'index.pck'),
  '--script', path.join(root, 'tests', 'godot', 'verify_web_pack.gd'), '--',
  '--audio-manifest', audioManifest,
  '--vocabulary-manifest', vocabulary.manifest
], { timeout: 1800000 });
process.stdout.write(verification.stdout);
const downloadBytes = packageWebExport(output, vocabulary.packs);
// Remove any stale professional-media folder from prior exports.
fs.rmSync(path.join(output, 'professional-media'), { recursive: true, force: true });
fs.copyFileSync(path.join(root, 'web', 'staticwebapp.config.json'), path.join(output, 'staticwebapp.config.json'));
fs.copyFileSync(path.join(root, 'web', 'map-credits.html'), path.join(output, 'map-credits.html'));
fs.copyFileSync(path.join(root, 'assets', 'fonts', 'OFL.txt'), path.join(output, 'nunito-license.txt'));
fs.copyFileSync(path.join(root, 'assets', 'fonts', 'OFL-Fredoka.txt'), path.join(output, 'fredoka-license.txt'));
writeBuildReceipt(root, inputs);
console.log(`Godot Web game exported to build\\web (${(downloadBytes / 1000000).toFixed(2)} MB core startup plus the selected age pack; ten on-demand vocabulary packs and ${audio.length} audio resources verified).`);
