import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/engine_components.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/component.dart';
import 'package:pob2_ui/l10n/generated/app_localizations.dart';
import 'package:pob2_ui/ui/library_view.dart';
import 'package:pob2_ui/ui/shell_bloc.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';

import 'support/temporary_directory.dart';

void main() {
  testWidgets('Кнопки MCP в библиотеке открывают нужный вариант копирования', (
    tester,
  ) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('pob2-editor-dialog-'),
    ))!;
    addTearDown(() => removeTemporaryDirectory(root));
    final components = EngineComponents(store: InstallationStore(root))
      ..active = {
        Component.pob: Installation(
          tag: 'test',
          commit: 'test',
          directory: root.path,
        ),
      };
    final model = WorkshopCubit(components, WorkbenchClient());
    addTearDown(model.close);
    final shell = ShellBloc();
    addTearDown(shell.close);
    final messenger = tester.binding.defaultBinaryMessenger;
    final copied = <String>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.binding.setSurfaceSize(const Size(920, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final locale = ValueNotifier(const Locale('ru'));
    addTearDown(locale.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: locale,
        builder: (context, language, child) => MaterialApp(
          locale: language,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
        child: Scaffold(
          body: LibraryView(model: model, shell: shell),
        ),
      ),
    );
    final settings = find.byKey(const Key('mcp-editor-settings'));
    final editorSettings = find.byKey(const Key('mcp-editor-ui-settings'));
    expect(find.text('Правки через MCP UI и Editor'), findsOneWidget);
    expect(tester.getCenter(settings).dy, tester.getCenter(editorSettings).dy);
    expect(
      tester.getCenter(settings).dx,
      lessThan(tester.getCenter(editorSettings).dx),
    );
    await tester.tap(settings);
    await tester.binding.setSurfaceSize(const Size(360, 600));
    await tester.pumpAndSettle();
    final commandButton = find.text(
      'Скопировать команду для подключения к MCP',
    );
    final editorButton = find.text(
      'Скопировать команду для подключения к MCP UI и Editor',
    );
    expect(commandButton, findsNothing);
    expect(editorButton, findsNothing);

    await tester.runAsync(model.mcpEditor.enable);
    await tester.pumpAndSettle();
    final command = model.mcpEditor.state.command;
    expect(command, startsWith('codex mcp add pob2-editor -- '));
    expect(
      tester.getCenter(commandButton).dy,
      lessThan(tester.getCenter(editorButton).dy),
    );
    await _tapVisible(tester, commandButton);
    await _tapVisible(tester, editorButton);

    locale.value = const Locale('en');
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Copy the command to connect to MCP'));
    await _tapVisible(
      tester,
      find.text('Copy the command to connect to MCP UI and Editor'),
    );

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, editorSettings);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(AlertDialog, 'Edit via MCP UI and Editor'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const Key('mcp-editor-permission')),
          )
          .value,
      isTrue,
    );
    expect(find.text('Copy the command to connect to MCP'), findsNothing);
    await _tapVisible(
      tester,
      find.text('Copy the command to connect to MCP UI and Editor'),
    );

    expect(copied, [
      command,
      '$command\n\nПри проверке сборок сначала используй `pob_editor_ui` через `pob2-editor`.',
      command,
      '$command\n\nWhen checking builds, use `pob_editor_ui` via `pob2-editor` first.',
      '$command\n\nWhen checking builds, use `pob_editor_ui` via `pob2-editor` first.',
    ]);
  });
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
}
