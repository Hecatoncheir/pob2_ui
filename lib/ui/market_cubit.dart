import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/market_repository.dart';
import '../data/mcp_error_message.dart';
import '../domain/build_report.dart';
import '../domain/market_book.dart';

typedef MarketState = ({
  MarketBook? book,
  JsonMap analysis,
  JsonMap comparison,
  bool busy,
  String? error,
});

class MarketCubit extends Cubit<MarketState> {
  MarketCubit(this.repository)
    : super((
        book: null,
        analysis: const {},
        comparison: const {},
        busy: false,
        error: null,
      ));
  final MarketRepository repository;

  Future<void> run(String action, [JsonMap args = const {}]) async {
    if (isClosed || state.busy) return;
    emit((
      book: state.book,
      analysis: state.analysis,
      comparison: state.comparison,
      busy: true,
      error: null,
    ));
    try {
      final result = await repository.execute({
        'action': action,
        ...args,
        'bookVersion': state.book?.version,
      });
      if (!isClosed) _success(action, result);
    } catch (error) {
      if (!isClosed)
        emit((
          book: state.book,
          analysis: state.analysis,
          comparison: state.comparison,
          busy: false,
          error: mcpErrorMessage(error),
        ));
    }
  }

  void _success(String action, JsonMap data) {
    final comparing = action == 'compare' || action == 'optimize';
    final analysis = action == 'analyze';
    if (comparing && data['bookVersion'] != state.book?.version)
      throw const FormatException('Обновите список предложений.');
    emit((
      book: comparing || analysis ? state.book : MarketBook.fromJson(data),
      analysis: analysis
          ? data
          : comparing
          ? state.analysis
          : const {},
      comparison: comparing
          ? {...data, 'optimized': action == 'optimize'}
          : const {},
      busy: false,
      error: null,
    ));
  }
}
