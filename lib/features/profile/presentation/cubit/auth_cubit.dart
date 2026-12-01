import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/features/profile/domain/repositories/auth_repository.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_state.dart';

/// Manages Upstox-style Phone + OTP login, Biometric/6-digit PIN setup,
/// app-launch lock screen, and logout via [AuthRepository].
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());

  final AuthRepository _repository;

  static final RegExp _indianPhoneRegex = RegExp(r'^[6-9]\d{9}$');

  void initialize() {
    final isLoggedIn = _repository.isLoggedIn();
    final phone = _repository.getPhoneNumber();
    final bioEnabled = _repository.isBiometricEnabled();
    final savedPin = _repository.getPinCode();

    _repository.setActiveUserScope(isLoggedIn ? phone : null);

    final AuthStatus initialStatus;
    if (!isLoggedIn) {
      initialStatus = AuthStatus.loggedOut;
    } else if (savedPin.length != 6) {
      initialStatus = AuthStatus.needsSecuritySetup;
    } else {
      initialStatus = AuthStatus.locked;
    }

    emit(
      AuthState(
        status: initialStatus,
        phoneNumber: phone,
        biometricEnabled: bioEnabled,
        pinCode: savedPin,
      ),
    );
  }

  String? validatePhone(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter your 10-digit mobile number';
    if (!_indianPhoneRegex.hasMatch(trimmed)) {
      return 'Enter a valid 10-digit Indian mobile number (starts with 6-9)';
    }
    return null;
  }

  void submitPhoneNumber(String rawPhone) {
    final trimmed = rawPhone.trim();
    final err = validatePhone(trimmed);
    if (err != null) {
      emit(state.copyWith(errorMessage: err));
      return;
    }
    emit(
      state.copyWith(
        status: AuthStatus.otpSent,
        phoneNumber: trimmed,
        clearError: true,
      ),
    );
  }

  void backToPhoneEntry() {
    emit(state.copyWith(status: AuthStatus.loggedOut, clearError: true));
  }

  Future<void> verifyOtp(String rawOtp) async {
    final trimmed = rawOtp.trim();
    if (trimmed != AppConstants.demoOtp) {
      emit(
        state.copyWith(
          errorMessage:
              'Invalid OTP. Please enter ${AppConstants.demoOtp} to continue.',
        ),
      );
      return;
    }

    await _repository.saveSession(phoneNumber: state.phoneNumber);

    emit(
      state.copyWith(
        status: AuthStatus.needsSecuritySetup,
        setupBiometricEnabled: false,
        clearError: true,
      ),
    );
  }

  void setSetupBiometric(bool enabled) {
    emit(state.copyWith(setupBiometricEnabled: enabled, clearError: true));
  }

  Future<void> completeSecuritySetup({
    required String pin,
    bool? enableBiometric,
  }) async {
    if (pin.length != 6 || int.tryParse(pin) == null) {
      emit(state.copyWith(errorMessage: 'Please enter a valid 6-digit PIN.'));
      return;
    }

    final useBio = enableBiometric ?? state.setupBiometricEnabled;
    await _repository.saveSecuritySettings(
      pinCode: pin,
      biometricEnabled: useBio,
    );

    emit(
      state.copyWith(
        status: AuthStatus.authenticated,
        pinCode: pin,
        biometricEnabled: useBio,
        enteredPin: '',
        clearError: true,
      ),
    );
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _repository.setBiometricEnabled(enabled);
    emit(state.copyWith(biometricEnabled: enabled, clearError: true));
  }

  Future<void> updatePin(String newPin) async {
    if (newPin.length != 6) return;
    await _repository.updatePin(newPin);
    emit(state.copyWith(pinCode: newPin, clearError: true));
  }

  void verifyPin(String rawPin) {
    final trimmed = rawPin.trim();
    if (trimmed.length != 6) {
      emit(state.copyWith(errorMessage: 'Enter your 6-digit PIN.'));
      return;
    }
    if (trimmed == state.pinCode) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          enteredPin: '',
          clearError: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          enteredPin: '',
          errorMessage: 'Incorrect 6-digit PIN. Please try again.',
        ),
      );
    }
  }

  void forgotPin() {
    emit(
      state.copyWith(
        status: AuthStatus.otpSent,
        enteredPin: '',
        clearError: true,
      ),
    );
  }

  void appendPinDigit(String digit) {
    if (state.enteredPin.length >= 6) return;
    final next = state.enteredPin + digit;
    if (next.length < 6) {
      emit(state.copyWith(enteredPin: next, clearError: true));
      return;
    }
    verifyPin(next);
  }

  void backspacePin() {
    if (state.enteredPin.isEmpty) return;
    emit(
      state.copyWith(
        enteredPin: state.enteredPin.substring(0, state.enteredPin.length - 1),
        clearError: true,
      ),
    );
  }

  Future<bool> authenticateAndSetBiometric(bool enable) async {
    if (!enable) {
      await _repository.setBiometricEnabled(false);
      emit(state.copyWith(biometricEnabled: false, clearError: true));
      return true;
    }
    final ok = await _repository.authenticateBiometrics(
      reason: 'Verify biometrics to enable Face ID / Fingerprint unlock',
    );
    if (ok) {
      await _repository.setBiometricEnabled(true);
      emit(state.copyWith(biometricEnabled: true, clearError: true));
    }
    return ok;
  }

  Future<bool> authenticateSetupBiometric(bool enable) async {
    if (!enable) {
      emit(state.copyWith(setupBiometricEnabled: false, clearError: true));
      return true;
    }
    final ok = await _repository.authenticateBiometrics(
      reason: 'Verify biometrics to enable Face ID / Fingerprint unlock',
    );
    if (ok) {
      emit(state.copyWith(setupBiometricEnabled: true, clearError: true));
    }
    return ok;
  }

  Future<void> unlockWithBiometrics() async {
    final ok = await _repository.authenticateBiometrics(
      reason: 'Unlock 021 Trade',
    );
    if (ok) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          enteredPin: '',
          clearError: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          errorMessage:
              'Biometric authentication cancelled or unavailable. Use your 6-digit PIN.',
        ),
      );
    }
  }

  Future<void> logout() async {
    await _repository.clearSession();
    emit(const AuthState(status: AuthStatus.loggedOut));
  }
}
