import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/client_catalog.dart';

void main() {
  test(
    'Неизвестный пакет не заменяет каталог и не меняет исходный файл',
    () async {
      final root = await Directory.systemTemp.createTemp('catalog-test-');
      addTearDown(() => root.delete(recursive: true));
      final catalog = ClientCatalog(root);
      final input = File.fromUri(root.uri.resolve('input.json'));
      await input.writeAsString('{}');
      await catalog.installed.writeAsString('original');
      await expectLater(catalog.install(input), throwsFormatException);
      expect(await input.readAsString(), '{}');
      expect(await catalog.installed.readAsString(), 'original');
      expect(await root.list().length, 2);
    },
  );
}
