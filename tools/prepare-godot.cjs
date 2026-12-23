const fs = require('node:fs');
const path = require('node:path');
const { deflateSync } = require('node:zlib');

const root = path.resolve(__dirname, '..');

function ttfToWoff(buffer) {
  const sfntVersion = buffer.readUInt32BE(0);
  const numTables = buffer.readUInt16BE(4);
  const tables = [];
  for (let index = 0; index < numTables; index++) {
    const offset = 12 + index * 16;
    const tag = buffer.subarray(offset, offset + 4);
    const checkSum = buffer.readUInt32BE(offset + 4);
    const tableOffset = buffer.readUInt32BE(offset + 8);
    const length = buffer.readUInt32BE(offset + 12);
    const raw = buffer.subarray(tableOffset, tableOffset + length);
    const compressed = deflateSync(raw, { level: 9 });
    tables.push({ tag, checkSum, origLength: length, data: compressed.length < raw.length ? compressed : raw });
  }
  const headerSize = 44;
  const dirSize = numTables * 20;
  let dataOffset = headerSize + dirSize;
  const chunks = [];
  const directory = Buffer.alloc(dirSize);
  let totalSfntSize = 12 + numTables * 16;
  for (let index = 0; index < numTables; index++) {
    const table = tables[index];
    const pad = (4 - (table.data.length % 4)) % 4;
    const origPad = (4 - (table.origLength % 4)) % 4;
    totalSfntSize += table.origLength + origPad;
    table.tag.copy(directory, index * 20);
    directory.writeUInt32BE(dataOffset, index * 20 + 4);
    directory.writeUInt32BE(table.data.length, index * 20 + 8);
    directory.writeUInt32BE(table.origLength, index * 20 + 12);
    directory.writeUInt32BE(table.checkSum, index * 20 + 16);
    chunks.push(table.data);
    if (pad) chunks.push(Buffer.alloc(pad));
    dataOffset += table.data.length + pad;
  }
  const header = Buffer.alloc(headerSize);
  header.write('wOFF', 0, 'ascii');
  header.writeUInt32BE(sfntVersion, 4);
  header.writeUInt32BE(dataOffset, 8);
  header.writeUInt16BE(numTables, 12);
  header.writeUInt16BE(0, 14);
  header.writeUInt32BE(totalSfntSize, 16);
  header.writeUInt16BE(1, 20);
  header.writeUInt16BE(0, 22);
  return Buffer.concat([header, directory, ...chunks]);
}

function prepare() {
  const modules = path.join(root, 'node_modules');
  if (fs.existsSync(modules)) {
    fs.writeFileSync(path.join(modules, '.gdignore'), '');
  }
  fs.mkdirSync(path.join(root, 'build', 'web'), { recursive: true });
  fs.writeFileSync(path.join(root, 'build', '.gdignore'), '');
}

