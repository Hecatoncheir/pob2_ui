const appVersion = String.fromEnvironment(
  'FLUTTER_BUILD_NAME',
  defaultValue: '0.0.0',
);
const appBuild = int.fromEnvironment('FLUTTER_BUILD_NUMBER');
const appName = 'PoB II';
const appId = 'dev.hecatoncheir.pob2Ui';
const appRepository = 'Hecatoncheir/pob2_ui';
const appReleasesUrl = 'https://github.com/$appRepository/releases';
