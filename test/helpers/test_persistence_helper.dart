import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';

class TestPersistenceHarness {
  TestPersistenceHarness._(this.tempDir, this.persistence);

  final Directory tempDir;
  final PersistenceService persistence;

  static Future<TestPersistenceHarness> create({
    Map<String, Object> initialPrefs = const {},
  }) async {
    final tempDir = await Directory.systemTemp.createTemp('trading_app_test_');
    SharedPreferences.setMockInitialValues(initialPrefs);
    final prefs = await SharedPreferences.getInstance();
    final persistence = PersistenceService();
    await persistence.initForTesting(hivePath: tempDir.path, prefs: prefs);
    return TestPersistenceHarness._(tempDir, persistence);
  }

  Future<PersistenceService> reopen() async {
    await persistence.close();
    final prefs = await SharedPreferences.getInstance();
    final next = PersistenceService();
    await next.initForTesting(hivePath: tempDir.path, prefs: prefs);
    return next;
  }

  Future<void> dispose() async {
    await persistence.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  }
}
