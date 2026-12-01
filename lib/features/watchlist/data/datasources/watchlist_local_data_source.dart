import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';
import 'package:trading_app_021/features/watchlist/data/models/watchlist_model.dart';

class WatchlistLocalDataSource {
  WatchlistLocalDataSource(this._persistence);

  final PersistenceService _persistence;

  List<WatchlistModel> loadWatchlists() {
    final rawList = _persistence.readJsonList(
      AppConstants.watchlistBox,
      AppConstants.watchlistsKey,
    );
    if (rawList == null) return const [];
    final results = <WatchlistModel>[];
    for (final item in rawList) {
      final model = WatchlistModel.fromJson(item);
      if (model.id.isNotEmpty) {
        results.add(model);
      }
    }
    return results;
  }

  Future<void> saveWatchlists(List<WatchlistModel> watchlists) async {
    await _persistence.writeJsonList(
      AppConstants.watchlistBox,
      AppConstants.watchlistsKey,
      watchlists.map((w) => w.toJson()).toList(growable: false),
    );
  }

  String? getActiveWatchlistId() {
    return _persistence.getSettingString(AppConstants.activeWatchlistIdKey);
  }

  Future<void> setActiveWatchlistId(String? id) async {
    if (id == null) {
      await _persistence.removeSetting(AppConstants.activeWatchlistIdKey);
    } else {
      await _persistence.setSettingString(AppConstants.activeWatchlistIdKey, id);
    }
  }
}
