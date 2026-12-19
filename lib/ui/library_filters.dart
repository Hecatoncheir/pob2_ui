import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_card_appearance.dart';
import '../domain/library_entry.dart';
import '../domain/workspace_preferences.dart';
import 'build_card_appearance_dialog.dart';
import 'build_card_palette.dart';
import 'core/app_text.dart';
import 'core/language_scope.dart';
import 'core/markdown_label.dart';
import 'core/spark_art.dart';
import 'core/ui_translation.dart';
import 'workspace_preferences_bloc.dart';

enum LibraryFacet {
  characterClass('Класс'),
  ascendancy('Восхождение'),
  color('Цвет подсветки'),
  icon('Иконка'),
  league('Лига');

  const LibraryFacet(this.label);
  final String label;

  String valueOf(LibraryEntry entry) => switch (this) {
    characterClass => entry.characterClass,
    ascendancy => entry.ascendancy ?? '',
    color => entry.appearance.color.name,
    icon => entry.appearance.icon.name,
    league => entry.league ?? '',
  };

  String caption(BuildContext context, String value) => switch (this) {
    characterClass => value.isEmpty ? '—' : translateGame(context, value),
    ascendancy =>
      value.isEmpty
          ? translateUi(context, 'Без восхождения')
          : translateGame(context, value),
    color => translateUi(context, BuildCardColor.values.byName(value).label),
    icon => translateUi(context, BuildCardIcon.values.byName(value).label),
    league => value.isEmpty ? translateUi(context, 'Без лиги') : value,
  };
}

typedef LibraryFilterState = ({
  String query,
  Map<LibraryFacet, String> filters,
  bool expanded,
  LibraryLayout layout,
  bool oldestFirst,
});

class LibraryFiltersCubit extends Cubit<LibraryFilterState> {
  LibraryFiltersCubit(this.preferences)
    : super((
        query: '',
        filters: const {},
        expanded: false,
        layout:
            preferences?.state.preferences.libraryLayout ?? LibraryLayout.cards,
        oldestFirst: false,
      ));

  final WorkspacePreferencesBloc? preferences;

  void search(String value) => _update(query: value.trim().toLowerCase());

  void filter(LibraryFacet facet, String? value) {
    final filters = {...state.filters};
    if (value == null) {
      filters.remove(facet);
    } else {
      filters[facet] = value;
    }
    _update(filters: Map.unmodifiable(filters));
  }

  void toggle() => _update(expanded: !state.expanded);
  void resetFilters() => _update(filters: const {});
  void reset() => _update(query: '', filters: const {});

  void reverseDateOrder() => _update(oldestFirst: !state.oldestFirst);

  void layout(LibraryLayout layout) {
    _update(layout: layout);
    preferences?.add(LibraryLayoutChanged(layout));
  }

  void _update({
    String? query,
    Map<LibraryFacet, String>? filters,
    bool? expanded,
    LibraryLayout? layout,
    bool? oldestFirst,
  }) => emit((
    query: query ?? state.query,
    filters: filters ?? state.filters,
    expanded: expanded ?? state.expanded,
    layout: layout ?? state.layout,
    oldestFirst: oldestFirst ?? state.oldestFirst,
  ));
}

List<LibraryEntry> matchingBuilds(
  BuildContext context,
  List<LibraryEntry> entries,
  LibraryFilterState state,
) => [
  for (final entry in entries)
    if (state.filters.entries.every(
          (filter) => filter.key.valueOf(entry) == filter.value,
        ) &&
        _matchesQuery(context, entry, state.query))
      entry,
];

bool _matchesQuery(BuildContext context, LibraryEntry entry, String query) =>
    query.isEmpty ||
    [
      '${entry.title} ${entry.characterClass}',
      plainMarkdownLabel(entry.title),
      entry.characterClass,
      translateGame(context, entry.characterClass),
      entry.ascendancy ?? '',
      translateGame(context, entry.ascendancy ?? ''),
      entry.league ?? '',
    ].any((label) => label.toLowerCase().contains(query));

class LibraryFilterBar extends StatelessWidget {
  const LibraryFilterBar(this.entries, this.state, this.search, {super.key});

