import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/mcp_editor_gateway.dart';
import '../domain/build_report.dart';

class McpUiInput {
  McpUiInput(this.surface, this.onPoint);
  final GlobalKey surface;
  final void Function(Offset point, {required bool held}) onPoint;
  static const _device = -7202;
  final _clock = Stopwatch()..start();
  int _pointer = 100000;
  static const operations = [
    'tap',
    'doubleTap',
    'longPress',
    'drag',
    'scroll',
    'hover',
    'press',
    'move',
    'release',
    'cancel',
  ];
  ({int id, int buttons})? _held;
  bool _running = false;
  int _generation = 0;
  Offset? _last;
  int _view = 0;

  Never _invalid() => throw const McpEditorFault(
    'INVALID_ARGUMENTS',
    'Действие или его параметры недоступны.',
  );

  Offset _point(Object? value) {
    final box = surface.currentContext?.findRenderObject() as RenderBox?;
    if (value case {'x': final num x, 'y': final num y}
        when x.isFinite && y.isFinite && box != null) {
      final point = Offset(x.toDouble(), y.toDouble());
      if ((Offset.zero & box.size).contains(point))
        return box.localToGlobal(point);
    }
    return _invalid();
  }

  void _send(PointerEvent event) {
    final context = surface.currentContext;
    if (context == null) return;
    final box = context.findRenderObject() as RenderBox;
    _view = View.of(context).viewId;
    final binding = GestureBinding.instance;
    if (_last == null) {
      binding.handlePointerEvent(
        PointerAddedEvent(
          kind: PointerDeviceKind.mouse,
          device: _device,
          viewId: _view,
          position: event.position,
          timeStamp: _clock.elapsed,
        ),
      );
    }
    _last = event.position;
    onPoint(box.globalToLocal(event.position), held: _held != null);
    binding.handlePointerEvent(
      event.copyWith(device: _device, viewId: _view, timeStamp: _clock.elapsed),
    );
  }

  void removeMouse() {
    _generation++;
    _cancel();
    final position = _last;
    if (position == null) return;
    _last = null;
    GestureBinding.instance.handlePointerEvent(
      PointerRemovedEvent(
        device: _device,
        viewId: _view,
        kind: PointerDeviceKind.mouse,
        position: position,
        timeStamp: _clock.elapsed,
      ),
    );
  }

  Future<void> gesture(JsonMap args) async {
    if (_running)
      throw const McpEditorFault('APP_BUSY', 'Дождитесь окончания жеста MCP.');
    _running = true;
    try {
      await _withKeys(
        jsonStrings(args['modifiers']).map(_key),
        () => _gesture(args),
      );
    } finally {
      _running = false;
    }
  }

  Future<void> _gesture(JsonMap args) async {
    final operation = args['operation'];
    if (operation == 'cancel') {
      _cancel();
      return;
    }
    if (operation == 'release') {
      _release(args['from'] == null ? _last : _point(args['from']));
      return;
    }
    final from = _point(args['from']);
    if (operation == 'move') return _move(from);
    if (operation == 'scroll') return _scroll(from, args['value']);
    if (_held != null)
      throw const McpEditorFault('APP_BUSY', 'Сначала отпустите кнопку MCP.');
    if (operation == 'hover') {
      _send(PointerHoverEvent(position: from, kind: PointerDeviceKind.mouse));
      return;
    }
    await _buttonGesture(args, from);
  }

  void _scroll(Offset from, Object? value) {
    if (value case {'x': final num x, 'y': final num y}
        when x.isFinite && y.isFinite) {
      _send(
        PointerScrollEvent(
          position: from,
          scrollDelta: Offset(x.toDouble(), y.toDouble()),
        ),
      );
      return;
    }
    _invalid();
  }

  Future<void> _buttonGesture(JsonMap args, Offset from) async {
    final buttons = switch (args['button']) {
      null || 'primary' => kPrimaryMouseButton,
      'secondary' => kSecondaryMouseButton,
      _ => _invalid(),
    };
    final operation = args['operation'];
    if (operation == 'press') return _down(from, buttons);
    if (!const {'tap', 'doubleTap', 'longPress', 'drag'}.contains(operation))
      _invalid();
    final to = operation == 'drag' ? _point(args['to']) : from;
    final generation = _generation;
    _down(from, buttons);
    try {
      if (operation == 'longPress')
        await Future<void>.delayed(const Duration(milliseconds: 650));
      if (operation == 'drag') await _drag(from, to);
    } finally {
      if (_held != null) _release(null);
    }
    if (operation == 'doubleTap') {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (generation != _generation) return;
      _down(from, buttons);
      _release(null);
    }
  }

