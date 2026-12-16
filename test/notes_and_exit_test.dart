import 'dart:io';
import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/build_library.dart';

import 'support/legacy/component_repository.dart';

import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/data/pob_window_repository.dart';
import 'package:pob2_ui/data/session_repository.dart';
import 'package:pob2_ui/domain/library_entry.dart';
import 'package:pob2_ui/ui/build_notes_dialog.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/exit_protection.dart';
import 'package:pob2_ui/ui/notes_cubit.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';

class MemoryText extends SessionRepository {
  MemoryText() : super(Directory('unused-notes-tests'));
  String text = 'План сборки';
  final draft = '<draft>Сохранённый XML</draft>';
  String? savedDraft;
  Completer<void>? saveGate;
  String? pending;
  bool failRead = false;
  bool failWrite = false;
  @override
  Future<String> readNotes(String id) async {
    if (failRead) throw const FileSystemException('Нет доступа');
    return pending ?? text;
  }

  @override
  Future<void> saveNotes(String id, String value) async {
    pending = value;
    await flushText();
  }

  @override
  Future<bool> exists() async => false;
  @override
  Future<String> readDraft() async => draft;
  @override
  Future<void> saveDraft(String xml) async {
    await saveGate?.future;
    await flushText();
    savedDraft = xml;
  }

  @override
  Future<void> flushText() async {
    if (failWrite) throw const FileSystemException('Нет места на диске');
    text = pending ?? text;
    pending = null;
  }
}

class OwnedWindows extends PobWindowRepository {
  int closeRequests = 0;
  bool refuseClose = false;

  @override
  Future<void> closeLaunchedWindows() async {
    closeRequests++;
    if (refuseClose) throw StateError('PoB ещё открыт');
  }
}

class LoadingComponents extends ComponentRepository {
  LoadingComponents(Directory root) : super(store: InstallationStore(root));
  final ready = Completer<void>();

  @override
  Future<void> load() => ready.future;
}

class EmptyLibrary extends BuildLibrary {
  EmptyLibrary(super.root);

  @override
  Future<LibraryState> load() async => LibraryState();
}

WorkshopCubit createModel(MemoryText session, {PobWindowRepository? windows}) =>
    WorkshopCubit(
      ComponentRepository(store: InstallationStore(session.root)),
      WorkbenchClient(),
      session: session,
      pobWindow: windows,
    );

Future<bool> nativeClose(WidgetTester tester) async {
  const codec = StandardMethodCodec();
  final response = Completer<bool>();
  tester.binding.channelBuffers.push(
    'pob2_ui/window',
    codec.encodeMethodCall(const MethodCall('requestClose')),
    (data) => response.complete(codec.decodeEnvelope(data!) as bool),
  );
  return response.future;
}

