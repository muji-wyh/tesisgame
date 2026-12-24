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

function inlineShellAssets(html) {
  if (html.includes('$SANCTUM_COVER_URI')) {
    const bytes = fs.readFileSync(path.join(root, 'assets', 'sanctum', 'art', 'backdrops', 'cover_sanctum_keyart.webp'));
    html = html.replaceAll('$SANCTUM_COVER_URI', `data:image/webp;base64,${bytes.toString('base64')}`);
  }
  for (const [token, relPath] of [
    ['$INTERFACE_BODY_FONT_URI', 'assets/sanctum/fonts/SanctumSC-Body.ttf'],
    ['$INTERFACE_HEADING_FONT_URI', 'assets/sanctum/fonts/SanctumSC-Display.ttf']
  ]) {
    if (!html.includes(token)) continue;
    const font = ttfToWoff(fs.readFileSync(path.join(root, relPath)));
    html = html.replaceAll(token, `data:font/woff;base64,${font.toString('base64')}`);
  }
  return html;
}

module.exports = { prepare, inlineShellAssets, ttfToWoff };

if (require.main === module) prepare();
