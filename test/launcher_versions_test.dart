import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pob2_ui/data/launcher_versions.dart';

import 'support/temporary_directory.dart';

void main() {
  late Directory root;
  late LauncherVersions versions;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('pob2-launcher-');
    versions = LauncherVersions(root);
  });
  tearDown(() => removeTemporaryDirectory(root));

  Future<void> install(String version) async {
    final file = versions.executable(version);
    await file.parent.create(recursive: true);
    await file.writeAsString('установленный исполняемый файл');
  }

  test('Стабильный выпуск старше кандидатов той же версии', () async {
    const expected = ['2.0.0', '2.0.0-rc.10', '2.0.0-rc.2', '2.0.0-dev.3'];
    for (final version in [
      ...expected,
      '1.0.10',
      '2.0.0-rc.02',
      '2.0.0-rc.0',
    ]) {
      await install(version);
    }
    expect(
      await versions.candidates(active: '1.0.10', pending: '../2.0.0'),
      expected,
    );
  });

  test('Новая установленная версия выбирается без pending-version', () async {
    await install('2.9.9');
    await install('2.10.3');
    expect(await versions.candidates(active: '2.9.9'), ['2.10.3', '2.9.9']);
  });

  test('Устаревший pending-version не понижает установленную версию', () async {
    await install('2.10.3');
    await install('2.11.0');
    expect(await versions.candidates(active: '2.10.3', pending: '2.9.0'), [
      '2.11.0',
      '2.10.3',
      '2.9.0',
    ]);
  });

  test(
    'При обновлении с 2.x сохраняется предыдущая версия для отката',
    () async {
      await install('2.13.0');
      await install('3.0.0');
      await install('3.0.0-rc.1');
      expect(await versions.candidates(active: '2.13.0', pending: '3.0.0'), [
        '3.0.0',
        '3.0.0-rc.1',
        '2.13.0',
      ]);
      expect(isInstalledVersion('../3.0.0'), isFalse);
      expect(isInstalledVersion('3.00.0'), isFalse);
    },
  );

  test('Переход с 3.x на стабильную четвёртую версию', () async {
    await install('3.9.0');
    await install('4.0.0');
    expect(await versions.candidates(active: '3.9.0', pending: '4.0.0'), [
      '4.0.0',
      '3.9.0',
    ]);
  });

  test('Загрузчик видит 5.x и сохраняет возможность отката на 4.x', () async {
    await install('4.7.0');
    await install('5.0.0');
    expect(await versions.candidates(active: '4.7.0', pending: '5.0.0'), [
      '5.0.0',
      '4.7.0',
    ]);
    expect(isInstalledVersion('5.0.0-rc.1'), isTrue);
    expect(isInstalledVersion('5.00.0'), isFalse);
    expect(isInstalledVersion('8.0.0'), isFalse);
    expect(isInstalledVersion('7.0.0'), isTrue);
  });

  test('Версия 6.0.0 запускается с возможностью возврата на 5.9.0', () async {
    await install('5.9.0');
    await install('6.0.0');
    expect(await versions.candidates(active: '5.9.0', pending: '6.0.0'), [
      '6.0.0',
      '5.9.0',
    ]);
    expect(isInstalledVersion('6.0.0-rc.1'), isTrue);
    expect(isInstalledVersion('6.00.0'), isFalse);
  });

  test('Версии находятся и при отсутствии обоих маркеров', () async {
    await install('2.9.0');
    await install('2.10.3');
    expect(await versions.candidates(), ['2.10.3', '2.9.0']);
  });

  test('Незавершённые каталоги и нестабильные номера исключаются', () async {
    for (final version in ['2.10.3', 'v2.12.0', '2.12.0-beta', '2.12.0+1']) {
      await install(version);
    }
    await Directory(p.join(root.path, 'versions', '2.11.0')).create();
    expect(await versions.candidates(), ['2.10.3']);
  });

  test('Неудачная версия исключается и после нового запуска', () async {
    await install('2.10.3');
    await install('2.11.0');
    await versions.reject('2.11.0');
    expect(await LauncherVersions(root).candidates(active: '2.10.3'), [
      '2.10.3',
    ]);
  });

  test(
    'Явная повторная установка разрешает проверку отклонённой версии',
    () async {
      await install('2.10.3');
      await install('2.11.0');
      await versions.reject('2.11.0');
      expect(await versions.candidates(active: '2.10.3', pending: '2.11.0'), [
        '2.11.0',
        '2.10.3',
      ]);
      await versions.allow('2.11.0');
      expect(await versions.candidates(), ['2.11.0', '2.10.3']);
    },
  );

  test(
    'Отсутствующий явный кандидат сохраняется для проверки и отката',
    () async {
      await install('2.10.3');
      expect(await versions.candidates(active: '2.10.3', pending: '2.11.0'), [
        '2.11.0',
        '2.10.3',
      ]);
    },
  );

  test('Повреждённый индекс отказов не закрывает рабочую установку', () async {
    await install('2.10.3');
    await File(p.join(root.path, 'rejected-versions.json')).writeAsString('{');
    expect(await versions.candidates(), ['2.10.3']);
  });
}
