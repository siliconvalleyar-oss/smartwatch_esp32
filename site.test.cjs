const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {english, chooseLanguage} = require('./app.js');
const root = __dirname;

// Language default: Vietnamese only for Vietnamese time zones.
for (const zone of ['Asia/Ho_Chi_Minh', 'Asia/Saigon']) assert.equal(chooseLanguage(zone), 'vi');
for (const zone of ['Asia/Bangkok', 'Europe/London', 'America/New_York', 'UTC', '', undefined]) assert.equal(chooseLanguage(zone), 'en');
assert.equal(chooseLanguage('Asia/Saigon', 'en'), 'en');
assert.equal(chooseLanguage('UTC', 'vi'), 'vi');
assert.equal(chooseLanguage('Asia/Saigon', 'invalid'), 'vi');

const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
for (const [, key] of html.matchAll(/data-i18n(?:-aria)?="([^"]+)"/g)) assert.ok(english[key], `Missing English: ${key}`);
assert.equal((html.match(/download data-i18n="sourceDownload"/g) || []).length, 1);
assert.ok(!html.includes('id="source"'));
for (const asset of ['app.js?v=6.7.2', 'styles.css?v=6.7.2', 'manifest.json?v=6.7.2']) assert.ok(html.includes(asset), `Missing cache version: ${asset}`);
assert.ok(html.indexOf('class="source-download"') > html.indexOf('</esp-web-install-button>'));

const manifest = JSON.parse(fs.readFileSync(path.join(root, 'manifest.json'), 'utf8'));
assert.equal(manifest.version, '6.7.2');
assert.equal(manifest.builds.length, 1);
assert.equal(manifest.builds[0].chipFamily, 'ESP32-C6');
// ESP Web Tools' false value skips the prompt by erasing; true shows it unchecked.
assert.equal(manifest.new_install_prompt_erase, true);

const offsets = manifest.builds[0].parts.map(part => part.offset).sort((a, b) => a - b);
assert.deepEqual(offsets, [0x0, 0x8000, 0xe000, 0x10000], 'Part offsets must match the C6 partition table');

for (const part of manifest.builds[0].parts) {
  const file = path.join(root, part.path);
  const size = fs.statSync(file).size;
  const start = Math.floor(part.offset / 4096) * 4096;
  const end = Math.ceil((part.offset + size) / 4096) * 4096;
  // NVS occupies 0x9000-0xdfff; no part may be written over it.
  assert.ok(end <= 0x9000 || start >= 0xe000, `Touches NVS sectors: ${part.path}`);
  assert.ok(size > 1024, `Placeholder instead of firmware: ${part.path} (${size} bytes)`);
}

const app = fs.readFileSync(path.join(root, 'firmware/nwatch-esp32c6-stage6.7.2-app-only.bin'));
assert.equal(app[0], 0xe9, 'App image must start with the ESP image magic byte');
assert.equal(app.readUInt16LE(12), 0x000d, 'App image must be an ESP32-C6 image');
assert.ok(app.length < 0x1f0000, 'App image must fit app0');

const bootloader = fs.readFileSync(path.join(root, 'firmware/nwatch-esp32c6-stage6.7.2-bootloader.bin'));
assert.equal(bootloader[0], 0xe9, 'Bootloader must start with the ESP image magic byte');
assert.equal(bootloader.readUInt16LE(12), 0x000d, 'Bootloader must be an ESP32-C6 image');
assert.ok(bootloader.length <= 0x8000, 'Bootloader must fit below the partition table');

const ota = fs.readFileSync(path.join(root, 'firmware/nwatch-esp32c6-stage6.7.2-ota.bin'));
assert.equal(ota.length, 0x2000, 'OTA selector must cover the 8 KB otadata partition');
assert.ok(ota.every(byte => byte === 0xff), 'OTA selector must be blank so the bootloader picks app0');

for (const [, href] of html.matchAll(/href="(downloads\/[^"]+)"/g)) assert.ok(fs.existsSync(path.join(root, href)), `Missing download: ${href}`);
const source = fs.readFileSync(path.join(root, 'downloads/nwatch-esp32c6-stage6.7.2-source.zip'));
assert.equal(source.subarray(0, 2).toString(), 'PK', 'Source archive must be a real ZIP');

console.log('PASS: language zones/overrides, translation coverage, C6 manifest offsets, real firmware images, NVS-safe sectors, erase prompt, source archive');
