import 'package:get_it/get_it.dart';

import 'package:trading_app_021/core/services/biometric_service.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/core/services/mock_market_feed.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';
import 'package:trading_app_021/features/holdings/data/datasources/holdings_local_data_source.dart';
import 'package:trading_app_021/features/holdings/data/repositories/holdings_repository_impl.dart';
import 'package:trading_app_021/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/market/data/datasources/mock_market_data_source.dart';
import 'package:trading_app_021/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app_021/features/market/domain/usecases/get_stock_price.dart';
import 'package:trading_app_021/features/market/domain/usecases/get_stocks.dart';
import 'package:trading_app_021/features/market/domain/usecases/watch_market_prices.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/orders/data/datasources/order_local_data_source.dart';
import 'package:trading_app_021/features/orders/data/repositories/order_repository_impl.dart';
import 'package:trading_app_021/features/orders/domain/repositories/order_repository.dart';
import 'package:trading_app_021/features/orders/domain/usecases/execute_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:trading_app_021/features/profile/data/repositories/auth_repository_impl.dart';
import 'package:trading_app_021/features/profile/domain/repositories/auth_repository.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_cubit.dart';
import 'package:trading_app_021/features/wallet/data/datasources/wallet_local_data_source.dart';
import 'package:trading_app_021/features/wallet/data/repositories/wallet_repository_impl.dart';
import 'package:trading_app_021/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app_021/features/watchlist/data/datasources/watchlist_local_data_source.dart';
import 'package:trading_app_021/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app_021/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app_021/features/watchlist/presentation/cubit/watchlist_cubit.dart';

final GetIt sl = GetIt.instance;

/// Registers all core services, data sources, repositories, use cases, and cubits.
Future<void> configureDependencies({
  PersistenceService? persistenceService,
  MarketDataEngine? marketDataEngine,
}) async {
  await sl.reset();

  // Core services
  sl.registerSingleton<PersistenceService>(
    persistenceService ?? PersistenceService(),
  );
  sl.registerSingleton<MockMarketFeed>(MockMarketFeed());
  sl.registerSingleton<BiometricService>(BiometricService());
  sl.registerSingleton<MarketDataEngine>(
    marketDataEngine ?? MarketDataEngine(feed: sl()),
  );

  // Data sources
  sl.registerLazySingleton<MockMarketDataSource>(
    () => MockMarketDataSource(sl()),
  );
  sl.registerLazySingleton<WatchlistLocalDataSource>(
    () => WatchlistLocalDataSource(sl()),
  );
  sl.registerLazySingleton<WalletLocalDataSource>(
    () => WalletLocalDataSource(sl()),
  );
  sl.registerLazySingleton<HoldingsLocalDataSource>(
    () => HoldingsLocalDataSource(sl()),
  );
  sl.registerLazySingleton<OrderLocalDataSource>(
    () => OrderLocalDataSource(sl()),
  );

  // Repositories
  sl.registerLazySingleton<MarketRepository>(
    () => MarketRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<WatchlistRepository>(
    () => WatchlistRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<WalletRepository>(
    () => WalletRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<HoldingsRepository>(
    () => HoldingsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<OrderRepository>(
    () => OrderRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl(), biometricService: sl()),
  );

  // Use cases
  sl.registerLazySingleton<GetStocks>(() => GetStocks(sl()));
  sl.registerLazySingleton<WatchMarketPrices>(() => WatchMarketPrices(sl()));
  sl.registerLazySingleton<GetStockPrice>(() => GetStockPrice(sl()));
  sl.registerLazySingleton<ExecuteOrderUseCase>(
    () => ExecuteOrderUseCase(
      marketRepository: sl(),
      walletRepository: sl(),
      holdingsRepository: sl(),
      orderRepository: sl(),
    ),
  );

  // Feature Cubits
  sl.registerFactory<MarketCubit>(
    () => MarketCubit(
      marketRepository: sl(),
      getStocks: sl(),
      watchMarketPrices: sl(),
    ),
  );
  sl.registerFactory<WatchlistCubit>(() => WatchlistCubit(sl()));
  sl.registerFactory<HoldingsCubit>(
    () => HoldingsCubit(
      holdingsRepository: sl(),
      marketRepository: sl(),
    ),
  );
  sl.registerFactory<WalletCubit>(
    () => WalletCubit(
      walletRepository: sl(),
      holdingsRepository: sl(),
    ),
  );
  sl.registerFactory<OrderHistoryCubit>(() => OrderHistoryCubit(sl()));
  sl.registerFactory<NotificationCubit>(() => NotificationCubit(sl()));
  sl.registerFactory<AuthCubit>(() => AuthCubit(sl()));
}
