import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/features/watchlist/data/datasources/watchlist_local_data_source.dart';
import 'package:trading_app_021/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

import '../helpers/test_persistence_helper.dart';

void main() {
  late TestPersistenceHarness harness;
  late WatchlistRepositoryImpl repository;

  setUp(() async {
    harness = await TestPersistenceHarness.create();
    repository = WatchlistRepositoryImpl(
      WatchlistLocalDataSource(harness.persistence),
    );
  });

  tearDown(() async {
    await harness.dispose();
  });

  test('creates, renames, and deletes watchlists', () async {
    final createdRes = await repository.createWatchlist('Tech');
    expect(createdRes.isSuccess, isTrue);
    final created = (createdRes as AppSuccess<Watchlist>).data;
    expect(created.name, 'Tech');

    final renamedRes = await repository.renameWatchlist(
      watchlistId: created.id,
      newName: 'IT Leaders',
    );
    expect(renamedRes.isSuccess, isTrue);
    expect((renamedRes as AppSuccess<Watchlist>).data.name, 'IT Leaders');

    final deleteRes = await repository.deleteWatchlist(created.id);
    expect(deleteRes.isSuccess, isTrue);

    final listRes = await repository.getWatchlists();
    expect((listRes as AppSuccess<List<Watchlist>>).data, isEmpty);
  });

  test('prevents duplicate stocks in same watchlist but allows across watchlists', () async {
    final wl1 = ((await repository.createWatchlist('W1'))
            as AppSuccess<Watchlist>)
        .data;
    final wl2 = ((await repository.createWatchlist('W2'))
            as AppSuccess<Watchlist>)
        .data;

    final add1 = await repository.addStock(
      watchlistId: wl1.id,
      symbol: 'RELIANCE',
    );
    expect(add1.isSuccess, isTrue);

    final dupAdd = await repository.addStock(
      watchlistId: wl1.id,
      symbol: 'RELIANCE',
    );
    expect(dupAdd.isFailure, isTrue);

    final addOther = await repository.addStock(
      watchlistId: wl2.id,
      symbol: 'RELIANCE',
    );
    expect(addOther.isSuccess, isTrue);
  });

  test('reorders and removes stocks and persists across restart', () async {
    final wl = ((await repository.createWatchlist('Core'))
            as AppSuccess<Watchlist>)
        .data;
    await repository.addStock(watchlistId: wl.id, symbol: 'RELIANCE');
    await repository.addStock(watchlistId: wl.id, symbol: 'TCS');
    await repository.addStock(watchlistId: wl.id, symbol: 'INFY');

    // Move RELIANCE (0) to end (newIndex = 3 in ReorderableListView semantics)
    final reordered = await repository.reorderStocks(
      watchlistId: wl.id,
      oldIndex: 0,
      newIndex: 3,
    );
    expect(
      (reordered as AppSuccess<Watchlist>).data.symbols,
      ['TCS', 'INFY', 'RELIANCE'],
    );

    await repository.removeStock(watchlistId: wl.id, symbol: 'INFY');

    // Reopen persistence to simulate app restart.
    final reopenedPersistence = await harness.reopen();
    final reopenedRepo = WatchlistRepositoryImpl(
      WatchlistLocalDataSource(reopenedPersistence),
    );
    final restored =
        ((await reopenedRepo.getWatchlists()) as AppSuccess<List<Watchlist>>)
            .data;
    expect(restored.length, 1);
    expect(restored.first.name, 'Core');
    expect(restored.first.symbols, ['TCS', 'RELIANCE']);
  });

  test('recovers gracefully from corrupted persisted JSON', () async {
    await harness.persistence.writeString(
      AppConstants.watchlistBox,
      AppConstants.watchlistsKey,
      '{corrupted_json',
    );
    final res = await repository.getWatchlists();
    expect(res.isSuccess, isTrue);
    expect((res as AppSuccess<List<Watchlist>>).data, isEmpty);
  });
}
