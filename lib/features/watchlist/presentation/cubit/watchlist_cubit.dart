import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app_021/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app_021/features/watchlist/presentation/cubit/watchlist_state.dart';

/// Manages multiple watchlists, CRUD operations, stock membership, and ordering.
class WatchlistCubit extends Cubit<WatchlistState> {
  WatchlistCubit(this._repository) : super(WatchlistState());

  final WatchlistRepository _repository;

  Future<void> loadWatchlists() async {
    emit(state.copyWith(status: WatchlistStatus.loading));
    final result = await _repository.getWatchlists();
    result.when(
      success: (watchlists) {
        final savedActiveId = _repository.getActiveWatchlistId();
        final resolvedActiveId = watchlists.any((w) => w.id == savedActiveId)
            ? savedActiveId
            : (watchlists.isNotEmpty ? watchlists.first.id : null);

        emit(
          state.copyWith(
            status: WatchlistStatus.loaded,
            watchlists: watchlists,
            activeWatchlistId: resolvedActiveId,
            clearActiveWatchlistId: resolvedActiveId == null,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: WatchlistStatus.error,
            errorMessage: failure.message,
          ),
        );
      },
    );
  }

  Future<void> selectWatchlist(String watchlistId) async {
    if (!state.watchlists.any((w) => w.id == watchlistId)) return;
    emit(state.copyWith(activeWatchlistId: watchlistId));
    await _repository.setActiveWatchlistId(watchlistId);
  }

  Future<void> createWatchlist(String name) async {
    final result = await _repository.createWatchlist(name);
    await result.when(
      success: (created) async {
        final updated = [...state.watchlists, created];
        emit(
          state.copyWith(
            status: WatchlistStatus.loaded,
            watchlists: updated,
            activeWatchlistId: created.id,
            feedbackMessage: 'Created "${created.name}"',
            isFeedbackError: false,
          ),
        );
        await _repository.setActiveWatchlistId(created.id);
      },
      failure: (failure) async {
        emit(
          state.copyWith(
            feedbackMessage: failure.message,
            isFeedbackError: true,
          ),
        );
      },
    );
  }

  Future<void> renameWatchlist({
    required String watchlistId,
    required String newName,
  }) async {
    final result = await _repository.renameWatchlist(
      watchlistId: watchlistId,
      newName: newName,
    );
    result.when(
      success: (renamed) {
        final updated = state.watchlists
            .map((w) => w.id == watchlistId ? renamed : w)
            .toList(growable: false);
        emit(
          state.copyWith(
            watchlists: updated,
            feedbackMessage: 'Renamed to "${renamed.name}"',
            isFeedbackError: false,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            feedbackMessage: failure.message,
            isFeedbackError: true,
          ),
        );
      },
    );
  }

  Future<void> deleteWatchlist(String watchlistId) async {
    final result = await _repository.deleteWatchlist(watchlistId);
    await result.when(
      success: (_) async {
        final updated = state.watchlists
            .where((w) => w.id != watchlistId)
            .toList(growable: false);
        final nextActiveId = state.activeWatchlistId == watchlistId
            ? (updated.isNotEmpty ? updated.first.id : null)
            : state.activeWatchlistId;

        emit(
          state.copyWith(
            watchlists: updated,
            activeWatchlistId: nextActiveId,
            clearActiveWatchlistId: nextActiveId == null,
            feedbackMessage: 'Watchlist deleted',
            isFeedbackError: false,
          ),
        );
        await _repository.setActiveWatchlistId(nextActiveId);
      },
      failure: (failure) async {
        emit(
          state.copyWith(
            feedbackMessage: failure.message,
            isFeedbackError: true,
          ),
        );
      },
    );
  }

  Future<void> addStock(String symbol) async {
    final active = state.activeWatchlist;
    if (active == null) return;

    final result = await _repository.addStock(
      watchlistId: active.id,
      symbol: symbol,
    );
    result.when(
      success: (modified) {
        _replaceWatchlist(
          modified,
          feedback: 'Added $symbol to ${modified.name}',
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            feedbackMessage: failure.message,
            isFeedbackError: true,
          ),
        );
      },
    );
  }

  Future<void> removeStock(String symbol) async {
    final active = state.activeWatchlist;
    if (active == null) return;

    final result = await _repository.removeStock(
      watchlistId: active.id,
      symbol: symbol,
    );
    result.when(
      success: (modified) {
        _replaceWatchlist(
          modified,
          feedback: 'Removed $symbol from ${modified.name}',
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            feedbackMessage: failure.message,
            isFeedbackError: true,
          ),
        );
      },
    );
  }

  Future<void> reorderStocks(int oldIndex, int newIndex) async {
    final active = state.activeWatchlist;
    if (active == null) return;

    final result = await _repository.reorderStocks(
      watchlistId: active.id,
      oldIndex: oldIndex,
      newIndex: newIndex,
    );
    result.when(
      success: (modified) {
        _replaceWatchlist(modified);
      },
      failure: (failure) {
        emit(
          state.copyWith(
            feedbackMessage: failure.message,
            isFeedbackError: true,
          ),
        );
      },
    );
  }

  void clearFeedback() {
    if (state.feedbackMessage != null) {
      emit(state.copyWith(feedbackMessage: null, isFeedbackError: false));
    }
  }

  void _replaceWatchlist(Watchlist modified, {String? feedback}) {
    final updated = state.watchlists
        .map((w) => w.id == modified.id ? modified : w)
        .toList(growable: false);
    emit(
      state.copyWith(
        watchlists: updated,
        feedbackMessage: feedback,
        isFeedbackError: false,
      ),
    );
  }
}
