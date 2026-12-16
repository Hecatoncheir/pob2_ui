import 'package:material_ui/material_ui.dart';

import 'build_charts.dart';
import 'core/spark_theme.dart';

/// Отклонение от середины. Знак также остаётся в числовой подписи строки.
class ComparisonBar extends StatelessWidget {
  const ComparisonBar(this.fraction, {super.key});
  final double fraction;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 12,
    child: LayoutBuilder(
      builder: (context, box) {
        final center = box.maxWidth / 2;
        final length = center * fraction.abs().clamp(0, 1);
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(height: 4, color: Spark.of(context).line),
            Positioned(
              left: fraction < 0 ? center - length : center,
              width: length,
              height: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: chartColor(context, fraction < 0 ? 3 : 2),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Container(width: 1.5, height: 9, color: Spark.of(context).muted),
          ],
        );
      },
    ),
  );
}
