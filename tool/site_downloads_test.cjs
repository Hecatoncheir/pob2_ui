const { test } = require('node:test');
const assert = require('node:assert/strict');
const { releaseDownloads } = require('../docs/scripts/downloads.js');
const release = require('../docs/data/release.json');
const { readFileSync } = require('node:fs');
const { resolve } = require('node:path');

const { renderDownloads } = require('./update_site_release.cjs');

test('После первой платформы остальные добавляются по мере готовности', () => {
  const page = readFileSync(resolve(__dirname, '../docs/index.html'), 'utf8');
  const files = { windows: 'windows-x64-setup.exe', macos: 'macos-arm64.dmg', linux: 'linux-x64.run' };
  let html = page;
  const assets = [];
  for (const [platform, suffix] of Object.entries(files)) {
    for (const ext of ['', '.sha256']) {
      const name = `pob2-ui-7.20.0-${suffix}${ext}`;
      assets.push({ name, browser_download_url: `https://github.com/Hecatoncheir/pob2_ui/releases/download/v7.20.0/${name}` });
    }
    const data = { tag_name: 'v7.20.0', html_url: 'https://github.com/Hecatoncheir/pob2_ui/releases/tag/v7.20.0', assets };
    const { downloads } = releaseDownloads(data);
    assert.equal(Object.keys(downloads).length, assets.length / 2);
    html = renderDownloads(html, downloads);
    for (const key of Object.keys(files)) {
      const expected = downloads[key] ? `href="${downloads[key]}"` : 'hidden';
      assert.ok(html.includes(`data-download="${key}" ${expected}`));
    }
    assert.throws(() => releaseDownloads({ ...data, assets: assets.slice(0, -1) }));
    assert.throws(() => releaseDownloads({ ...data, assets: assets.concat(assets[0]) }));
  }
});
test('Пустой, предварительный или подменённый выпуск не заменяет ссылки', () => {
  assert.throws(() => releaseDownloads({ ...release, assets: [] }));
  assert.throws(() => releaseDownloads({ ...release, prerelease: true }));
  assert.throws(() => releaseDownloads({ ...release, html_url: 'https://example.com' }));
  assert.throws(() => releaseDownloads({ ...release, assets: release.assets.map(asset => ({ ...asset, browser_download_url: 'javascript:alert(1)' })) }));
});
test('Без JavaScript главная предлагает версию и установщики из каталога выпусков', () => {
  const html = readFileSync(resolve(__dirname, '../docs/index.html'), 'utf8');
  const { version, url, downloads } = releaseDownloads(release);
  assert.ok(html.includes(`data-release-version href="${url}">${version} ↗</a>`));
  for (const [platform, link] of Object.entries(downloads)) {
    assert.ok(html.includes(`data-download="${platform}" href="${link}"`), platform);
  }
});
test('В галерее каждый снимок открывает оригинал с указанными размерами', () => {
  const gallery = readFileSync(resolve(__dirname, '../docs/gallery.html'), 'utf8');
  const cards = gallery.match(/\sdata-gallery(?=[\s>])/g) || [];
  const originals = [...gallery.matchAll(
    /<a target="_blank" rel="noopener" href="(assets\/(?:screenshots|acceptance)\/[^"]+\.png)" data-gallery[^>]*><img src="([^"]+)" width="(\d+)" height="(\d+)"/g,
  )];
  assert.ok(cards.length > 0);
  assert.equal(originals.length, cards.length);
  assert.equal(new Set(originals.map(([, path]) => path)).size, originals.length);
  for (const [, path, preview, width, height] of originals) {
    assert.equal(preview, path);
    const image = readFileSync(resolve(__dirname, '../docs', path));
    assert.equal(image.subarray(1, 4).toString(), 'PNG');
    assert.ok(image.length > 10000);
    assert.equal(image.readUInt32BE(16), Number(width));
    assert.equal(image.readUInt32BE(20), Number(height));
  }
});
