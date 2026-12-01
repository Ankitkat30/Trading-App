import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/error/app_exception.dart';
import 'package:trading_app_021/core/error/error_handler.dart';
import 'package:trading_app_021/features/watchlist/data/datasources/watchlist_local_data_source.dart';
import 'package:trading_app_021/features/watchlist/data/models/watchlist_model.dart';
import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app_021/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app_021/shared/models/app_result.dart';
import 'package:uuid/uuid.dart';

class WatchlistRepositoryImpl implements WatchlistRepository {
  WatchlistRepositoryImpl(this._localDataSource, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final WatchlistLocalDataSource _localDataSource;
  final Uuid _uuid;

  @override
  Future<AppResult<List<Watchlist>>> getWatchlists() async {
    try {
      final watchlists = _localDataSource.loadWatchlists();
      return AppSuccess(List.unmodifiable(watchlists));
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<Watchlist>> createWatchlist(String name) async {
    try {
      final trimmed = name.trim();
      if (trimmed.isEmpty) {
        throw const ValidationException('Watchlist name cannot be empty.');
      }
      final existing = _localDataSource.loadWatchlists();
      final duplicate = existing.any(
        (w) => w.name.toLowerCase() == trimmed.toLowerCase(),
      );
      if (duplicate) {
        throw DuplicateItemException(
          'A watchlist named "$trimmed" already exists.',
        );
      }

      final created = WatchlistModel(
        id: _uuid.v4(),
        name: trimmed,
        symbols: const [],
      );
      final updated = [...existing, created];
      await _localDataSource.saveWatchlists(updated);
      return AppSuccess(created);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<Watchlist>> renameWatchlist({
    required String watchlistId,
    required String newName,
  }) async {
    try {
      final trimmed = newName.trim();
      if (trimmed.isEmpty) {
        throw const ValidationException('Watchlist name cannot be empty.');
      }
      final existing = _localDataSource.loadWatchlists();
      final duplicate = existing.any(
        (w) => w.id != watchlistId && w.name.toLowerCase() == trimmed.toLowerCase(),
      );
      if (duplicate) {
        throw DuplicateItemException(
          'A watchlist named "$trimmed" already exists.',
        );
      }

      final index = existing.indexWhere((w) => w.id == watchlistId);
      if (index == -1) {
        throw const ValidationException('Watchlist not found.');
      }

      final renamed = WatchlistModel.fromEntity(
        existing[index].copyWith(name: trimmed),
      );
      final updated = [...existing]..[index] = renamed;
      await _localDataSource.saveWatchlists(updated);
      return AppSuccess(renamed);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<void>> deleteWatchlist(String watchlistId) async {
    try {
      final existing = _localDataSource.loadWatchlists();
      final updated = existing.where((w) => w.id != watchlistId).toList();
      await _localDataSource.saveWatchlists(updated);
      return const AppSuccess(null);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<Watchlist>> addStock({
    required String watchlistId,
    required String symbol,
  }) async {
    try {
      final upper = symbol.toUpperCase();
      if (StockConstants.findBySymbol(upper) == null) {
        throw ValidationException('Unknown stock symbol: $upper');
      }

      final existing = _localDataSource.loadWatchlists();
      final index = existing.indexWhere((w) => w.id == watchlistId);
      if (index == -1) {
        throw const ValidationException('Watchlist not found.');
      }

      final target = existing[index];
      if (target.symbols.contains(upper)) {
        throw DuplicateItemException(
          '$upper is already in "${target.name}".',
        );
      }

      final modified = WatchlistModel.fromEntity(
        target.copyWith(symbols: [...target.symbols, upper]),
      );
      final updated = [...existing]..[index] = modified;
      await _localDataSource.saveWatchlists(updated);
      return AppSuccess(modified);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<Watchlist>> removeStock({
    required String watchlistId,
    required String symbol,
  }) async {
    try {
      final upper = symbol.toUpperCase();
      final existing = _localDataSource.loadWatchlists();
      final index = existing.indexWhere((w) => w.id == watchlistId);
      if (index == -1) {
        throw const ValidationException('Watchlist not found.');
      }

      final target = existing[index];
      final modified = WatchlistModel.fromEntity(
        target.copyWith(
          symbols: target.symbols.where((s) => s != upper).toList(),
        ),
      );
      final updated = [...existing]..[index] = modified;
      await _localDataSource.saveWatchlists(updated);
      return AppSuccess(modified);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<Watchlist>> reorderStocks({
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  }) async {
    try {
      final existing = _localDataSource.loadWatchlists();
      final index = existing.indexWhere((w) => w.id == watchlistId);
      if (index == -1) {
        throw const ValidationException('Watchlist not found.');
      }

      final target = existing[index];
      final symbols = [...target.symbols];
      if (oldIndex < 0 || oldIndex >= symbols.length) {
        throw const ValidationException('Invalid source index.');
      }

      var adjustedNewIndex = newIndex;
      if (oldIndex < adjustedNewIndex) {
        adjustedNewIndex -= 1;
      }
      if (adjustedNewIndex < 0 || adjustedNewIndex >= symbols.length) {
        throw const ValidationException('Invalid target index.');
      }

      final moved = symbols.removeAt(oldIndex);
      symbols.insert(adjustedNewIndex, moved);

      final modified = WatchlistModel.fromEntity(
        target.copyWith(symbols: symbols),
      );
      final updated = [...existing]..[index] = modified;
      await _localDataSource.saveWatchlists(updated);
      return AppSuccess(modified);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  String? getActiveWatchlistId() => _localDataSource.getActiveWatchlistId();

  @override
  Future<void> setActiveWatchlistId(String? watchlistId) =>
      _localDataSource.setActiveWatchlistId(watchlistId);
}
