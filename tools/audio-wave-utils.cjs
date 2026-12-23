const fs = require('node:fs');
const path = require('node:path');
const { createHash } = require('node:crypto');

const RATE = 44100;

function statistics(samples) {
  let peak = 0, energy = 0;
  for (const sample of samples) {
    if (!Number.isFinite(sample)) throw new Error('Non-finite decoded sample.');
    peak = Math.max(peak, Math.abs(sample));
    energy += sample * sample;
  }
  return { peak, rms: Math.sqrt(energy / samples.length) };
}

function fade(samples, attackSeconds, releaseSeconds) {
  const attack = Math.round(attackSeconds * RATE);
  const release = Math.round(releaseSeconds * RATE);
  for (let index = 0; index < samples.length; index++) {
    const gain = Math.min(1, index / attack, (samples.length - 1 - index) / release);
    samples[index] *= Math.max(0, gain);
  }
  return samples;
}

function normalize(samples, targetRms, peakLimit) {
  const { peak, rms } = statistics(samples);
  if (rms < 0.0001) throw new Error('The selected source window is silent.');
  const gain = Math.min(targetRms / rms, peakLimit / peak);
  return Float64Array.from(samples, sample => sample * gain);
}

function wave(samples) {
  const bytes = Buffer.alloc(44 + samples.length * 2);
  bytes.write('RIFF', 0); bytes.writeUInt32LE(bytes.length - 8, 4); bytes.write('WAVEfmt ', 8);
  bytes.writeUInt32LE(16, 16); bytes.writeUInt16LE(1, 20); bytes.writeUInt16LE(1, 22);
  bytes.writeUInt32LE(RATE, 24); bytes.writeUInt32LE(RATE * 2, 28);
  bytes.writeUInt16LE(2, 32); bytes.writeUInt16LE(16, 34);
  bytes.write('data', 36); bytes.writeUInt32LE(samples.length * 2, 40);
  for (let index = 0; index < samples.length; index++) {
    bytes.writeInt16LE(Math.round(Math.max(-1, Math.min(1, samples[index])) * 32767), 44 + index * 2);
  }
  return bytes;
}

function importMetadata(destination, relative) {
  const imported = destination + '.import';
  const previous = fs.existsSync(imported) ? fs.readFileSync(imported, 'utf8') : '';
  const uid = previous.match(/^uid="[^"]+"$/m)?.[0];
  const resourcePath = `res://${relative}`;
  const sample = `res://.godot/imported/${path.basename(destination)}-${createHash('md5').update(resourcePath).digest('hex')}.sample`;
  const metadata = `[remap]\n\nimporter="wav"\ntype="AudioStreamWAV"\n${uid ? uid + '\n' : ''}path="${sample}"\n\n` +
    `[deps]\n\nsource_file="${resourcePath}"\ndest_files=["${sample}"]\n\n[params]\n\n` +
    'force/8_bit=false\nforce/mono=false\nforce/max_rate=false\nforce/max_rate_hz=44100\n' +
    'edit/trim=false\nedit/normalize=false\nedit/loop_mode=0\nedit/loop_begin=0\nedit/loop_end=-1\ncompress/mode=0\n';
  if (previous.replace(/\r\n/g, '\n') !== metadata) fs.writeFileSync(imported, metadata);
}

module.exports = { RATE, statistics, fade, normalize, wave, importMetadata };
