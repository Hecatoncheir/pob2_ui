import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/ggg_sign_in.dart';
import '../data/league_service.dart';
import 'core/dialog_close_button.dart';
import 'core/motion.dart';
import 'workshop_cubit.dart';

typedef CharacterReader = Future<LeagueJson> Function(String);
typedef _ImportState = ({bool busy, String? error, LeagueJson? preview});

Future<void> showCharacterImport(
  BuildContext context,
  WorkshopCubit model,
) async {
  final service = LeagueService(
    model.components.engineExecutable ?? model.engine.executable,
    model.components.store.root,
  );
  final xml = await sparkDialog<String>(
    context,
    CharacterImportDialog(
      (text) => service.run(
        ['character'],
        build: (name: 'GGG', read: () async => text),
      ),
      refresh: model.state.report == null
          ? null
          : (text) async {
              final xml = await model.exportXml();
              if (xml == null)
                throw const FormatException(
                  'Не удалось прочитать текущую сборку.',
                );
              return service.run(
                ['character', '--with-plan'],
                build: (
                  name: 'GGG',
                  read: () async =>
                      jsonEncode({'data': jsonDecode(text), 'build': xml}),
                ),
              );
            },
    ),
  );
  if (xml != null && !model.isClosed) await model.importXml(xml);
}

class _ImportCubit extends Cubit<_ImportState> {
  _ImportCubit() : super((busy: false, error: null, preview: null));
  void reset() => emit((busy: false, error: null, preview: null));

  Future<void> check(
    Future<String> Function() source,
    CharacterReader read,
  ) async {
    if (state.busy) return;
    emit((busy: true, error: null, preview: null));
    try {
      final text = await source();
      if (isClosed) return;
      if (utf8.encode(text).length > 1048576 || jsonDecode(text) is! Map) {
        throw const FormatException(
          'Нужен JSON персонажа GGG размером до 1 МиБ.',
        );
      }
      final data = await read(text);
      if (data['xml'] is! String ||
          data['skipped'] is! List ||
          data['issues'] is! List) {
        throw const FormatException('Движок вернул неполный отчёт.');
      }
      if (!isClosed) emit((busy: false, error: null, preview: data));
    } catch (error) {
      final message = switch (error) {
        FormatException(source: final String _) =>
          'Проверьте синтаксис JSON персонажа.',
        FormatException(:final message) => message,
        _ =>
          'Не удалось прочитать ответ движка. Проверьте комплект приложения.',
      };
      if (!isClosed) emit((busy: false, error: message, preview: null));
    }
  }
}

class CharacterImportDialog extends StatefulWidget {
  const CharacterImportDialog(this.read, {this.refresh, super.key});
  final CharacterReader? refresh;
  final CharacterReader read;
  @override
  State<CharacterImportDialog> createState() => _CharacterImportState();
}

class _CharacterImportState extends State<CharacterImportDialog> {
  final cubit = _ImportCubit();
  final clientId = TextEditingController(
    text: Platform.environment['POB2_GGG_CLIENT_ID'],
  );
  final redirect = TextEditingController(
    text:
        Platform.environment['POB2_GGG_REDIRECT_URI'] ??
        'http://127.0.0.1:8080/callback',
  );
  final name = TextEditingController();
  GggSignIn? login;
  bool online = false;
  bool keepPlan = false;

  Future<String> _source() async {
    if (!online) return input.text.trim();
    final client = GggClient(
      clientId.text.trim(),
      redirect.text.trim(),
      name.text.trim(),
    );
    login = GggSignIn();
    return login!.read(client);
  }

  void _check() =>
      cubit.check(_source, keepPlan ? widget.refresh! : widget.read);

  final input = TextEditingController();

  @override
  void dispose() {
    login?.close();
    name.dispose();
    clientId.dispose();
    redirect.dispose();
    cubit.close();
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<_ImportCubit, _ImportState>(
    bloc: cubit,
    builder: (context, state) => AlertDialog(
      title: const Text('Импорт персонажа GGG'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: state.preview == null
              ? _input(state)
              : _summary(state.preview!),
        ),
      ),
      actions: [
        const DialogCloseButton(label: 'Отмена'),
        if (state.preview case final preview?) ...[
          TextButton(onPressed: cubit.reset, child: const Text('Назад')),
          FilledButton(
            onPressed: () => Navigator.pop(context, preview['xml'] as String),
            child: const Text('Открыть копию'),
          ),
        ] else
          FilledButton(
            onPressed: state.busy ? null : _check,
            child: Text(online ? 'Войти и проверить' : 'Проверить'),
          ),
      ],
    ),
  );

  Widget _login(bool busy) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'Нужен публичный клиент GGG с правом account:characters. Вход откроется в браузере. Токен используется один раз и не сохраняется.',
      ),
      const SizedBox(height: 12),
      for (final (controller, label) in [
        (clientId, 'Публичный client_id'),
        (redirect, 'Адрес возврата'),
        (name, 'Имя персонажа'),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            enabled: !busy,
            controller: controller,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: label),
          ),
        ),
      if (busy) const Text('Ожидаем подтверждение в браузере и ответ GGG…'),
    ],
  );

  Widget _input(_ImportState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Wrap(
        spacing: 8,
        children: [
          for (final (mode, label) in [
            (false, 'JSON без сети'),
            (true, 'Аккаунт GGG'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: online == mode,
              onSelected: state.busy
                  ? null
                  : (_) {
                      cubit.reset();
                      setState(() => online = mode);
                    },
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (online)
        _login(state.busy)
      else ...[
        const Text(
          'Вставьте JSON персонажа или ответ API GGG. Проверка выполняется на этом компьютере.',
        ),
        const SizedBox(height: 14),
        TextField(
          key: const Key('ggg-character-json'),
          controller: input,
          enabled: !state.busy,
          minLines: 4,
          maxLines: 8,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            hintText: '{"class":"Warrior","level":22}',
          ),
        ),
      ],
      if (widget.refresh != null)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: keepPlan,
          onChanged: state.busy
              ? null
              : (value) => setState(() => keepPlan = value ?? false),
          title: const Text('Перенести план и заметки текущей сборки в копию'),
          subtitle: const Text(
            'Требуется тот же класс, восхождение и версия дерева. Остальные параметры берутся из импорта.',
          ),
        ),
      if (state.busy) const LinearProgressIndicator(),
      if (state.error case final message?)
        Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ],
  );

  Widget _summary(LeagueJson data) {
    final skipped = data['skipped'] as List;
    final issues = (data['issues'] as List)
        .whereType<Map<String, dynamic>>()
        .map((item) => item['message'])
        .whereType<String>()
        .toSet();
    final asc = data['ascendancy'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          [
            data['class'],
            if (asc != null && asc != 'None') asc,
            'Уровень ${data['level']}',
          ].join(' · '),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Text(
          'Пассивы — ${data['passives']}   ·   Предметы — ${data['equipment']}   ·   Группы умений — ${data['skills']}',
        ),
        if (keepPlan)
          const Text('План и заметки перенесены в предварительную копию.'),
        if (skipped.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Что не удалось перенести',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final message in skipped) Text('• $message'),
        ],
        if (issues.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Ограничения расчёта',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final message in issues) Text('• $message'),
        ],
      ],
    );
  }
}