function inlineMascot(html) {
  if (html.includes('$VOCABULARY_LOADER_JS')) {
    const loader = fs.readFileSync(path.join(root, 'web', 'vocabulary-loader.js'), 'utf8');
    html = html.replaceAll('$VOCABULARY_LOADER_JS', () => loader.replaceAll('</script', '<\\/script'));
  }
  if (html.includes('$PIP_MASCOT_URI')) {
    const svg = fs.readFileSync(path.join(root, 'assets', 'images', 'mascots', 'storybook', 'pip.svg'));
    html = html.replaceAll('$PIP_MASCOT_URI', `data:image/svg+xml;base64,${svg.toString('base64')}`);
  }
  if (html.includes('$UI_CLICK_URI')) {
    const { bytes } = require('./ui-click-audio.cjs').readUiClickAudio(root);
    html = html.replaceAll('$UI_CLICK_URI', `data:audio/wav;base64,${bytes.toString('base64')}`);
  }
  if (html.includes('$SANCTUM_COVER_URI')) {
    const bytes = fs.readFileSync(path.join(root, 'assets', 'sanctum', 'art', 'backdrops', 'cover_sanctum_keyart.webp'));
    html = html.replaceAll('$SANCTUM_COVER_URI', `data:image/webp;base64,${bytes.toString('base64')}`);
  }
  for (const [token, relPath] of [
    ['$INTERFACE_BODY_FONT_URI', 'assets/sanctum/fonts/SanctumSC-Body.ttf'],
    ['$INTERFACE_HEADING_FONT_URI', 'assets/sanctum/fonts/SanctumSC-Display.ttf']
  ]) {
    if (!html.includes(token)) continue;
    const fontPath = fs.existsSync(path.join(root, relPath))
      ? path.join(root, relPath)
      : path.join(root, 'assets', 'fonts', token.includes('BODY') ? 'Nunito-600.ttf' : 'Nunito-800.ttf');
    const font = ttfToWoff(fs.readFileSync(fontPath));
    html = html.replaceAll(token, `data:font/woff;base64,${font.toString('base64')}`);
  }
  if (html.includes('$PIP_SOUNDS_JSON')) {
    const sounds = ['duck_double_01_bouncy.wav', 'duck_double_03_derpy.wav', 'duck_quack_innocent_deep_short_04.wav']
      .map(filename => `data:audio/wav;base64,${fs.readFileSync(path.join(root, 'assets', 'audio', 'pip', filename)).toString('base64')}`);
    html = html.replaceAll('$PIP_SOUNDS_JSON', JSON.stringify(sounds));
  }
  if (html.includes('$SANCTUM_COVER_URI')) {
    const bytes = fs.readFileSync(path.join(root, 'assets', 'sanctum', 'art', 'backdrops', 'cover_sanctum_keyart.webp'));
    html = html.replaceAll('$SANCTUM_COVER_URI', `data:image/webp;base64,${bytes.toString('base64')}`);
  }
  for (const [token, filename] of [
    ['$LAUNCH_COTTAGE_URI', 'cottage.webp'],
    ['$LAUNCH_CASTLE_URI', 'castle.webp'],
    ['$LAUNCH_CHEST_URI', 'chest.webp'],
    ['$LAUNCH_GEL_MINT_URI', 'gel-mint.webp'],
    ['$LAUNCH_GEL_CORAL_URI', 'gel-coral.webp'],
    ['$LAUNCH_GEL_LILAC_URI', 'gel-lilac.webp'],
    ['$LAUNCH_STAR_URI', 'star.webp']
  ]) {
    if (!html.includes(token)) continue;
    const bytes = fs.readFileSync(path.join(root, 'web', 'launch', filename));
    html = html.replaceAll(token, `data:image/webp;base64,${bytes.toString('base64')}`);
  }
  if (!html.includes('$PIP_WARDROBE_JSON') && !html.includes('$PIP_LOADING_ART')) return html;
  const partNames = ['body', 'head', 'left-wing', 'right-wing', 'left-foot', 'right-foot'];
  const directory = path.join(root, 'assets/images/mascots/storybook');
  const springParts = danceFrames(fs.readFileSync(path.join(directory, 'pip-spring-parts.svg'), 'utf8'));
  const outfits = {
    spring: { parts: Object.fromEntries(partNames.map((name, index) => [name, springParts[index]])) }
  };
  const loadingArt = ['left-foot', 'right-foot', 'body', 'head', 'left-wing', 'right-wing']
    .map(name => `<g id="loading-pip-${name}">${outfits.spring.parts[name]}</g>`).join('');
  html = html.replaceAll('$PIP_LOADING_ART', () => loadingArt);
  return html.replaceAll('$PIP_WARDROBE_JSON', JSON.stringify(outfits).replaceAll('<', '\\u003c'));
}

function danceFrames(svg) {
  const frames = [];
  let depth = 0, start = 0;
  // Each atlas frame is a direct child of its shared stroke group. Preserve
  // the inner head/body transforms, but remove the atlas column translation.
  for (const match of svg.matchAll(/<g\b[^>]*>|<\/g>/g)) {
    if (match[0] === '</g>') {
      if (depth === 2) frames.push(svg.slice(start, match.index));
      depth--;
    } else {
      depth++;
      if (depth === 2) start = match.index + match[0].length;
    }
  }
  if (depth !== 0 || frames.length !== 6) throw new Error('Pip dance atlas needs six balanced limb groups.');
  return frames;
}

module.exports = { prepare, inlineMascot, ttfToWoff };

if (require.main === module) prepare();
