import 'package:material_ui/material_ui.dart';

import 'app_text.dart';

Widget leagueDropdown({
  required Key key,
  required List<String> options,
  required String? value,
  required ValueChanged<String?>? onChanged,
}) => DropdownButtonFormField<String>(
  key: key,
  initialValue: value,
  isExpanded: true,
  decoration: const InputDecoration(label: AppText('Лига')),
  disabledHint: options.isEmpty ? const LinearProgressIndicator() : null,
  items: [
    for (final league in options)
      DropdownMenuItem(
        value: league,
        child: Text(league, overflow: TextOverflow.ellipsis),
      ),
  ],
  onChanged: options.isEmpty ? null : onChanged,
);
