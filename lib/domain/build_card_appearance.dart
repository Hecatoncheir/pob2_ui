import 'build_report.dart';

enum BuildCardIcon { gem, sword, shield, bow, fire, frost, lightning, minion }

enum BuildCardColor {
  none(null, 'Без подсветки'),
  darkBrown(0xFF4B402E, 'Тёмно-коричневый'),
  darkRed(0xFF742E2E, 'Тёмно-красный'),
  darkPink(0xFF62405A, 'Тёмно-розовый'),
  darkPurple(0xFF513C64, 'Тёмно-фиолетовый'),
  darkBlue(0xFF46466F, 'Тёмно-синий'),
  darkGreen(0xFF3E633E, 'Тёмно-зелёный'),
  darkOlive(0xFF6E7948, 'Тёмно-оливковый'),
  gold(0xFF9A7B3C, 'Золотой'),
  darkGray(0xFF575757, 'Тёмно-серый'),
  brown(0xFF7D5732, 'Коричневый'),
  red(0xFF7E3939, 'Красный'),
  pink(0xFF814D75, 'Розовый'),
  purple(0xFF614979, 'Фиолетовый'),
  blue(0xFF555588, 'Синий'),
  green(0xFF448244, 'Зелёный'),
  olive(0xFF7C8757, 'Оливковый'),
  ochre(0xFF877B45, 'Охристый'),
  gray(0xFF666666, 'Серый'),
  lightBrown(0xFF7E6246, 'Светло-коричневый'),
  lightRed(0xFF954748, 'Светло-красный'),
  lightPink(0xFF965C87, 'Светло-розовый'),
  lightPurple(0xFF8361A5, 'Светло-фиолетовый'),
  lightBlue(0xFF676799, 'Светло-синий'),
  lightGreen(0xFF589259, 'Светло-зелёный'),
  lightOlive(0xFFA1A57B, 'Светло-оливковый'),
  lightOchre(0xFF9D9366, 'Светло-охристый'),
  lightGray(0xFF7C7C7C, 'Светло-серый'),
  teal(0xFF47A89D, 'Бирюзовый');

  const BuildCardColor(this.argb, this.label);

  final int? argb;
  final String label;

  static final List<BuildCardColor> palette = List.unmodifiable(
    values.where((color) => color != none && color != teal),
  );
}

final class BuildCardAppearance {
  const BuildCardAppearance({
    this.icon = BuildCardIcon.gem,
    this.color = BuildCardColor.none,
  });

  factory BuildCardAppearance.fromJson(JsonMap json) => BuildCardAppearance(
    icon: _icons[json['icon']] ?? BuildCardIcon.gem,
    color: _colors[json['color']] ?? BuildCardColor.none,
  );

  static final _icons = BuildCardIcon.values.asNameMap();
  static final _colors = BuildCardColor.values.asNameMap();

  final BuildCardIcon icon;
  final BuildCardColor color;

  bool get isDefault => this == const BuildCardAppearance();

  Map<String, String> toJson() => {'icon': icon.name, 'color': color.name};

  @override
  bool operator ==(Object other) =>
      other is BuildCardAppearance &&
      other.icon == icon &&
      other.color == color;

  @override
  int get hashCode => Object.hash(icon, color);
}
