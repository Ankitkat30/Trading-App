import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';

class WatchlistModel extends Watchlist {
  WatchlistModel({
    required super.id,
    required super.name,
    required super.symbols,
  });

  factory WatchlistModel.fromEntity(Watchlist entity) {
    return WatchlistModel(
      id: entity.id,
      name: entity.name,
      symbols: entity.symbols,
    );
  }

  factory WatchlistModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? '';
    final name = json['name'] as String? ?? 'Watchlist';
    final rawSymbols = json['symbols'];
    final validSymbols = <String>[];
    if (rawSymbols is List) {
      for (final item in rawSymbols) {
        if (item is String && StockConstants.findBySymbol(item) != null) {
          if (!validSymbols.contains(item)) {
            validSymbols.add(item);
          }
        }
      }
    }
    return WatchlistModel(
      id: id,
      name: name,
      symbols: validSymbols,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'symbols': symbols,
    };
  }
}
