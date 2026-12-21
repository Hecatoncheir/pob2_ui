import '../domain/game_version.dart';
import 'core/dialog_close_button.dart';
import 'core/app_text.dart';

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/node_preview.dart';
import 'tree_hover_cubit.dart';
import 'tree_hover_card.dart';

import 'package:flutter/foundation.dart' show mapEquals, setEquals;

import '../domain/build_report.dart';
import '../domain/engine_session.dart';
import '../domain/tree_progression.dart';
import '../domain/tree_geometry.dart';
import 'core/motion.dart';
import 'core/spark_art.dart';
import 'core/spark_theme.dart';
import 'core/ui_translation.dart';
import 'workshop_cubit.dart';
import 'tree_canvas.dart';
import 'ggg_tree_art.dart';
import 'tree_minimap.dart';
import 'tree_class_dialog.dart';
import 'tree_mastery_dialog.dart';
import 'tree_jewel_artwork.dart';
import 'original_tree_artwork.dart';
import 'attribute_picker.dart';
import 'tree_point_counters.dart';
import 'character_tables.dart';
import 'tree_path_cubit.dart';
import 'tree_path_panel.dart';
import '../domain/node_power.dart';
import 'node_power_cubit.dart';
import 'node_power_panel.dart';
import 'loaded_tree_artwork.dart';
import 'workshop_state.dart';
import 'mcp_editor_cubit.dart';
import 'core/language_scope.dart';
import 'tree_progression_bloc.dart';
import 'tree_window_scope.dart';
import 'core/tree_glass.dart';
import 'workshop_tree_preview_dialog.dart';
import 'workshop_jewel_dialog.dart';

typedef _ProgressionCanvasState = ({
  List<TreeProgressionStep> steps,
  int index,
  int? hoveredNode,
});

class TreeView extends StatefulWidget {
  const TreeView({
    super.key,
    required this.model,
    required this.tree,
    this.foreground,
    this.active = true,
  });
  final WorkshopCubit model;
  final TreeGeometry tree;
  final Widget? foreground;
  final bool active;

  @override
  State<TreeView> createState() => _TreeViewState();
}

