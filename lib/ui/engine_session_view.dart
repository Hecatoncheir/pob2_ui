import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/app_text.dart';
import 'core/markdown_label.dart';
import 'core/ui_translation.dart';
import 'engine_session_cubit.dart';

class EngineSessionBar extends StatelessWidget {
  const EngineSessionBar({
    super.key,
    required this.cubit,
    required this.configure,
    this.fallback,
  });
  final EngineSessionCubit cubit;
  final VoidCallback configure;
  final String? fallback;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<EngineSessionCubit, EngineSessionState>(
        bloc: cubit,
        builder: (context, state) => Padding(
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              IconButton(
                key: const Key('engine-session-settings'),
                onPressed: configure,
                icon: Icon(state.connected ? Icons.sync : Icons.link),
                tooltip: translateUi(context, 'Общая сессия'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: AppText(
                    _label(context, state),
                    key: const Key('engine-session-status'),
                    localize: false,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  String _label(BuildContext context, EngineSessionState state) {
    final snapshot = state.snapshot;
    if (snapshot == null) {
      final message = state.connecting
          ? state.message
          : fallback ?? state.message;
      return translateUi(context, message);
    }
    final revision = translateUi(context, 'Ревизия ${snapshot.revision}');
    final message = translateUi(context, state.message);
    return '${plainMarkdownLabel(snapshot.buildName)} · $revision · $message';
  }
}

class EngineSessionHistory extends StatelessWidget {
  const EngineSessionHistory({super.key, required this.cubit});
  final EngineSessionCubit cubit;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<EngineSessionCubit, EngineSessionState>(
        bloc: cubit,
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(state.message),
            for (final change in state.changes.reversed)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: AppText(
                  'r${change.snapshot.revision} · ${change.description}',
                  localize: false,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      );
}
