const fs = require('node:fs');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { brotliCompressSync, brotliDecompressSync, constants } = require('node:zlib');
const { patchWebEngine } = require('./patch-web-engine.cjs');

function compressWebAsset(bytes, candidates = [], { compressionQuality = 11 } = {}) {
  if (!Number.isInteger(compressionQuality) || compressionQuality < 0 || compressionQuality > 11) {
    throw new Error('Brotli compression quality must be an integer from 0 through 11.');
  }
  for (const filename of candidates) {
    try {
      const compressed = fs.readFileSync(filename);
      const decoded = brotliDecompressSync(compressed, { maxOutputLength: bytes.length + 1, info: true });
      if (decoded.buffer.equals(bytes) && decoded.engine.bytesWritten === compressed.length) return compressed;
    } catch (error) {
      if (error.code === 'EACCES' || error.code === 'EPERM') throw error;
    }
  }
  return brotliCompressSync(bytes, { params: { [constants.BROTLI_PARAM_QUALITY]: compressionQuality } });
}

function packageWebExport(directory, { compressionQuality = 11 } = {}) {
  if (!Number.isInteger(compressionQuality) || compressionQuality < 0 || compressionQuality > 11) {
    throw new Error('Brotli compression quality must be an integer from 0 through 11.');
  }
  const page = path.join(directory, 'index.html');
  const html = fs.readFileSync(page, 'utf8');
  const match = html.match(/const config = (\{[^\r\n]*\});/);
  if (!match || !html.includes('src="index.js"')) {
    throw new Error('Expected a freshly exported index.html with its Godot engine configuration.');
  }
  const config = JSON.parse(match[1]);
  const suffixes = ['js', 'wasm', 'audio.worklet.js', 'audio.position.worklet.js'];
  const engine = suffixes.map(suffix => ({
    suffix,
    bytes: fs.readFileSync(path.join(directory, `index.${suffix}`))
  }));
  const script = engine.find(file => file.suffix === 'js');
  script.bytes = Buffer.from(patchWebEngine(script.bytes.toString('utf8')));
  const digest = createHash('sha256');
  for (const file of engine) digest.update(file.suffix).update(file.bytes);
  const executable = `engine-${digest.digest('hex').slice(0, 16)}`;
  const pack = fs.readFileSync(path.join(directory, 'index.pck'));
  const mainPack = `game-${createHash('sha256').update(pack).digest('hex').slice(0, 16)}.pck.br`;
  const files = [
    ...engine.map(file => ({ name: `${executable}.${file.suffix}`, bytes: file.bytes })),
    { name: mainPack, bytes: pack, compressedOnly: true }
  ];

  const retained = new Set();
  const cachedSidecars = fs.readdirSync(directory)
    .filter(name => /^(?:engine|game)-[a-f0-9]{16}\..+\.br$/.test(name));
  let downloadBytes = 0;

  for (const file of files) {
    const compressedName = file.compressedOnly ? file.name : `${file.name}.br`;
    const suffix = compressedName.slice(compressedName.indexOf('.'));
    const candidates = cachedSidecars
      .filter(name => name.endsWith(suffix))
      .sort((first, second) => Number(second === compressedName) - Number(first === compressedName))
      .map(name => path.join(directory, name));
    const compressed = compressWebAsset(file.bytes, candidates, { compressionQuality });
    if (!file.compressedOnly) {
      fs.writeFileSync(path.join(directory, file.name), file.bytes);
      retained.add(file.name);
    }
    fs.writeFileSync(path.join(directory, compressedName), compressed);
    retained.add(compressedName);
    downloadBytes += compressed.length;
  }

  config.executable = executable;
  config.mainPack = mainPack;
  config.fileSizes = {
    [`${executable}.wasm`]: engine.find(file => file.suffix === 'wasm').bytes.length,
    [mainPack]: pack.length
  };
  fs.writeFileSync(page, html
    .replace(match[0], `const config = ${JSON.stringify(config)};`)
    .replace('src="index.js"', `src="${executable}.js"`));

  const originals = new Set([...suffixes, 'pck'].flatMap(suffix => [`index.${suffix}`, `index.${suffix}.br`]));
  for (const file of fs.readdirSync(directory, { withFileTypes: true })) {
    if (file.isFile() && (originals.has(file.name) ||
        (/^(?:engine|game)-[a-f0-9]{16}\./.test(file.name) && !retained.has(file.name)))) {
      fs.unlinkSync(path.join(directory, file.name));
    }
  }
  return downloadBytes;
}

module.exports = { packageWebExport, compressWebAsset };