class _TreeViewState extends State<TreeView>
    with SingleTickerProviderStateMixin {
  var transform = TransformationController();
  bool _treeMayHaveInertia = false;
  late TreeScene scene = TreeScene(widget.tree);
  int? selected;
  Future<void> Function(int)? _chooseTreeSpec;
  List<int> _planPath = const [];
  String query = '';
  Size? viewport;
  final _windowKey = GlobalKey();
  Rect? _windowViewport;
  RenderBox? _viewportBox;
  bool _viewportPending = false;
  late final zoomAnimation = AnimationController(vsync: this)
    ..addListener(_zoomFrame);
  Animation<Matrix4>? zoomTween;
  final icons = <String, ui.Image>{};
  Map<String, Uint8List> decodedBytes = const {};
  int iconGeneration = 0;
  GggTreeArt? _ggg;
  String? _gggClass;

  Future<void> _refreshGgg() async {
    final name = widget.tree.version == GameVersion.tree
        ? widget.model.state.report?.characterClass
        : null;
    if (_gggClass == name) return;
    _gggClass = name;
    _ggg = null;
    if (name == null) return;
    try {
      final next = await GggTreeArt.load(name);
      if (!mounted || name != _gggClass) {
        return;
      }
      if (next == null) return;
      setState(() {
        _ggg = next;
        scene = TreeScene(widget.tree, orbits: next.orbits);
      });
    } on Exception catch (error) {
      if (mounted)
        setState(() => decodeError = 'Не удалось открыть атлас GGG. $error');
    }
  }

  int? hovered;
  String? decodeError;
  OriginalTreeArtwork? artwork;
  OriginalTreeArtwork? hoverArtwork;
  final extraImages = <String, ui.Image>{};
  final tooltipPortal = OverlayPortalController();
  late final hoverModel = TreeHoverCubit(widget.model.previewNode);
  Offset mouse = Offset.zero;
  int previewGeneration = 0;
  final editorFocus = FocusNode(debugLabel: 'Passive tree');
  bool powerVisible = false;
  int powerGeneration = 0;
  LoadedTreeArtwork? powerArtwork;
  String? powerBuildId;
  late final powerModel = NodePowerCubit(
    widget.model.engine,
    widget.model.loadTreeSceneImages,
    sharedMetrics: widget.model.readSharedPowerMetrics,
    sharedPower: widget.model.watchSharedPower,
    withPreview: widget.model.withWorkbenchPreview,
    loadPreviewImages: widget.model.loadPreviewTreeSceneImages,
  );
  late final pathModel = TreePathCubit(widget.model);
  @override
  void initState() {
    super.initState();
    powerBuildId = widget.model.state.library.activeId;
    transform.addListener(_reportViewport);
    _loadIcons();
    _refreshGgg();
  }

  @override
  void didUpdateWidget(TreeView old) {
    super.didUpdateWidget(old);
    _clearHoverWhenHidden(old);
    _refreshGgg();
    if (old.tree == widget.tree) return;
    if (identical(old.tree.nodes, widget.tree.nodes) &&
        identical(old.tree.original, widget.tree.original)) {
      _updateArtwork(old.tree);
      return;
    }
    _planPath = const [];
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshPower());
    final previous = scene;
    final next = scene = TreeScene(widget.tree, orbits: _ggg?.orbits);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _refreshScene(previous, next),
    );
    _updateArtwork(old.tree);
    if (_ascendancy(old.tree) != _ascendancy(widget.tree)) {
      _scheduleBranch();
      return;
    }
    if (_root(old.tree) != _root(widget.tree) ||
        old.tree.version != widget.tree.version)
      _scheduleFocus();
  }

  void _clearHoverWhenHidden(TreeView old) {
    if (!old.active || widget.active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.active) hoverModel.clear();
    });
  }

  void _refreshScene(TreeScene previous, TreeScene next) {
    if (!mounted || scene != next) return;
    hoverModel.clear();
    if (identical(previous.tree.nodes, next.tree.nodes)) {
      _keepViewport(previous, next);
    }
  }

  void _updateArtwork(TreeGeometry old) {
    if (mapEquals(old.icons, widget.tree.icons))
      _recordArtwork();
    else
      _loadIcons();
  }

  void _refreshPower() {
    if (!mounted) return;
    final nextBuild = widget.model.state.library.activeId;
    if (powerBuildId != nextBuild) {
      powerBuildId = nextBuild;
      powerModel.cancel();
      return;
    }
    if (powerVisible) {
      powerModel.refresh(
        widget.tree.nodes
            .where((node) => node.allocated)
            .map((node) => node.id)
            .toSet(),
      );
    }
  }

  TreeNode? _branchNode(TreeGeometry tree) => tree.nodes
      .where((node) => node.kind == 'AscendClassStart' && node.allocated)
      .firstOrNull;
  String? _ascendancy(TreeGeometry tree) => _branchNode(tree)?.portrait;

  void _scheduleBranch() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (_ascendancy(widget.tree) == null) {
      _focusAllocated();
    } else {
      _focusBranch();
    }
  });

  void _focusBranch() => _focusPortrait(_ascendancy(widget.tree));

  void _focusPortrait(String? key) {
    final bounds = scene.branchBounds[key];
    final size = viewport;
    if (bounds == null || size == null) return;
    hoverModel.clear();
    _center(
      bounds.center,
      (size.shortestSide * .95 / bounds.width).clamp(.08, 10.0),
      animate: false,
    );
  }

  void _initialView() {
    if (scene.roots.isEmpty) {
      _focusAllocated();
      return;
    }
    _fit(animate: false);
  }

  void _scheduleFocus() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _initialView();
  });

  Future<void> _loadIcons() async {
    final generation = ++iconGeneration;
    final loaded = <String, ui.Image>{};
    try {
      for (final entry in widget.tree.icons.entries) {
        loaded[entry.key] = await _imageFor(entry);
      }
      _acceptIcons(generation, loaded);
    } catch (error) {
      for (final image in loaded.values) {
        image.dispose();
      }
      if (mounted && generation == iconGeneration) {
        setState(
          () => decodeError = 'Не удалось прочитать изображения: $error',
        );
      }
    }
  }

  Future<ui.Image> _imageFor(MapEntry<String, Uint8List> entry) async {
    final cached = icons[entry.key];
    if (cached != null && identical(decodedBytes[entry.key], entry.value))
      return cached.clone();
    return decodeTreeImage(entry.value);
  }

  void _acceptIcons(int generation, Map<String, ui.Image> loaded) {
    if (!mounted || generation != iconGeneration) {
      for (final image in loaded.values) {
        image.dispose();
      }
      return;
    }
    setState(() {
      decodeError = null;
      artwork?.dispose();
      artwork = null;
      for (final image in icons.values) {
        image.dispose();
      }
      icons
        ..clear()
        ..addAll(loaded);
      decodedBytes = widget.tree.icons;
      _recordArtwork();
    });
  }

  void _recordArtwork() {
    artwork?.dispose();
    final original = widget.tree.original;
    artwork = original == null || icons.isEmpty
        ? null
        : OriginalTreeArtwork(original, icons);
  }

  @override
  void dispose() {
    editorFocus.dispose();
    powerGeneration++;
    powerModel.close();
    pathModel.close();
    powerArtwork?.dispose();
    hoverModel.close();
    hoverArtwork?.dispose();
    for (final image in extraImages.values) {
      image.dispose();
    }
    zoomAnimation.dispose();
    transform.dispose();
    artwork?.dispose();
    for (final image in icons.values) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<McpEditorCubit, McpEditorState>(
        bloc: widget.model.mcpEditor,
        listenWhen: (before, after) =>
            before.change != after.change && after.change?.node != null,
        listener: (context, state) => _scheduleMcpFocus(state.change!.node!),
        child: _treeListeners(context),
      );

  Widget _treeListeners(BuildContext context) =>
      BlocListener<WorkshopCubit, WorkshopState>(
        bloc: widget.model,
        listenWhen: (before, after) =>
            before.document?.stale != after.document?.stale ||
            before.treeMode != after.treeMode,
        listener: (context, state) {
          hoverModel.clear();
          setState(() {});
          if (state.document?.stale == true)
            powerModel.cancel(preserveReport: true);
        },
        child: BlocListener<NodePowerCubit, NodePowerState>(
          bloc: powerModel,
          listenWhen: (before, after) =>
              before.report != after.report || before.stale != after.stale,
          listener: _powerChanged,
          child: BlocListener<TreeHoverCubit, TreeHoverState>(
            bloc: hoverModel,
            listener: _hoverChanged,
            child: OverlayPortal(
              controller: tooltipPortal,
              overlayChildBuilder: _tooltip,
              child: Focus(
                focusNode: editorFocus,
                child: BlocConsumer<TreePathCubit, TreePathState>(
                  bloc: pathModel,
                  listenWhen: (before, after) =>
                      before.comparison != after.comparison,
                  listener: (_, state) => _focusComparison(state),
                  builder: (_, _) =>
                      widget.foreground == null ? _body() : _window(),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _window() => TreeWindowScope(
    chrome: _body,
    viewportPainted: _viewportPainted,
    child: Stack(
      key: _windowKey,
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: !widget.active,
          child: RepaintBoundary(child: _treeCanvasWithProgression()),
        ),
        if (widget.active) TreeFrost(viewport: _windowViewport),
        TreeInputHole(
          viewport: widget.active ? _windowViewport : null,
          child: NotificationListener<ScrollNotification>(
            onNotification: _treeScrolled,
            child: RepaintBoundary(child: widget.foreground!),
          ),
        ),
      ],
    ),
  );

  void _viewportPainted(RenderBox box) {
    _viewportBox = box;
    if (_viewportPending || !widget.active) return;
    _viewportPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewportPending = false;
      if (!mounted || !box.attached) return;
      final root = _windowKey.currentContext?.findRenderObject() as RenderBox?;
      if (root == null) return;
      final rect = visibleTreeViewport(box, root);
      if (!rect.isEmpty) _updateViewport(rect);
    });
  }

  bool _treeScrolled(ScrollNotification _) {
    if (_viewportBox case final box?) _viewportPainted(box);
    return false;
  }

  void _updateViewport(Rect rect) {
    final previous = _windowViewport;
    if (rect == previous) return;
    setState(() => _windowViewport = rect);
    viewport = rect.size;
    if (previous == null) {
      _initialView();
      return;
    }
    zoomAnimation.stop();
    final shift = rect.center - previous.center;
    transform.value = Matrix4.translationValues(shift.dx, shift.dy, 0)
      ..multiply(transform.value);
  }

  Rect? get _visibleViewport =>
      _windowViewport ?? (viewport == null ? null : Offset.zero & viewport!);

  bool get _treeInputBlocked =>
      widget.model.treeGeometryPending ||
      widget.model.state.document?.treeError != null;

  Widget _body() => ExcludeFocus(
    excluding: _treeInputBlocked,
    child: AbsorbPointer(absorbing: _treeInputBlocked, child: _controls()),
  );

  Widget _controls() => Padding(
    padding: const EdgeInsets.fromLTRB(0, 0, 0, 2),
    child: Column(
      children: [
        _toolbar(),
        const SizedBox(height: 12),
        Expanded(child: _treeArea()),
        if (widget.model.state.document?.treeError case final error?)
          AppText(
            error,
            style: TextStyle(color: Spark.of(context).danger, fontSize: 11),
          ),
        if (decodeError case final error?)
          AppText(
            error,
            key: const Key('tree-decode-error'),
            style: TextStyle(color: Spark.of(context).danger, fontSize: 11),
          ),
        if (widget.tree.iconError case final error?)
          AppText(
            error,
            style: TextStyle(color: Spark.of(context).danger, fontSize: 11),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Expanded(child: _pointCounters()),
              if (scene.roots.isNotEmpty)
                Flexible(child: _branchButtons(_branchNode(widget.tree))),
              AppText(
                'GGG · ${widget.tree.version.replaceAll('_', '.')}',
                style: TextStyle(color: Spark.of(context).muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _pathPanel(double height) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: math.min(270, height * .55)),
      child: TreePathPanel(cubit: pathModel, nodes: scene.nodes),
    ),
  );

  void _focusComparison(TreePathState state) {
    final comparison = state.comparison;
    if (comparison == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          viewport == null ||
          pathModel.state.comparison != comparison) {
        return;
      }
      final (first, second) = _comparisonPaths();
      _focusStage({...first, ...second});
    });
  }

  (List<int>, List<int>) _comparisonPaths() {
    final state = pathModel.state;
    if (!state.visible) return (const [], const []);
    if (state.comparison case final comparison?
        when widget.model.isTreePathCurrent(comparison)) {
      return (comparison.reports.first.nodes, comparison.reports.second.nodes);
    }
    return ([?state.first], [?state.second]);
  }

  Widget _treeArea() => LayoutBuilder(
    builder: (context, constraints) => Column(
      children: [
        if (pathModel.state.visible) _pathPanel(constraints.maxHeight),
        if (powerVisible)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.min(210, constraints.maxHeight * .55),
            ),
            child: NodePowerPanel(
              key: const Key('node-power-panel'),
              model: powerModel,
              onFocus: _focusTreeNode,
              enabled:
                  !widget.model.state.busy &&
                  widget.model.state.document?.stale == false,
            ),
          ),
        if (powerVisible && constraints.maxHeight >= 40)
          const SizedBox(height: 8),
        Expanded(
          child: widget.foreground == null
              ? _treeCanvasWithProgression()
              : const TreeWindowViewport(key: Key('tree-interaction-viewport')),
        ),
      ],
    ),
  );

  Widget _treeCanvasWithProgression() {
    final bloc = context.read<TreeProgressionBloc?>();
    if (bloc == null) return _treeCanvas();
    return BlocListener<TreeProgressionBloc, TreeProgressionState>(
      bloc: bloc,
      listenWhen: (before, after) =>
          (after.view.focus != null && before.view.focus != after.view.focus) ||
          _stageMoved(_selectedStage(before), _selectedStage(after)),
      listener: (_, state) => _focusProgression(state),
      child:
          BlocSelector<
            TreeProgressionBloc,
            TreeProgressionState,
            _ProgressionCanvasState?
          >(
            bloc: bloc,
            selector: _visibleProgression,
            builder: (_, plan) => _buildProgressionCanvas(plan),
          ),
    );
  }

  void _focusProgression(TreeProgressionState state) {
    if (state.view.focus case final focus?) {
      _focusPlanNode(focus);
      return;
    }
    if (_selectedStage(state) case final stage?) _focusStage(stage.nodes);
  }

  _ProgressionCanvasState? _visibleProgression(TreeProgressionState plan) {
    final index = plan.selected;
    if (!plan.view.visible || index == null) return null;
    return (
      steps: plan.steps,
      index: index,
      hoveredNode: plan.view.hoveredNode,
    );
  }

  Widget _buildProgressionCanvas(_ProgressionCanvasState? plan) {
    if (plan == null) return _treeCanvas();
    return _treeCanvas(
      treeProgressionChange(plan.steps, plan.index),
      plan.hoveredNode,
    );
  }

  TreeProgressionStep? _selectedStage(TreeProgressionState state) {
    final index = state.selected;
    return index == null ? null : state.steps[index];
  }

  bool _stageMoved(TreeProgressionStep? before, TreeProgressionStep? after) =>
      before?.identity != after?.identity ||
      !setEquals(before?.nodes, after?.nodes);

  Widget _treeCanvas([TreeProgressionChange? progression, int? planHovered]) {
    final canvas = IgnorePointer(
      ignoring: _treeInputBlocked,
      child: ColoredBox(
        color: Spark.of(context).treeBackground,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            if (widget.foreground == null) {
              if (viewport == null) _scheduleFocus();
              viewport = size;
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                _interactiveTree(size, progression, planHovered),
                if (_visibleViewport case final rect? when widget.active)
                  TreeMinimap(
                    scene: scene,
                    selected: selected,
                    viewport: rect,
                    camera: transform,
                    onCenter: _panFromMinimap,
                  ),
              ],
            );
          },
        ),
      ),
    );
    return widget.foreground == null
        ? ClipRRect(borderRadius: BorderRadius.circular(18), child: canvas)
        : canvas;
  }

  Widget _interactiveTree(
    Size size,
    TreeProgressionChange? progression,
    int? planHovered,
  ) => MouseRegion(
    onHover: (event) => _hover(event.localPosition, event.position),
    onExit: (_) => hoverModel.clear(),
    child: GestureDetector(
      key: ObjectKey(transform),
      onTapUp: _select,
      onSecondaryTapUp: (event) => _detailsAt(event.localPosition),
      onLongPressStart: (event) => _detailsAt(event.localPosition),
      child: InteractiveViewer(
        key: const Key('passive-tree'),
        transformationController: transform,
        onInteractionStart: (_) {
          editorFocus.requestFocus();
          zoomAnimation.stop();
          hoverModel.clear();
        },
        onInteractionEnd: (details) {
          if (details.velocity != Velocity.zero || details.scaleVelocity != 0) {
            _treeMayHaveInertia = true;
          }
        },
        constrained: false,
        minScale: .08,
        maxScale: 12,
        boundaryMargin: const EdgeInsets.all(500),
        child: TreeJewelArtwork(
          scene: scene,
          report: widget.model.state.report!,
          child: CustomPaint(
            size: const Size.square(treeCanvasExtent),
            isComplex: true,
            painter: TreePainter(
              scene,
              selected,
              hovered,
              query,
              icons,
              transform,
              size,
              powerArtwork?.artwork.picture ?? artwork?.picture,
              hoverArtwork?.picture,
              power: powerVisible && !powerModel.state.stale
                  ? powerModel.state.report?.heat ?? const {}
                  : const {},
              ggg: _ggg,
              mode: widget.model.state.treeMode.luaValue,
              branchNames: {
                for (final e in scene.roots.entries)
                  e.key: translateGame(context, e.value.name),
              },
              branchTexts: {
                for (final e in scene.orbits.branches.entries)
                  e.key: translateGame(context, e.value.text),
              },
              hoverPath: hoverModel.state.preview?.route ?? const [],
              partialArtwork:
                  powerArtwork == null && widget.tree.partialArtwork,
              matches: _matchedIds(),
              progression: progression,
              planHovered: planHovered,
              planPath: _planPath,
              comparisonPaths: _comparisonPaths(),
            ),
          ),
        ),
      ),
    ),
  );

  void _panFromMinimap(Offset point) {
    zoomAnimation.stop();
    hoverModel.clear();
    _center(point, transform.value.getMaxScaleOnAxis(), animate: false);
    if (!_treeMayHaveInertia) return;
    // Инерцией управляет InteractiveViewer. Его оставшиеся кадры должны
    // перемещать старую камеру, пока Flutter заменяет виджет.
    final previous = transform..removeListener(_reportViewport);
    setState(() {
      _treeMayHaveInertia = false;
      transform = TransformationController(previous.value)
        ..addListener(_reportViewport);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
  }

  Widget _pointCounters() => TreePointCounters(
    widget.model.state.report!.points,
    mode: widget.model.state.treeMode,
    limits: [
      for (final key in pointKeys)
        widget.model.state.report!.stats['${key}Limit'] as int?,
    ],
    counts: (widget.model.state.report!.raw['pointCounts'] as List?)
        ?.cast<int>(),
    activeSet: widget.model.state.report!.weaponSet,
    onModeChanged:
        widget.model.state.busy ||
            !widget.model.engine.tools.contains('pob_tree_options')
        ? null
        : widget.model.selectTreeMode,
  );

  Widget _branchButtons(TreeNode? start) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ArtIconButton.material(
        Icons.home_outlined,
        label: 'К старту класса',
        onPressed: _focusAllocated,
      ),
      if (start != null)
        Flexible(
          child: TextButton.icon(
            key: const Key('tree-focus-ascendancy'),
            onPressed: _focusBranch,
            icon: const Icon(Icons.auto_awesome_outlined, size: 16),
            label: Text(
              translateGame(context, start.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
    ],
  );

  Widget _toolbar() => Row(
    children: [
      Expanded(
        child: TextField(
          key: const Key('tree-search'),
          onChanged: (value) => setState(() => query = value),
          onSubmitted: _focusMatch,
          decoration: const InputDecoration(
            hint: AppText('Найти узел'),
            prefixIcon: Padding(
              padding: EdgeInsets.all(13),
              child: SparkArt('icons/search', width: 17),
            ),
          ),
        ),
      ),
      const SizedBox(width: 6),
      _specPicker(),
      TreeClassButton(
        widget.model,
        showLabel:
            widget.tree.version == GameVersion.tree &&
            (viewport?.width ?? 0) > 600,
      ),
      ArtIconButton.material(
        Icons.alt_route_rounded,
        key: const Key('tree-path-toggle'),
        label: 'Сравнить пути',
        selected: pathModel.state.visible,
        onPressed: pathModel.state.visible || widget.model.canCompareTreePaths
            ? _toggleComparison
            : null,
      ),
      ArtIconButton.material(
        Icons.manage_search_rounded,
        key: const Key('node-power-toggle'),
        label: 'Найти узлы по характеристике',
        selected: powerVisible,
        onPressed: _togglePower,
      ),
      ArtIconButton('minus', label: 'Отдалить', onPressed: () => _zoom(.8)),
      ArtIconButton('plus', label: 'Приблизить', onPressed: () => _zoom(1.25)),
      ArtIconButton('fit', label: 'Показать всё дерево', onPressed: _fit),
    ],
  );

  Widget _specPicker() {
    final state = widget.model.state;
    final report = state.report!;
    final specs = report.treeSpecs;
    final selected = specs
        .where((spec) => spec.id == report.activeTreeSpec)
        .firstOrNull;
    if (selected == null ||
        specs.length < 2 ||
        !widget.model.engine.tools.contains('pob_tree_options')) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<int>(
      key: const Key('tree-spec-picker'),
      icon: const Icon(Icons.account_tree_outlined, size: 20),
      tooltip:
          '${translateUi(context, 'Набор дерева')} · ${_specTitle(selected)}',
      enabled: !state.busy && state.document?.stale == false,
      itemBuilder: (_) => [
        for (final spec in specs)
          CheckedPopupMenuItem(
            value: spec.id,
            checked: spec.id == selected.id,
            enabled: spec.id != selected.id,
            child: Text(_specTitle(spec)),
          ),
      ],
      onOpened: () => _chooseTreeSpec = widget.model.treeSpecSelection(),
      onCanceled: () => _chooseTreeSpec = null,
      onSelected: _selectTreeSpecFromMenu,
    );
  }

  void _selectTreeSpecFromMenu(int id) {
    final select = _chooseTreeSpec;
    _chooseTreeSpec = null;
    select?.call(id);
  }

  String _specTitle(({int id, String title}) spec) => spec.title.trim().isEmpty
      ? '${translateUi(context, 'Набор дерева')} ${spec.id}'
      : spec.title;

  void _togglePower() {
    setState(() => powerVisible = !powerVisible);
    if (powerVisible) {
      if (pathModel.state.visible) pathModel.toggle();
      if (powerModel.state.metrics.isEmpty) powerModel.load();
    } else {
      powerModel.cancel();
    }
  }

  void _toggleComparison() {
    if (!pathModel.state.visible && powerVisible) _togglePower();
    hoverModel.clear();
    pathModel.toggle();
  }

  void _focusTreeNode(int id) {
    editorFocus.requestFocus();
    final point = scene.points[id];
    if (point == null || viewport == null) return;
    setState(() {
      selected = id;
      _planPath = const [];
    });
    _center(point, 8);
  }

  void _focusPlanNode(TreeProgressionFocusRequested focus) {
    if (focus.path.isEmpty) {
      _focusTreeNode(focus.id);
      return;
    }
    _focusStage(focus.path.toSet());
    setState(() {
      selected = focus.id;
      _planPath = focus.path;
    });
  }

  void _focusStage(Set<int> ids, {bool animate = true}) {
    final size = viewport;
    if (size == null || size.isEmpty) return;
    final points = ids.map((id) => scene.points[id]).nonNulls;
    final first = points.firstOrNull;
    if (first == null) return;
    final bounds = points.fold(
      first & Size.zero,
      (bounds, point) => bounds.expandToInclude(point & Size.zero),
    );
    final scale = math.min(
      size.width / math.max(1.0, bounds.width),
      size.height / math.max(1.0, bounds.height),
    );
    hoverModel.clear();
    setState(() {
      selected = null;
      _planPath = const [];
    });
    _center(bounds.center, math.min(8.0, scale * .8), animate: animate);
  }

  void _scheduleMcpFocus(int id) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || viewport == null) return;
        final point = scene.points[id];
        if (point == null) return;
        setState(() => selected = id);
        _center(point, math.max(3, transform.value.getMaxScaleOnAxis()));
      });

  void _powerChanged(BuildContext context, NodePowerState state) {
    final generation = ++powerGeneration;
    hoverModel.clear();
    setState(() {
      powerArtwork?.dispose();
      powerArtwork = null;
    });
    if (!state.stale && state.report != null)
      _loadPowerArtwork(state.report!, generation);
  }

  Future<void> _loadPowerArtwork(NodePowerReport report, int generation) async {
    try {
      final scene = report.scene;
      if (scene == null) return;
      final loaded = await LoadedTreeArtwork.load(scene, report.images, icons);
      if (!mounted || generation != powerGeneration) {
        loaded.dispose();
        return;
      }
      setState(() => powerArtwork = loaded);
    } catch (error) {
      if (mounted && generation == powerGeneration) {
        setState(
          () => decodeError = 'Не удалось показать тепловую карту: $error',
        );
      }
    }
  }

  void _fit({bool animate = true}) {
    final size = viewport;
    if (size == null) return;
    final scale = size.shortestSide / treeCanvasExtent;
    _center(
      const Offset(treeCanvasExtent / 2, treeCanvasExtent / 2),
      scale,
      animate: animate,
    );
  }

  void _zoom(double factor) {
    final rect = _visibleViewport;
    if (rect == null) return;
    final center = rect.center;
    final value = transform.value;
    final scale = (value.getMaxScaleOnAxis() * factor).clamp(.08, 12.0);
    final point = transform.toScene(center);
    _center(point, scale);
  }

  void _zoomFrame() {
    if (zoomTween != null) transform.value = zoomTween!.value;
  }

  void _animateTo(Matrix4 target) {
    hoverModel.clear();
    zoomAnimation.stop();
    if (MediaQuery.disableAnimationsOf(context)) {
      transform.value = target;
      return;
    }
    zoomAnimation.duration = motionDuration(context, milliseconds: 450);
    zoomTween = Matrix4Tween(
      begin: transform.value.clone(),
      end: target,
    ).animate(CurvedAnimation(parent: zoomAnimation, curve: Spark.curve));
    zoomAnimation.forward(from: 0);
  }

  void _reportViewport() {
    final rect = _visibleViewport;
    final anchor = widget.tree.nodes.firstOrNull;
    if (rect == null || anchor == null) return;
    final origin = scene.points[anchor.id];
    if (origin == null) return;
    final a = (transform.toScene(rect.topLeft) - origin) / scene.scale;
    final b = (transform.toScene(rect.bottomRight) - origin) / scene.scale;
    widget.model.updateTreeViewport(
      widget.tree,
      math.Rectangle(
        anchor.x + a.dx,
        anchor.y + a.dy,
        b.dx - a.dx,
        b.dy - a.dy,
      ),
    );
  }

  void _keepViewport(TreeScene previous, TreeScene next) {
    final rect = _visibleViewport;
    if (rect == null) return;
    final anchor = next.tree.nodes.first.id;
    final center = transform.toScene(rect.center);
    final ratio = next.scale / previous.scale;
    final point =
        next.points[anchor]! + (center - previous.points[anchor]!) * ratio;
    final zoom = (transform.value.getMaxScaleOnAxis() / ratio).clamp(.08, 12.0);
    zoomAnimation.stop();
    _center(point, zoom, animate: false);
  }

  void _focusAllocated() {
    final size = viewport;
    if (size == null) return;
    final root = _root(widget.tree);
    final node = widget.tree.nodes.where((node) => node.id == root).firstOrNull;
    if (node == null) {
      _fit();
      return;
    }
    final point = scene.points[node.id]!;
    if (widget.tree.version == GameVersion.tree &&
        widget.tree.original == null) {
      // Старт и первые развилки класса остаются в поле зрения.
      final shift = Offset.fromDirection(
        (point - scene.center).direction,
        size.shortestSide * .055,
      );
      _center(point + shift, 4.8, animate: false);
      return;
    }
    final zoom = widget.tree.original == null
        ? 3.2
        : (size.shortestSide / 130).clamp(2.0, 5.0);
    _center(point, zoom, animate: false);
  }

  int? _root(TreeGeometry tree) => tree.nodes
      .where((node) => node.allocated && node.kind == 'ClassStart')
      .firstOrNull
      ?.id;

  void _focusMatch(String submitted) {
    final value = submitted.trim();
    if (value.isEmpty) return;
    final node =
        scene.nodes[int.tryParse(value)] ??
        widget.tree.nodes.where((node) => _matches(node, value)).firstOrNull;
    if (node == null) return;
    final selection = pathModel.state;
    if (selection.visible &&
        selection.first != node.id &&
        selection.second != node.id) {
      pathModel.pick(node);
    }
    setState(() => selected = node.id);
    _center(scene.points[node.id]!, widget.tree.original == null ? 4 : 8);
  }

  bool _matches(TreeNode node, [String? text]) {
    final value = text ?? query;
    return node.matches(value) ||
        translateGame(
          context,
          node.name,
        ).toLowerCase().contains(value.trim().toLowerCase());
  }

  Set<int> _matchedIds() => query.trim().isEmpty
      ? const {}
      : widget.tree.nodes.where(_matches).map((node) => node.id).toSet();

  void _center(Offset point, double scale, {bool animate = true}) {
    final rect = _visibleViewport;
    if (rect == null) return;
    final target = Matrix4.diagonal3Values(scale, scale, scale)
      ..setTranslationRaw(
        rect.center.dx - point.dx * scale,
        rect.center.dy - point.dy * scale,
        0,
      );
    if (animate)
      _animateTo(target);
    else
      transform.value = target;
  }

  void _select(TapUpDetails event) {
    final portrait = scene.portraitAt(transform.toScene(event.localPosition));
    if (portrait != null && _overview) {
      _focusPortrait(portrait);
      return;
    }
    final id = _hit(event.localPosition);
    if (id == null && portrait != null) {
      _focusPortrait(portrait);
      return;
    }
    setState(() => selected = id);
    hoverModel.clear();
    final node = scene.nodes[id];
    if (node == null || widget.model.state.busy) return;
    if (pathModel.state.visible) {
      pathModel.pick(node);
      return;
    }
    if (node.preview) {
      TreeClassButton.preview(
        context,
        widget.model,
        scene.roots[node.portrait]!.name,
      );
      return;
    }
    if ({'ClassStart', 'AscendClassStart'}.contains(node.kind)) return;
    _selectNode(node);
  }

  Future<void> _selectNode(TreeNode node) async {
    editorFocus.requestFocus();
    if (node.kind == 'Mastery') {
      showTreeMastery(context, widget.model, node);
      return;
    }
    try {
      final attribute =
          node.isAttribute ?? await widget.model.isAttributeNode(node.id);
      if (!mounted || widget.model.state.busy) return;
      if (attribute) {
        sparkDialog<void>(context, _NodeDialog(widget.model, node));
      } else if (_usesSharedTree(widget.model, node)) {
        await showWorkshopTreePreview(context, widget.model, node);
      } else {
        widget.model.treeAction(node.id, node.allocated);
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: AppText('Не удалось прочитать узел: $error')),
        );
    }
  }

  void _detailsAt(Offset point) {
    final node = scene.nodes[_hit(point)];
    if (node == null || widget.model.state.busy) return;
    if (pathModel.state.visible) {
      pathModel.pick(node);
      return;
    }
    if (node.kind == 'Mastery') {
      showTreeMastery(context, widget.model, node);
    } else {
      sparkDialog<void>(context, _NodeDialog(widget.model, node));
    }
  }

  void _hover(Offset local, Offset global) {
    if (widget.model.state.busy) return;
    final id = _hit(local, hover: true);
    if (hoverModel.state.id == id) return;
    mouse = global;
    hoverModel.hover(id);
  }

  void _hoverChanged(BuildContext context, TreeHoverState state) {
    final generation = ++previewGeneration;
    setState(() {
      hovered = state.id;
      hoverArtwork?.dispose();
      hoverArtwork = null;
    });
    if (state.id == null) {
      tooltipPortal.hide();
      return;
    }
    tooltipPortal.show();
    if (state.preview case final preview?) _loadPreview(preview, generation);
  }

  Future<void> _loadPreview(NodePreview preview, int generation) async {
    try {
      for (final entry in preview.images.entries) {
        if (icons.containsKey(entry.key) || extraImages.containsKey(entry.key))
          continue;
        final image = await decodeTreeImage(entry.value);
        if (!_previewIsCurrent(generation)) {
          image.dispose();
          return;
        }
        extraImages[entry.key] = image;
      }
      _recordPreview(preview, generation);
    } catch (error) {
      if (_previewIsCurrent(generation))
        setState(() => decodeError = 'Не удалось показать подсветку: $error');
    }
  }

  bool _previewIsCurrent(int generation) =>
      mounted && generation == previewGeneration;

  void _recordPreview(NodePreview preview, int generation) {
    final scene = preview.scene;
    if (!_previewIsCurrent(generation) || scene == null) return;
    setState(() {
      hoverArtwork?.dispose();
      hoverArtwork = OriginalTreeArtwork(scene, {...icons, ...extraImages});
    });
  }

  Widget _tooltip(BuildContext context) {
    final name = scene.nodes[hoverModel.state.id]?.name ?? '';
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: NodeTooltipLayout(overlay.globalToLocal(mouse)),
        child: IgnorePointer(
          child: TreeHoverCard(
            key: const Key('node-tooltip'),
            title: name,
            state: hoverModel.state,
          ),
        ),
      ),
    );
  }

  double _hitRadius(int id, double minimum) {
    if (_ggg == null) return minimum;
    final width = switch (scene.nodes[id]?.kind) {
      'Normal' => 51,
      'Keystone' => 110,
      'AscendNotable' => 103,
      'AscendNormal' => 80,
      'AscendClassStart' => 45,
      _ => 76,
    };
    return math.max(minimum, width * scene.scale);
  }

  bool get _overview =>
      scene.branchBounds.isNotEmpty &&
      transform.value.getMaxScaleOnAxis() *
              scene.branchBounds.values.first.width <
          115;

  int? _hit(Offset localPosition, {bool hover = false}) {
    final point = transform.toScene(localPosition);
    final root = _overview ? scene.roots[scene.portraitAt(point)]?.id : null;
    if (root != null && !hover) return root;
    final radius = (_overview ? 3 : 12) / transform.value.getMaxScaleOnAxis();
    final hits =
        scene.points.entries
            .where(
              (entry) =>
                  (entry.value - point).distance <
                  _hitRadius(entry.key, radius),
            )
            .toList()
          ..sort(
            (a, b) => (a.value - point).distance.compareTo(
              (b.value - point).distance,
            ),
          );
    return hits.firstOrNull?.key ?? root;
  }
}

