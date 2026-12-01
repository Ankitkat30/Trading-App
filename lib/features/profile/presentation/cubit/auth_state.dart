import 'package:equatable/equatable.dart';

enum AuthStatus {
  loggedOut,
  otpSent,
  needsSecuritySetup,
  locked,
  authenticated,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.loggedOut,
    this.phoneNumber = '',
    this.biometricEnabled = false,
    this.setupBiometricEnabled = false,
    this.pinCode = '',
    this.enteredPin = '',
    this.errorMessage,
  });

  final AuthStatus status;
  final String phoneNumber;
  final bool biometricEnabled;
  final bool setupBiometricEnabled;
  final String pinCode;
  final String enteredPin;
  final String? errorMessage;

  bool get isLoggedIn => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    String? phoneNumber,
    bool? biometricEnabled,
    bool? setupBiometricEnabled,
    String? pinCode,
    String? enteredPin,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      setupBiometricEnabled:
          setupBiometricEnabled ?? this.setupBiometricEnabled,
      pinCode: pinCode ?? this.pinCode,
      enteredPin: enteredPin ?? this.enteredPin,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    phoneNumber,
    biometricEnabled,
    setupBiometricEnabled,
    pinCode,
    enteredPin,
    errorMessage,
  ];
}
