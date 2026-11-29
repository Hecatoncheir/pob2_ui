import 'package:material_ui/material_ui.dart';

import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/ui_translation.dart';
import 'skill_group_cubit.dart';

class SkillSocketSummary extends StatelessWidget {
  const SkillSocketSummary(this.state, {super.key});
  final SkillGroupState state;

  @override
  Widget build(BuildContext context) {
    final supports = state.gems.where((draft) => draft.gem.support);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          children: [
            const AppText('Установлено поддержек:'),
            Text('${supports.length}'),
            const AppText('Включено:'),
            Text('${supports.where((draft) => draft.enabled).length}'),
            if (state.support.warnings.isNotEmpty)
              IconButton(
                key: const Key('skill-support-warnings'),
                tooltip: translateUi(context, 'Предупреждения'),
                visualDensity: VisualDensity.compact,
                onPressed: () => _showWarnings(context, state.support.warnings),
                icon: const Icon(Icons.warning_amber, size: 18),
              ),
          ],
        ),

        const AppTooltip(
          message: 'PoB не предоставляет число доступных ячеек этого умения',
          child: AppText('Вместимость ячеек неизвестна'),
        ),
      ],
    );
  }

  Future<void> _showWarnings(BuildContext context, List<String> warnings) =>
      sparkDialog<void>(
        context,
        AlertDialog(
          scrollable: true,
          title: const AppText('Предупреждения'),
          content: SizedBox(
            width: 500,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final warning in warnings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppText(warning, game: true),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('Закрыть'),
            ),
          ],
        ),
      );
}
