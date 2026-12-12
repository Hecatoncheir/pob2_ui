import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';

import '../domain/native_plan.dart';
import 'atomic_text_file.dart';
import 'bundled_engine.dart';

class NativeEngine implements NativeCalculator {
  const NativeEngine({this.executable});
  final String? executable;

  @override
  Future<PlanJson> calculate(PlanJson plan, String search) async {
    final process = await Process.start(
      executable ?? defaultEngineExecutable(),
      ['native', '--file', '-', '--search', search],
    );
    try {
      final results = await Future.wait<Object?>([
        process.exitCode,
        process.stdout.transform(utf8.decoder).join(),
        process.stderr.transform(utf8.decoder).join(),
        _send(process.stdin, plan),
      ]).timeout(const Duration(seconds: 10));
      final code = results[0] as int;
      final message = (results[2] as String).trim();
      if (code != 0 && code != 4) {
        if (message.contains('неизвестная команда')) {
          throw const FormatException(
            'Для автономного расчёта нужен движок с командой native.',
          );
        }
        throw FormatException(message);
      }
      final result = jsonDecode(results[1] as String);
      if (result is! PlanJson ||
          result['status'] != (code == 4 ? 'partial' : 'complete')) {
        throw const FormatException(
          'Движок вернул неизвестный формат результата.',
        );
      }
      return result;
    } finally {
      process.kill();
    }
  }

  Future<void> _send(IOSink input, PlanJson plan) async {
    try {
      input.add(utf8.encode(jsonEncode(plan)));
    } finally {
      await input.close();
    }
  }
}

class NativePlanFiles {
  static const types = [
    XTypeGroup(
      label: 'JSON',
      extensions: ['json'],
      uniformTypeIdentifiers: ['public.json'],
    ),
  ];

  Future<PlanJson?> open() async {
    final file = await openFile(acceptedTypeGroups: types);
    if (file == null) return null;
    if (await file.length() > 1024 * 1024)
      throw const FormatException('Файл больше 1 МиБ');
    final plan = jsonDecode(await file.readAsString());
    if (plan is! PlanJson)
      throw const FormatException('Ожидался план в формате JSON');
    return plan;
  }

  Future<String?> save(PlanJson plan) async {
    final file = await getSaveLocation(
      suggestedName: '${plan["class"]}.json',
      acceptedTypeGroups: types,
    );
    if (file == null) return null;
    final text = const JsonEncoder.withIndent('  ').convert(plan);
    await AtomicTextFile().write(File(file.path), '$text\n');
    return file.path;
  }
}
