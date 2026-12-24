const fs = require('node:fs');
const path = require('node:path');
const { runGodot } = require('./run-godot.cjs');
const { prepare, inlineShellAssets } = require('./prepare-godot.cjs');
const { packageWebExport } = require('./package-web.cjs');
const { snapshotInputs, invalidateBuildReceipt, writeBuildReceipt } = require('./web-build-receipt.cjs');

const root = path.resolve(__dirname, '..');
invalidateBuildReceipt(root);
const webTemplates = require('./check-web-templates.cjs').checkWebTemplates({ rootDir: root });
console.log(`Verified Web export templates for Godot ${webTemplates.version}.`);
prepare();
runGodot(['--headless', '--path', root, '--import']);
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
fs.writeFileSync(htmlPath, inlineShellAssets(fs.readFileSync(htmlPath, 'utf8')));
const downloadBytes = packageWebExport(output);
fs.copyFileSync(path.join(root, 'web', 'staticwebapp.config.json'), path.join(output, 'staticwebapp.config.json'));
writeBuildReceipt(root, inputs);
console.log(`Sanctum of Runes Web game exported to build\\web (${(downloadBytes / 1000000).toFixed(2)} MB total Brotli startup).`);
