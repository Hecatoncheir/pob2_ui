import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Передаём фактический цвет после выбора системной или явной темы.
class WindowFrame extends StatefulWidget {
  const WindowFrame({super.key, required this.child});
  final Widget child;

  @override
  State<WindowFrame> createState() => _WindowFrameState();
}

class _WindowFrameState extends State<WindowFrame> {
  static const _window = OptionalMethodChannel('pob2_ui/window');
  int? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    // В младших 24 битах RGB, бит 24 задаёт контраст кнопок заголовка.
    final value =
        (theme.scaffoldBackgroundColor.toARGB32() & 0xffffff) |
        (theme.brightness == Brightness.dark ? 0x1000000 : 0);
    if (_last == value) return;
    _last = value;
    _apply(value);
  }

  Future<void> _apply(int value) async {
    try {
      await _window.invokeMethod<void>('setFrame', value);
    } on PlatformException catch (error) {
      debugPrint('Не удалось изменить оформление окна. $error');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
