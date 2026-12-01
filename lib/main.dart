import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:trading_app_021/app/app.dart';
import 'package:trading_app_021/app/di/injection_container.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';

Future<void> main() async {
  // 1. Initialize Flutter bindings.
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // 2. Initialize local storage gracefully.
  final persistenceService = PersistenceService();
  try {
    await persistenceService.init();
  } catch (e) {
    runApp(_StorageInitErrorApp(errorMessage: e.toString()));
    return;
  }

  // 3. Register dependencies.
  await configureDependencies(persistenceService: persistenceService);

  // 4. Initialize and start the centralized MarketDataEngine.
  sl<MarketDataEngine>().start();

  // 5. Run the application.
  runApp(const TradingApp());
}

class _StorageInitErrorApp extends StatelessWidget {
  const _StorageInitErrorApp({required this.errorMessage});

  final String errorMessage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Unable to initialize local storage:\n$errorMessage',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
