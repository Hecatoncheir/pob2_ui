import 'core/app_text.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/library_entry.dart';
import '../domain/workspace_preferences.dart';
import 'build_comparison_dialog.dart';
import 'build_dialogs.dart';
import 'build_setup.dart';
import 'core/panels.dart';
import 'core/spark_art.dart';
import 'mcp_editor_dialog.dart';
import 'pob_character_dialog.dart';
import 'shell_bloc.dart';
import 'native_planner.dart';
import 'league_dialog.dart';
import 'library_build_tile.dart';
import 'library_chart.dart';
import 'library_filters.dart';
import 'workshop_cubit.dart';
import 'workspace_preferences_bloc.dart';
import 'pob_build_folder_actions.dart';

class LibraryView extends StatefulWidget {
  const LibraryView({super.key, required this.model, required this.shell});
  final WorkshopCubit model;
  final ShellBloc shell;
  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.model.sharedLibrary?.directory != null) {
        widget.model.refreshPobBuilds();
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        LibraryFiltersCubit(context.read<WorkspacePreferencesBloc?>()),
    child: BlocBuilder<LibraryFiltersCubit, LibraryFilterState>(
      builder: _library,
    ),
  );

  Widget _library(BuildContext context, LibraryFilterState filters) {
    final model = widget.model;
    final step = model.sharedLibrary == null ? null : BuildSetup.pending(model);
    if (!model.buildFolderReady && step != null) {
      return EmptyPanel(
        title: 'Мои сборки',
        message: step.message,
        art: 'components',
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            const NativePlannerButton(),
            LeagueButton(model),
            BuildSetupAction(step, model),
            if (model.ready) BuildComparisonButton(model),
          ],
        ),
      );
    }
    final builds = model.state.library.entries;
    final matching = matchingBuilds(context, builds, filters);
    return CustomScrollView(
      key: const Key('library-scroll'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(26, 26, 26, 20),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading('Мои сборки'),
                _libraryActions(context, step, matching),
                LibraryFilterBar(builds, filters, _search),
              ],
            ),
          ),
        ),
        _results(context, matching, filters),
        const SliverToBoxAdapter(child: SizedBox(height: 26)),
      ],
    );
  }

  Widget _libraryActions(
    BuildContext context,
    BuildSetup? step,
    List<LibraryEntry> matching,
  ) {
    final model = widget.model;
    final busy = model.state.busy;
    final hasFolder = model.sharedLibrary != null;
    final canImport = model.pobWindow.supported && step == null;
    final canEdit = model.mcpEditor.canEnable;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          const NativePlannerButton(),
          LeagueButton(model),
          if (step != null) BuildSetupAction(step, model),
          if (step == null && model.ready)
            OutlinedButton.icon(
              key: const Key('library-paste-code'),
              onPressed: busy || !model.workspaceConnected
                  ? null
                  : () => showPobCodeImport(context, model),
              icon: const Icon(Icons.content_paste_rounded, size: 16),
              label: const AppText('Вставить код'),
            ),
          if (canImport) ...[
            OutlinedButton.icon(
              key: const Key('import-from-pob'),
              onPressed: busy || !model.workspaceConnected
                  ? null
                  : model.importFromPob,
              icon: const SparkArt('icons/upload', width: 16),
              label: const AppText('Импортировать из PoB'),
            ),
            PobCharacterImportButton(model),
          ],
          if (canEdit) McpEditorButton(model, outlined: true),
          if (model.ready) BuildComparisonButton(model),
          if (model.ready && model.state.library.entries.length > 1)
            LibraryChartButton(model, matching),
          if (hasFolder)
            OutlinedButton.icon(
              key: const Key('build-folder-menu'),
              onPressed: busy ? null : () => showPobBuildFolder(context, model),
              icon: const Icon(Icons.folder_open_outlined, size: 16),
              label: const AppText('Папка сборок'),
            ),
        ],
      ),
    );
  }

  Widget _results(
    BuildContext context,
    List<LibraryEntry> entries,
    LibraryFilterState filters,
  ) {
    if (entries.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: filters.query.isNotEmpty || filters.filters.isNotEmpty
            ? _noMatches(context, filters.filters.isNotEmpty)
            : const EmptyPanel(
                title: 'Здесь будут ваши сборки',
                message: 'Создайте персонажа или откройте сохранённую сборку.',
                art: 'components',
              ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      sliver: SliverLayoutBuilder(
        builder: (context, box) => switch (filters.layout) {
          LibraryLayout.cards => _cards(context, entries, box.crossAxisExtent),
          LibraryLayout.table => _table(
            context,
            filters.oldestFirst,
            entries,
            box.crossAxisExtent >= 740,
          ),
        },
      ),
    );
  }

  Widget _cards(
    BuildContext context,
    List<LibraryEntry> entries,
    double width,
  ) => SliverGrid.builder(
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: ((width + 12) / 282).floor().clamp(1, 8),
      mainAxisExtent: 70 + 62 * MediaQuery.textScalerOf(context).scale(1),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
    ),
    itemCount: entries.length,
    itemBuilder: (context, index) =>
        LibraryBuildTile(entries[index], widget.model, widget.shell),
  );

  Widget _table(
    BuildContext context,
    bool oldestFirst,
    List<LibraryEntry> entries,
    bool detailed,
  ) {
    final sorted = [...entries]
      ..sort((first, second) {
        final order = first.updated.compareTo(second.updated);
        if (order == 0) return first.id.compareTo(second.id);
        return oldestFirst ? order : -order;
      });
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: LibraryTableHeader(
            detailed: detailed,
            oldestFirst: oldestFirst,
            onReverse: context.read<LibraryFiltersCubit>().reverseDateOrder,
          ),
        ),
        SliverList.builder(
          itemCount: sorted.length,
          itemBuilder: (context, index) => LibraryBuildTile(
            sorted[index],
            widget.model,
            widget.shell,
            table: true,
            detailed: detailed,
          ),
        ),
      ],
    );
  }

  Widget _noMatches(BuildContext context, bool hasFilters) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppText('Ничего не найдено'),
        TextButton(
          onPressed: () {
            _search.clear();
            context.read<LibraryFiltersCubit>().reset();
          },
          child: AppText(hasFilters ? 'Сбросить' : 'Очистить поиск'),
        ),
      ],
    ),
  );
}
