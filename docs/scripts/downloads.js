// Одни и те же правила проверяют выпуск при публикации и при загрузке страницы.
function releaseDownloads(release) {
  const root = 'https://github.com/Hecatoncheir/pob2_ui/releases/';
  if (!/^v\d+\.\d+\.\d+$/.test(release.tag_name) || release.draft || release.prerelease) {
    throw new Error('Ожидался стабильный выпуск');
  }
  if (release.html_url !== `${root}tag/${release.tag_name}`) throw new Error('Неизвестный источник выпуска');
  const files = { windows: 'windows-x64-setup.exe', macos: 'macos-arm64.dmg', linux: 'linux-x64.run' };
  const downloads = {};
  for (const [platform, suffix] of Object.entries(files)) {
    const name = `pob2-ui-${release.tag_name.slice(1)}-${suffix}`;
    const matches = release.assets.filter(asset => asset.name === name);
    if (!matches.length) continue;
    if (matches.length !== 1) throw new Error(`Установщик повторяется: ${platform}`);
    const url = `${root}download/${release.tag_name}/${name}`;
    if (matches[0].browser_download_url !== url) throw new Error('Некорректная ссылка установщика');
    const sums = release.assets.filter(asset => asset.name === name + '.sha256');
    if (sums.length !== 1 || sums[0].browser_download_url !== url + '.sha256') {
      throw new Error('Нет контрольной суммы установщика');
    }
    downloads[platform] = url;
  }
  if (!Object.keys(downloads).length) throw new Error('Нет готовых установщиков');
  return { version: release.tag_name, url: release.html_url, downloads };
}

if (typeof module !== 'undefined') module.exports = { releaseDownloads };
if (typeof document !== 'undefined') {
  fetch('data/release.json').then(response => {
    if (!response.ok) throw new Error('Каталог недоступен');
    return response.json();
  }).then(releaseDownloads).then(release => {
    document.querySelectorAll('[data-download]').forEach(link => {
      const url = release.downloads[link.dataset.download];
      link.hidden = !url;
      if (url) link.href = url;
      else link.removeAttribute('href');
    });
    document.querySelectorAll('[data-release-version]').forEach(link => {
      link.textContent = `${release.version} ↗`;
      link.href = release.url;
    });
  }).catch(() => {
    // Ссылки последнего проверенного выпуска остаются доступны без JavaScript и сети API.
  });
}
