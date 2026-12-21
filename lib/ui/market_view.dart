import 'package:material_ui/material_ui.dart';

import '../domain/market_book.dart';
import 'core/app_text.dart';
import 'core/panels.dart';
import 'market_dialog.dart';
import 'market_price_panel.dart';
import 'shell_bloc.dart';
import 'workshop_cubit.dart';

class MarketView extends StatelessWidget {
  const MarketView(this.model, this.shell, {super.key});
  final WorkshopCubit model;
  final ShellBloc shell;

  @override
  Widget build(BuildContext context) {
    if (!model.ready) {
      return EmptyPanel(
        title: 'Рынок',
        message: 'Подключите PoB2Engine, чтобы загружать цены и сравнивать предметы.',
        action: FilledButton(
          onPressed: () => shell.add(const PageSelected(AppPage.components)),
          child: const AppText('Открыть PoB2Engine'),
        ),
      );
    }
    if (model.state.library.active == null) return _overview(context);
    final repo = model.marketRepository();
    return MarketWorkspace(
      model,
      repo,
      key: ValueKey((repo.build, repo.league)),
    );
  }

  Widget _overview(BuildContext context) {
    final repo = model.marketOverview();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        AppText(
          'Рынок · ${repo.league}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const AppText(
              'Откройте сборку, чтобы выбрать её лигу, сравнить экипировку и вести список покупок.',
            ),
            OutlinedButton(
              onPressed: () => shell.add(const PageSelected(AppPage.library)),
              child: const AppText('Мои сборки'),
            ),
          ],
        ),
        const Divider(height: 32),
        MarketPricePanel(
          repository: repo,
          book: MarketBook.empty(repo.league),
          slot: 'Ring 1',
        ),
      ],
    );
  }
}