  final List<LibraryEntry> entries;
  final LibraryFilterState state;
  final TextEditingController search;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cubit = context.read<LibraryFiltersCubit>();
      final filterWidth = switch (box.maxWidth) {
        >= 370 => 175.0,
        >= 260 => (box.maxWidth - 10) / 2,
        _ => box.maxWidth,
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _toolbar(context, cubit, box.maxWidth),
          if (state.expanded) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final facet in LibraryFacet.values.where(
                  (facet) => facet != LibraryFacet.color,
                ))
                  SizedBox(
                    width: filterWidth,
                    child: _picker(context, cubit, facet),
                  ),
                if (state.filters.isNotEmpty)
                  TextButton(
                    onPressed: cubit.resetFilters,
                    child: const AppText('Сбросить фильтры'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _colors(cubit),
          ],
        ],
      );
    },
  );

  Widget _toolbar(
    BuildContext context,
    LibraryFiltersCubit cubit,
    double width,
  ) {
    final search = _search(cubit);
    final actions = [
      _toggle(cubit),
      _layouts(context, cubit, compact: width < 235),
    ];
    if (width >= 660) {
      return Row(
        spacing: 10,
        children: [
          Expanded(child: search),
          ...actions,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        search,
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        ),
      ],
    );
  }

  Widget _search(LibraryFiltersCubit cubit) => TextField(
    key: const Key('library-search'),
    controller: search,
    onChanged: cubit.search,
    decoration: const InputDecoration(
      hint: AppText('Найти сборку'),
      prefixIcon: Padding(
        padding: EdgeInsets.all(13),
        child: SparkArt('icons/search', width: 18),
      ),
    ),
  );

  Widget _toggle(LibraryFiltersCubit cubit) => FilterChip(
    key: const Key('library-filters'),
    label: const AppText('Фильтры'),
    avatar: Badge(
      isLabelVisible: state.filters.isNotEmpty,
      label: Text('${state.filters.length}'),
      child: const Icon(Icons.filter_list_rounded, size: 18),
    ),
    showCheckmark: false,
    selected: state.expanded,
    onSelected: (_) => cubit.toggle(),
  );

  Widget _colors(LibraryFiltersCubit cubit) {
    final value = state.filters[LibraryFacet.color];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        const AppText('Цвет подсветки'),
        BuildCardPalette(
          selected: value == null ? null : BuildCardColor.values.byName(value),
          keyPrefix: 'library-filter-color',
          showLegacy: entries.any(
            (entry) => entry.appearance.color == BuildCardColor.teal,
          ),
          onClear: () => cubit.filter(LibraryFacet.color, null),
          onSelected: (color) => cubit.filter(
            LibraryFacet.color,
            color.name == value ? null : color.name,
          ),
        ),
      ],
    );
  }

  Widget _layouts(
    BuildContext context,
    LibraryFiltersCubit cubit, {
    required bool compact,
  }) => SegmentedButton<LibraryLayout>(
    showSelectedIcon: false,
    selected: {state.layout},
    onSelectionChanged: (values) => cubit.layout(values.single),
    segments: [
      ButtonSegment(
        value: LibraryLayout.cards,
        icon: const Icon(
          Icons.grid_view_rounded,
          key: Key('library-layout-cards'),
        ),
        label: compact ? null : const AppText('Карточки'),
        tooltip: compact ? translateUi(context, 'Карточки') : null,
      ),
      ButtonSegment(
        value: LibraryLayout.table,
        icon: const Icon(
          Icons.table_rows_outlined,
          key: Key('library-layout-table'),
        ),
        label: compact ? null : const AppText('Таблица'),
        tooltip: compact ? translateUi(context, 'Таблица') : null,
      ),
    ],
  );

  Widget _picker(
    BuildContext context,
    LibraryFiltersCubit cubit,
    LibraryFacet facet,
  ) {
    final active = state.filters[facet];
    final choices =
        {...entries.map(facet.valueOf), ?active}
            .map(
              (value) => (value: value, caption: facet.caption(context, value)),
            )
            .toList()
          ..sort((a, b) => a.caption.compareTo(b.caption));
    return DropdownButtonFormField<String>(
      key: ValueKey('library-filter-${facet.name}'),
      initialValue: active,
      isExpanded: true,
      decoration: InputDecoration(label: AppText(facet.label), isDense: true),
      hint: const AppText('Все'),
      items: [
        const DropdownMenuItem(child: AppText('Все')),
        for (final option in choices)
          DropdownMenuItem(
            value: option.value,
            child: Text(option.caption, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => cubit.filter(facet, value),
    );
  }
}
