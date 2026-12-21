import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/market_currency_repository.dart';
import 'core/app_text.dart';

typedef _CurrencyState = ({
  bool busy,
  List<MarketCurrencyRate> rates,
  String? notice,
});

class _CurrencyCubit extends Cubit<_CurrencyState> {
  _CurrencyCubit(this.repository, this.league)
    : super((busy: false, rates: const [], notice: null));
  final MarketCurrencyRepository repository;
  final String league;

  Future<void> read({bool online = false}) async {
    if (state.busy) return;
    emit((busy: true, rates: state.rates, notice: null));
    var rows = state.rates;
    String? notice;
    try {
      rows = online
          ? await repository.refresh(league)
          : await repository.load(league);
      if (online && rows.isEmpty)
        notice = 'В этой лиге нет обменов за загруженные часы.';
    } on Exception catch (error) {
      notice = _message(error, online);
      if (online) rows = await _fallback();
    }
    if (!isClosed) emit((busy: false, rates: rows, notice: notice));
  }

  Future<List<MarketCurrencyRate>> _fallback() async {
    try {
      return await repository.load(league);
    } on Exception {
      return state.rates;
    }
  }

  String _message(Exception error, bool online) {
    if (error is FormatException && error.source == null) return error.message;
    return online
        ? 'Не удалось обновить курсы. Проверьте подключение и повторите позже.'
        : 'Не удалось прочитать сохранённые курсы.';
  }
}

class MarketCurrencyPanel extends StatelessWidget {
  const MarketCurrencyPanel({
    super.key,
    required this.repository,
    required this.league,
    this.onRate,
  });

  final MarketCurrencyRepository repository;
  final String league;
  final ValueChanged<MarketCurrencyRate>? onRate;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(league),
    create: (_) => _CurrencyCubit(repository, league)..read(),
    child: BlocBuilder<_CurrencyCubit, _CurrencyState>(builder: _panel),
  );

  Widget _panel(BuildContext context, _CurrencyState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppText(league, style: Theme.of(context).textTheme.titleMedium),
          OutlinedButton.icon(
            key: const Key('market-currency-refresh'),
            onPressed: state.busy
                ? null
                : () => context.read<_CurrencyCubit>().read(online: true),
            icon: const Icon(Icons.refresh, size: 18),
            label: const AppText('Обновить курсы'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      const AppText(
        'Биржа GGG · Средний курс по объёму сделок за полный час. '
        'При обновлении загружаются три последних завершённых часа. PoB II — независимое приложение без официальной поддержки Grinding Gear Games.',
      ),
      if (state.busy) const LinearProgressIndicator(),
      if (state.notice case final text?) AppText(text),
      if (state.rates.isNotEmpty) ...[
        const SizedBox(height: 16),
        _summary(context, state.rates.last),
        const SizedBox(height: 16),
        _ExchangeChart(state.rates),
        const SizedBox(height: 16),
        _Converter(state.rates.last),
      ] else if (!state.busy && state.notice == null)
        const AppText('В этой лиге нет сохранённых курсов.'),
    ],
  );

  Widget _summary(BuildContext context, MarketCurrencyRate rate) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppText(
            '1 div ≈ ${_number(rate.exaltedPerDivine)} ex',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (onRate != null)
            FilledButton(
              key: const Key('market-currency-apply'),
              onPressed: () => onRate!(rate),
              child: const AppText('Применить курс'),
            ),
        ],
      ),
      AppText('${_hour(rate)} UTC · ${rate.divine} div ⇄ ${rate.exalted} ex'),
      if (DateTime.now().toUtc().difference(rate.start).inHours >= 2)
        const AppText(
          'За последний завершённый час курса нет. Показаны более ранние сделки.',
        ),
    ],
  );
}

String _hour(MarketCurrencyRate row) =>
    row.start.toIso8601String().substring(0, 16).replaceFirst('T', ' ');

String _number(double value) => value
    .toStringAsFixed(value < 1 ? 6 : 2)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceFirst('.', ',');

class _ExchangeChart extends StatelessWidget {
  const _ExchangeChart(this.rates);
  final List<MarketCurrencyRate> rates;

  @override
  Widget build(BuildContext context) {
    final last = rates.last.hour;
    final visible = {
      for (final rate in rates)
        if (last - rate.hour < 24 * 3600) rate.hour: rate,
    };
    final values = visible.values.map((r) => r.exaltedPerDivine);
    final high = values.reduce(math.max);
    final low = values.reduce(math.min);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText('За 1 div · от ${_number(low)} до ${_number(high)} ex'),
        const SizedBox(height: 8),
        SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var hour = visible.keys.first; hour <= last; hour += 3600)
                Expanded(child: _bar(context, visible[hour], high)),
            ],
          ),
        ),
        const Divider(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppText('${_hour(visible.values.first)} UTC'),
            if (visible.length > 1) AppText('${_hour(rates.last)} UTC'),
          ],
        ),
      ],
    );
  }

  Widget _bar(BuildContext context, MarketCurrencyRate? rate, double high) {
    if (rate == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return AppTooltip(
      message:
          '${_hour(rate)} UTC · ${_number(rate.exaltedPerDivine)} ex за 1 div',
      child: FractionallySizedBox(
        heightFactor: rate.exaltedPerDivine / high,
        widthFactor: .85,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: rate == rates.last ? colors.primary : colors.secondary,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ),
      ),
    );
  }
}

class _Converter extends StatefulWidget {
  const _Converter(this.rate);
  final MarketCurrencyRate rate;
  @override
  State<_Converter> createState() => _ConverterState();
}

class _ConverterState extends State<_Converter> {
  bool divine = true;
  double? amount = 1;

  String get result {
    final input = amount;
    if (input == null || !input.isFinite || input < 0 || input > 1e12) {
      return 'Проверьте сумму';
    }
    final value = divine
        ? widget.rate.convert(input, 'divine', 'exalted')
        : widget.rate.convert(input, 'exalted', 'divine');
    return '≈ ${_number(value)} ${divine ? 'ex' : 'div'}';
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      SizedBox(
        width: 140,
        child: TextFormField(
          key: const Key('market-currency-amount'),
          initialValue: '1',
          decoration: InputDecoration(labelText: divine ? 'div' : 'ex'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => setState(
            () => amount = double.tryParse(v.replaceFirst(',', '.')),
          ),
        ),
      ),
      IconButton(
        key: const Key('market-currency-swap'),
        tooltip: 'Поменять валюты',
        icon: const Icon(Icons.swap_horiz),
        onPressed: () => setState(() => divine = !divine),
      ),
      AppText(result, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}
