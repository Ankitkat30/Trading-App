import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

abstract interface class WatchlistRepository {
  Future<AppResult<List<Watchlist>>> getWatchlists();
  Future<AppResult<Watchlist>> createWatchlist(String name);
  Future<AppResult<Watchlist>> renameWatchlist({
    required String watchlistId,
    required String newName,
  });
  Future<AppResult<void>> deleteWatchlist(String watchlistId);
  Future<AppResult<Watchlist>> addStock({
    required String watchlistId,
    required String symbol,
  });
  Future<AppResult<Watchlist>> removeStock({
    required String watchlistId,
    required String symbol,
  });
  Future<AppResult<Watchlist>> reorderStocks({
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  });
  String? getActiveWatchlistId();
  Future<void> setActiveWatchlistId(String? watchlistId);
}