  void _down(Offset point, int buttons) {
    final id = _pointer++;
    _held = (id: id, buttons: buttons);
    _send(
      PointerDownEvent(
        pointer: id,
        position: point,
        buttons: buttons,
        kind: PointerDeviceKind.mouse,
      ),
    );
  }

  void _move(Offset point) {
    final held = _held;
    if (held == null) _invalid();
    _send(
      PointerMoveEvent(
        pointer: held.id,
        position: point,
        delta: point - _last!,
        buttons: held.buttons,
        kind: PointerDeviceKind.mouse,
      ),
    );
  }

  void _release(Offset? point) {
    final held = _held;
    if (held == null) _invalid();
    if (point != null && point != _last) _move(point);
    _held = null;
    _send(
      PointerUpEvent(
        pointer: held.id,
        position: _last!,
        kind: PointerDeviceKind.mouse,
      ),
    );
  }

  void _cancel() {
    final held = _held;
    if (held == null) return;
    _held = null;
    _send(
      PointerCancelEvent(
        pointer: held.id,
        position: _last!,
        kind: PointerDeviceKind.mouse,
      ),
    );
  }

  Future<void> _drag(Offset from, Offset to) async {
    for (var i = 1; i <= 20 && _held != null; i++) {
      _move(Offset.lerp(from, to, i / 20)!);
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  LogicalKeyboardKey _key(Object? name) {
    const keys = {
      'tab': LogicalKeyboardKey.tab,
      'enter': LogicalKeyboardKey.enter,
      'escape': LogicalKeyboardKey.escape,
      'space': LogicalKeyboardKey.space,
      'backspace': LogicalKeyboardKey.backspace,
      'delete': LogicalKeyboardKey.delete,
      'arrowLeft': LogicalKeyboardKey.arrowLeft,
      'arrowRight': LogicalKeyboardKey.arrowRight,
      'arrowUp': LogicalKeyboardKey.arrowUp,
      'arrowDown': LogicalKeyboardKey.arrowDown,
      'home': LogicalKeyboardKey.home,
      'end': LogicalKeyboardKey.end,
      'pageUp': LogicalKeyboardKey.pageUp,
      'pageDown': LogicalKeyboardKey.pageDown,
      'control': LogicalKeyboardKey.controlLeft,
      'shift': LogicalKeyboardKey.shiftLeft,
      'alt': LogicalKeyboardKey.altLeft,
      'meta': LogicalKeyboardKey.metaLeft,
    };
    if (keys[name] case final key?) return key;
    if (name is String && RegExp(r'^[\x20-\x7e]$').hasMatch(name))
      return LogicalKeyboardKey(name.toLowerCase().codeUnitAt(0));
    if (name is String && RegExp(r'^f([1-9]|1\d|2[0-4])$').hasMatch(name))
      return LogicalKeyboardKey(
        LogicalKeyboardKey.f1.keyId + int.parse(name.substring(1)) - 1,
      );
    return _invalid();
  }

  Future<void> key(JsonMap args) => _withKeys([
    ...jsonStrings(args['modifiers']).map(_key),
    _key(args['key']),
  ], () {});

  Future<void> _withKeys(
    Iterable<LogicalKeyboardKey> keys,
    FutureOr<void> Function() action,
  ) async {
    final keyboard = HardwareKeyboard.instance;
    final pressed = <LogicalKeyboardKey>[];
    try {
      for (final key in keys.toSet()) {
        if (keyboard.logicalKeysPressed.contains(key)) continue;
        pressed.add(key);
        _keyEvent(
          KeyDownEvent(
            physicalKey: PhysicalKeyboardKey(key.keyId),
            logicalKey: key,
            timeStamp: Duration.zero,
          ),
        );
      }
      await action();
    } finally {
      for (final key in pressed.reversed) {
        _keyEvent(
          KeyUpEvent(
            physicalKey: PhysicalKeyboardKey(key.keyId),
            logicalKey: key,
            timeStamp: Duration.zero,
          ),
        );
      }
    }
  }

  void _keyEvent(KeyEvent event) {
    ServicesBinding.instance.platformDispatcher.onKeyData?.call(
      ui.KeyData(
        type: event is KeyDownEvent ? ui.KeyEventType.down : ui.KeyEventType.up,
        physical: event.physicalKey.usbHidUsage,
        logical: event.logicalKey.keyId,
        character: null,
        timeStamp: event.timeStamp,
        synthesized: true,
      ),
    );
  }
}
