import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mcp_editor_gateway.dart';
import '../domain/build_report.dart';
import 'mcp_pointer.dart';
import 'mcp_ui_input.dart';

class McpUiDriver {
  McpUiDriver(this.navigator);
  final GlobalKey<NavigatorState> navigator;
  final surface = GlobalKey();
  final pointer = McpPointer();
  late final input = McpUiInput(surface, pointer.show);
  SemanticsHandle? _handle;
  int _snapshot = 0;
  final _nodes =
      <int, ({SemanticsNode node, SemanticsOwner owner, Rect? bounds})>{};
  String? _fingerprint;
  bool _disposed = false;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    input.removeMouse();
    pointer.dispose();
    _handle?.dispose();
    _handle = null;
    _nodes.clear();
  }

  Future<JsonMap> snapshot() async {
    _handle ??= SemanticsBinding.instance.ensureSemantics();
    await _frame();
    var state = _read();
    for (
      var i = 0;
      i < 30 && WidgetsBinding.instance.transientCallbackCount > 0;
      i++
    ) {
      final previous = state['snapshotId'];
      await _frame();
      state = _read();
      if (state['snapshotId'] == previous) break;
    }
    return state;
  }

  JsonMap _read() {
    _nodes.clear();
    final rows = <JsonMap>[];
    final context = surface.currentContext;
    final box = context?.findRenderObject() as RenderBox?;
    final viewport = box == null ? null : Offset.zero & box.size;
    _readNodes(rows, box, viewport);
    final size = viewport == null
        ? null
        : {'width': viewport.width, 'height': viewport.height};
    final dialogOpen = navigator.currentState?.canPop() ?? false;
    final fingerprint = jsonEncode([rows, size, dialogOpen]);
    if (_fingerprint != fingerprint) {
      _fingerprint = fingerprint;
      _snapshot++;
    }
    return {
      'snapshotId': _snapshot,
      'dialogOpen': dialogOpen,
      if (size != null) 'viewport': size,
      'nodes': rows,
    };
  }

  void _readNodes(List<JsonMap> rows, RenderBox? box, Rect? viewport) {
    final context = surface.currentContext;
    final window = context == null ? null : View.of(context);
    for (final view in RendererBinding.instance.renderViews) {
      if (window != null && view.flutterView != window) continue;
      final owner = view.owner?.semanticsOwner;
      final root = owner?.rootSemanticsNode;
      if (owner == null || root == null) continue;
      final toSurface = box == null
          ? null
          : Matrix4.tryInvert(box.getTransformTo(null));
      final scale = 1 / view.configuration.devicePixelRatio;
      toSurface?.scaleByDouble(scale, scale, 1, 1);
      _collect(root, owner, rows, null, toSurface, viewport);
    }
  }

  void _collect(
    SemanticsNode node,
    SemanticsOwner owner,
    List<JsonMap> rows,
    int? parent,
    Matrix4? parentTransform,
    Rect? clip,
  ) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.isHidden) return;
    final transform = parentTransform?.clone();
    if (node.transform case final matrix?) transform?.multiply(matrix);
    if (node.parentPaintClipRect case final parentClip?
        when transform != null) {
      clip = clip?.intersect(MatrixUtils.transformRect(transform, parentClip));
    }
    final rect = transform == null
        ? null
        : clip?.intersect(MatrixUtils.transformRect(transform, node.rect));
    final bounds = rect != null && rect.isFinite && !rect.isEmpty ? rect : null;
    _nodes[node.id] = (node: node, owner: owner, bounds: bounds);
    rows.add({
      'id': node.id,
      'parent': parent,
      if (bounds != null)
        'bounds': {
          'left': bounds.left,
          'top': bounds.top,
          'right': bounds.right,
          'bottom': bounds.bottom,
        },
      'label': data.label,
      'value': data.flagsCollection.isObscured ? '' : data.value,
      'hint': data.hint,
      'tooltip': data.tooltip,
      'textField': data.flagsCollection.isTextField,
      'readOnly': data.flagsCollection.isReadOnly,
      'enabled': data.flagsCollection.isEnabled.name,
      'checked': data.flagsCollection.isChecked.name,
      'selected': data.flagsCollection.isSelected.name,
      'expanded': data.flagsCollection.isExpanded.name,
      'customActions': [
        for (final id in data.customSemanticsActionIds ?? const <int>[])
          {'id': id, 'label': CustomSemanticsAction.getAction(id)?.label},
      ],
      'actions': [
        for (final action in SemanticsAction.values)
          if (data.hasAction(action)) action.name,
      ],
    });
    node.visitChildren((child) {
      _collect(child, owner, rows, node.id, transform, clip);
      return true;
    });
  }

  Future<JsonMap> perform(JsonMap args) async {
    await _checkSnapshot(args);
    final id = args['nodeId'];
    final target = _nodes[id];
    if (target == null) {
      throw const McpEditorFault(
        'UI_ELEMENT_GONE',
        'Элемент интерфейса больше недоступен.',
      );
    }
    final node = target.node;
    final action = SemanticsAction.values
        .where((a) => a.name == args['operation'])
        .firstOrNull;
    if (action == null || !node.getSemanticsData().hasAction(action)) {
      throw const McpEditorFault(
        'ACTION_UNAVAILABLE',
        'Действие или его параметры недоступны.',
      );
    }
    final argument = _argument(action, args, node);
    if (target.bounds case final bounds?) pointer.show(bounds.center);
    target.owner.performAction(node.id, action, argument);
    await _frame();
    return snapshot();
  }

  Future<void> _checkSnapshot(JsonMap args) async {
    await snapshot();
    if (args['snapshotId'] != _snapshot) {
      throw const McpEditorFault(
        'STALE_UI',
        'Состояние интерфейса устарело. Запросите snapshot заново.',
      );
    }
  }

  Future<JsonMap> interact(JsonMap args) async {
    await _checkSnapshot(args);
    if (args['action'] == 'gesture') {
      await input.gesture(args);
    } else {
      await input.key(args);
    }
    await _frame();
    return snapshot();
  }

  Future<JsonMap> screenshot() async {
    for (
      var i = 0;
      i < 30 && WidgetsBinding.instance.transientCallbackCount > 0;
      i++
    ) {
      await _frame();
    }
    final state = await snapshot();
    final boundary =
        surface.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null)
      throw const McpEditorFault('UNAVAILABLE', 'Интерфейс не подключён.');
    final image = await boundary.toImage();
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return {...state, '_image': base64Encode(data!.buffer.asUint8List())};
    } finally {
      image.dispose();
    }
  }

  Object? _argument(SemanticsAction action, JsonMap args, SemanticsNode node) {
    final value = args['value'];
    return switch (action) {
      SemanticsAction.setText => _textArgument(value),
      SemanticsAction.setSelection => _selection(
        value,
        node.getSemanticsData().value.length,
      ),
      SemanticsAction.scrollToOffset => _offset(value),
      SemanticsAction.customAction => _customArgument(value, node),
      _ when action.name.startsWith('moveCursor') => value == true,
      _ => value,
    };
  }

  String _textArgument(Object? value) => switch (value) {
    final String text => text,
    _ => throw const McpEditorFault(
      'INVALID_ARGUMENTS',
      'Действие или его параметры недоступны.',
    ),
  };

  Float64List _offset(Object? value) => switch (value) {
    {'x': final num x, 'y': final num y} when x.isFinite && y.isFinite =>
      Float64List.fromList([x.toDouble(), y.toDouble()]),
    _ => throw const McpEditorFault(
      'INVALID_ARGUMENTS',
      'Действие или его параметры недоступны.',
    ),
  };

  Object? _customArgument(Object? value, SemanticsNode node) {
    if ((node.getSemanticsData().customSemanticsActionIds ?? []).contains(
      value,
    )) {
      return value;
    }
    throw const McpEditorFault(
      'INVALID_ARGUMENTS',
      'Действие или его параметры недоступны.',
    );
  }

  JsonMap _selection(Object? value, int length) {
    if (value case {'base': final int base, 'extent': final int extent}
        when base >= 0 && extent >= 0 && base <= length && extent <= length) {
      return {'base': base, 'extent': extent};
    }
    throw const McpEditorFault(
      'INVALID_ARGUMENTS',
      'Действие или его параметры недоступны.',
    );
  }

  Future<JsonMap> closeDialog({bool discard = false}) async {
    final state = navigator.currentState;
    if (state == null || !state.canPop()) return {'closed': false};
    await snapshot();
    final input = _nodes.values.any((target) {
      final flags = target.node.getSemanticsData().flagsCollection;
      return flags.isTextField && !flags.isReadOnly;
    });
    if (input && !discard) {
      throw const McpEditorFault(
        'DIALOG_INPUT',
        'Укажите discard=true для отмены ввода или сохраните форму.',
      );
    }
    await state.maybePop();
    await _frame();
    return snapshot();
  }

  Future<void> _frame() async {
    WidgetsBinding.instance.scheduleFrame();
    await WidgetsBinding.instance.endOfFrame;
  }
}