Future<void> _openNotes(WidgetTester tester, WorkshopCubit model) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: Spark.theme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showBuildNotes(context, model, 'a' * 32),
            child: const Text('Заметки'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Заметки'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Длинная заметка прокручивается в узком окне', (tester) async {
    tester.view.physicalSize = const Size(360, 590);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final session = MemoryText()
      ..text = '## План\n\n${'- Задача\n' * 40}\n**Итог**';
    final model = createModel(session);
    addTearDown(model.close);
    await _openNotes(tester, model);
    final preview = find.byKey(const Key('markdown-preview'));
    final height = tester.getSize(preview).height;
    await tester.drag(preview, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.getSize(preview).height, height);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
  });

  testWidgets('Заметка сохраняет Markdown и открывается с оформлением', (
    tester,
  ) async {
    const source = '## Акт 2\n\n- **Броня**\n- [x] Сапоги\n\n    +30 к силе\n';
    final session = MemoryText()..text = source;
    final model = createModel(session);
    addTearDown(model.close);
    await _openNotes(tester, model);
    final field = find.byKey(const Key('build-notes'));
    final dialog = find.byType(AlertDialog);
    final size = tester.getSize(dialog);
    expect(field, findsNothing);
    expect(find.text('Акт 2', findRichText: true), findsWidgets);
    await tester.tap(find.text('Markdown'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, source);
    expect(tester.getSize(dialog), size);
    const changed =
        '    +3 к уровню\n\n### Камни\n\n**Цепь молний**  \nСфера бурь';
    await tester.enterText(field, changed);
    await tester.pumpAndSettle();
    expect(field, findsOneWidget);
    await tester.tap(find.text('Предпросмотр'));
    await tester.pumpAndSettle();
    expect(find.text('Камни', findRichText: true), findsWidgets);
    expect(tester.getSize(dialog), size);
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(session.text, changed);
    expect(dialog, findsNothing);
  });

  test(
    'Ошибка чтения не разрешает затереть заметки; повтор загружает оригинал',
    () async {
      final session = MemoryText()..failRead = true;
      final notes = NotesCubit(session, 'a' * 32);
      addTearDown(notes.close);
      await notes.load();
      notes.edit('Потерянный текст');
      expect(notes.canEdit, isFalse);
      expect(session.text, 'План сборки');
      session.failRead = false;
      await notes.load();
      expect(notes.canEdit, isTrue);
      expect(notes.state.text, 'План сборки');
    },
  );

  testWidgets(
    'Ошибка записи удерживает диалог и текст; повтор сохраняет и закрывает',
    (tester) async {
      final session = MemoryText();
      final model = createModel(session);
      addTearDown(model.close);
      await _openNotes(tester, model);
      final field = find.byKey(const Key('build-notes'));
      expect(tester.widget<TextField>(field).controller!.text, 'План сборки');
      session.failWrite = true;
      await tester.enterText(field, 'Новый план');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Повторить сохранение'));
      await tester.pumpAndSettle();
      expect(field, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(field, findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, 'Новый план');
      expect(session.text, 'План сборки');
      session.failWrite = false;
      await tester.tap(find.text('Повторить сохранение'));
      await tester.pumpAndSettle();
      expect(field, findsNothing);
      expect(session.text, 'Новый план');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Закрытие при запуске ждёт чтения профиля и сохраняет загруженный XML',
    (tester) async {
      final session = MemoryText();
      final components = LoadingComponents(session.root);
      final model = WorkshopCubit(
        components,
        WorkbenchClient(),
        session: session,
        library: EmptyLibrary(session.root),
        pobWindow: OwnedWindows(),
      );
      addTearDown(model.close);
      final initialization = model.initialize();
      await tester.pumpWidget(
        ExitProtection(
          model: model,
          child: const MaterialApp(home: SizedBox()),
        ),
      );
      expect(model.state.busy, isTrue);
      bool? response;
      final closing = nativeClose(tester)
          .then((accepted) => response = accepted);
      await tester.pump();
      final responseBeforeLoad = response;
      final draftBeforeLoad = session.savedDraft;
      components.ready.complete();
      await initialization;
      expect(await closing, isTrue);
      expect(responseBeforeLoad, isNull);
      expect(draftBeforeLoad, isNull);
      expect(session.savedDraft, session.draft);
    },
  );

  test('Принятое завершение через MCP ждёт текущего сохранения', () async {
    final session = MemoryText();
    final windows = OwnedWindows();
    final model = createModel(session, windows: windows);
    addTearDown(model.close);
    await model.checkpoint();

    final gate = session.saveGate = Completer<void>();
    final saving = model.checkpoint();
    final closing = model.finishScheduledExit();
    expect(model.state.busy, isTrue);
    expect(windows.closeRequests, 0);
    gate.complete();
    await saving;
    await closing;
    expect(windows.closeRequests, 1);
  });

  testWidgets(
    'При выходе PoB закрывается после сохранения и согласия диалогов',
    (tester) async {
      final session = MemoryText()..failWrite = true;
      final windows = OwnedWindows();
      final model = createModel(session, windows: windows);
      addTearDown(model.close);
      await tester.pumpWidget(
        ExitProtection(
          model: model,
          child: const MaterialApp(home: SizedBox()),
        ),
      );
      expect(await nativeClose(tester), isFalse);
      expect(model.state.error, contains('Приложение остаётся открытым'));
      expect(windows.closeRequests, 0);
      session.failWrite = false;
      final dialog = AppLifecycleListener(
        onExitRequested: () async => AppExitResponse.cancel,
      );
      expect(await nativeClose(tester), isFalse);
      dialog.dispose();
      expect(windows.closeRequests, 0);
      windows.refuseClose = true;
      expect(await nativeClose(tester), isFalse);
      expect(model.state.error, 'PoB ещё открыт');
      windows.refuseClose = false;
      expect(await nativeClose(tester), isTrue);
      expect(windows.closeRequests, 2);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );
}
