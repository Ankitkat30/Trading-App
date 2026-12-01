/// Domain contract for session, phone-scoped storage, PIN, and biometric settings.
abstract interface class AuthRepository {
  bool isLoggedIn();
  String getPhoneNumber();
  bool isBiometricEnabled();
  String getPinCode();
  void setActiveUserScope(String? phoneNumber);
  Future<void> saveSession({required String phoneNumber});
  Future<void> saveSecuritySettings({
    required String pinCode,
    required bool biometricEnabled,
  });
  Future<void> setBiometricEnabled(bool enabled);
  Future<bool> authenticateBiometrics({required String reason});
  Future<void> updatePin(String pinCode);
  Future<void> clearSession();
}
