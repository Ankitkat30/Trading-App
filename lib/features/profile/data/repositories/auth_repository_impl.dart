import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/services/biometric_service.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';
import 'package:trading_app_021/features/profile/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._persistence, {BiometricService? biometricService})
    : _biometricService = biometricService ?? BiometricService();

  final PersistenceService _persistence;
  final BiometricService _biometricService;

  @override
  bool isLoggedIn() {
    final loggedIn = _persistence.getSettingString(AppConstants.isLoggedInKey);
    return loggedIn == 'true' && getPhoneNumber().isNotEmpty;
  }

  @override
  String getPhoneNumber() =>
      _persistence.getSettingString(AppConstants.userPhoneKey) ?? '';

  @override
  bool isBiometricEnabled() =>
      _persistence.getSettingString(AppConstants.biometricEnabledKey) == 'true';

  @override
  String getPinCode() =>
      _persistence.getSettingString(AppConstants.userPinKey) ?? '';

  @override
  void setActiveUserScope(String? phoneNumber) =>
      _persistence.setActiveUserScope(phoneNumber);

  @override
  Future<void> saveSession({required String phoneNumber}) async {
    _persistence.setActiveUserScope(phoneNumber);
    await _persistence.setSettingString(AppConstants.userPhoneKey, phoneNumber);
    await _persistence.setSettingString(AppConstants.isLoggedInKey, 'true');
  }

  @override
  Future<void> saveSecuritySettings({
    required String pinCode,
    required bool biometricEnabled,
  }) async {
    await _persistence.setSettingString(AppConstants.userPinKey, pinCode);
    await _persistence.setSettingString(
      AppConstants.biometricEnabledKey,
      biometricEnabled.toString(),
    );
    await _persistence.setSettingString(AppConstants.isLoggedInKey, 'true');
  }

  @override
  Future<void> setBiometricEnabled(bool enabled) =>
      _persistence.setSettingString(
        AppConstants.biometricEnabledKey,
        enabled.toString(),
      );

  @override
  Future<bool> authenticateBiometrics({required String reason}) =>
      _biometricService.authenticate(reason: reason);

  @override
  Future<void> updatePin(String pinCode) =>
      _persistence.setSettingString(AppConstants.userPinKey, pinCode);

  @override
  Future<void> clearSession() async {
    _persistence.setActiveUserScope(null);
    await _persistence.setSettingString(AppConstants.isLoggedInKey, 'false');
    await _persistence.removeSetting(AppConstants.userPinKey);
    await _persistence.removeSetting(AppConstants.biometricEnabledKey);
  }
}