bool _usesSharedTree(WorkshopCubit model, TreeNode node) =>
    model.hasSharedTree &&
    const {
      'Normal',
      'Notable',
      'Keystone',
      'Socket',
      'AscendNormal',
      'AscendNotable',
    }.contains(node.kind);

class _NodeDialog extends StatefulWidget {
  const _NodeDialog(this.model, this.node);
  final WorkshopCubit model;
  final TreeNode node;
  @override
  State<_NodeDialog> createState() => _NodeDialogState();
}

class _NodeDialogState extends State<_NodeDialog> {
  late final details = _load();
  int? attribute;
  Future<({List<String> lines, List<JsonMap> attributes})> _load() async {
    final tooltip = await widget.model.nodeTooltip(widget.node.id);
    final node = widget.node.isAttribute == false
        ? const <String, dynamic>{}
        : await widget.model.readTreeNode(widget.node.id);
    final attributes = jsonRows(node['attributeOptions']);
    final index = attributes.indexWhere(
      (option) => option['name'] == widget.node.name,
    );
    if (index >= 0) attribute = index + 1;
    return (
      lines: NodePreview(tooltip: tooltip).lines
          .map((line) => cleanPoB('${line['text'] ?? ''}'))
          .where((line) => line.isNotEmpty && line != widget.node.name)
          .toList(),
      attributes: attributes,
    );
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<({List<String> lines, List<JsonMap> attributes})>(
        future: details,
        builder: (context, snapshot) => AlertDialog(
          title: AppText(widget.node.name, game: true),
          content: SizedBox(
            width: 470,
            child: SingleChildScrollView(child: _content(snapshot)),
          ),
          actions: [
            const DialogCloseButton(label: 'Закрыть'),
            if (_canEditJewel)
              TextButton(
                key: const Key('tree-open-jewel'),
                onPressed: _editJewel,
                child: const AppText('Самоцвет'),
              ),
            if (widget.node.allocated &&
                snapshot.data?.attributes.isNotEmpty == true)
              TextButton(
                onPressed: _refund,
                child: const AppText('Вернуть очко'),
              ),
            if (snapshot.hasData &&
                !widget.node.preview &&
                !{'ClassStart', 'AscendClassStart'}.contains(widget.node.kind))
              FilledButton(
                onPressed: _canApply(snapshot.data!.attributes)
                    ? () => _apply(snapshot.data!.attributes)
                    : null,
                child: AppText(_actionLabel(snapshot.data!.attributes)),
              ),
          ],
        ),
      );
  Widget _content(
    AsyncSnapshot<({List<String> lines, List<JsonMap> attributes})> snapshot,
  ) {
    if (snapshot.hasError)
      return AppText('Не удалось прочитать узел: ${snapshot.error}');
    if (!snapshot.hasData)
      return const SizedBox(
        height: 90,
        child: Center(child: CircularProgressIndicator()),
      );
    final (:lines, :attributes) = snapshot.data!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ...lines.map(
          (line) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppText(line, game: true),
          ),
        ),
        if (attributes.isNotEmpty)
          AttributePicker(
            options: attributes,
            value: attribute,
            onChanged: (value) => setState(() => attribute = value),
          ),
      ],
    );
  }

  bool get _canEditJewel =>
      widget.node.allocated &&
      widget.node.kind == 'Socket' &&
      widget.model.canEditSharedJewel;

  Future<void> _editJewel() async {
    final applied = await showWorkshopJewelDialog(
      context,
      widget.model,
      widget.node,
    );
    if (mounted && applied == true) Navigator.pop(context);
  }

  bool get _usesSharedSession => _usesSharedTree(widget.model, widget.node);

  bool _canApply(List<JsonMap> attributes) =>
      !widget.model.state.busy && (attributes.isEmpty || attribute != null);

  String _actionLabel(List<JsonMap> attributes) {
    if (_usesSharedSession) return 'Предпросмотр';
    if (!widget.node.allocated) return 'Выбрать путь';
    return attributes.isEmpty ? 'Вернуть узел' : 'Применить';
  }

  Future<void> _refund() async {
    if (_usesSharedSession) {
      await _previewSharedEdit(action: EngineTreeAction.refund);
      return;
    }
    widget.model.treeAction(widget.node.id, true);
    Navigator.pop(context);
  }

  Future<void> _apply(List<JsonMap> attributes) async {
    if (_usesSharedSession) {
      await _previewSelection(attributes);
      return;
    }
    widget.model.treeAction(
      widget.node.id,
      widget.node.allocated,
      attribute: attribute,
    );
    Navigator.pop(context);
  }

  Future<void> _previewSelection(List<JsonMap> options) async {
    if (options.isEmpty) {
      await _previewSharedEdit();
      return;
    }
    final name = options[attribute! - 1]['name'] as String;
    final selected = EnginePassiveAttribute.parse(name.toLowerCase());
    final action = widget.node.allocated
        ? EngineTreeAction.setAttribute
        : EngineTreeAction.allocate;
    await _previewSharedEdit(action: action, attribute: selected);
  }

  Future<void> _previewSharedEdit({
    EngineTreeAction? action,
    EnginePassiveAttribute? attribute,
  }) async {
    final applied = await showWorkshopTreePreview(
      context,
      widget.model,
      widget.node,
      action: action,
      attribute: attribute,
    );
    if (mounted && applied == true) Navigator.pop(context);
  }
}
