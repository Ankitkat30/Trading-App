import 'package:equatable/equatable.dart';

import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';

enum WatchlistStatus { initial, loading, loaded, error }

class WatchlistState extends Equatable {
  WatchlistState({
    this.status = WatchlistStatus.initial,
    List<Watchlist> watchlists = const [],
    this.activeWatchlistId,
    this.errorMessage,
    this.feedbackMessage,
    this.isFeedbackError = false,
  }) : watchlists = List.unmodifiable(watchlists);

  final WatchlistStatus status;
  final List<Watchlist> watchlists;
  final String? activeWatchlistId;
  final String? errorMessage;
  final String? feedbackMessage;
  final bool isFeedbackError;

  Watchlist? get activeWatchlist {
    if (watchlists.isEmpty) return null;
    if (activeWatchlistId == null) return watchlists.first;
    return watchlists.where((w) => w.id == activeWatchlistId).firstOrNull ??
        watchlists.first;
  }

  WatchlistState copyWith({
    WatchlistStatus? status,
    List<Watchlist>? watchlists,
    String? activeWatchlistId,
    bool clearActiveWatchlistId = false,
    String? errorMessage,
    String? feedbackMessage,
    bool isFeedbackError = false,
  }) {
    return WatchlistState(
      status: status ?? this.status,
      watchlists: watchlists ?? this.watchlists,
      activeWatchlistId: clearActiveWatchlistId
          ? null
          : (activeWatchlistId ?? this.activeWatchlistId),
      errorMessage: errorMessage,
      feedbackMessage: feedbackMessage,
      isFeedbackError: isFeedbackError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    watchlists,
    activeWatchlistId,
    errorMessage,
    feedbackMessage,
    isFeedbackError,
  ];
}
