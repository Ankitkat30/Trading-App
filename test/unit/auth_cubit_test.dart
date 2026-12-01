import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/features/profile/data/repositories/auth_repository_impl.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_cubit.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_state.dart';

import '../helpers/in_memory_persistence_service.dart';

void main() {
  late InMemoryPersistenceService persistence;
  late AuthRepositoryImpl authRepository;
  late AuthCubit cubit;

  setUp(() {
    persistence = InMemoryPersistenceService();
    authRepository = AuthRepositoryImpl(persistence);
    cubit = AuthCubit(authRepository)..initialize();
  });

  tearDown(() async {
    await cubit.close();
  });

  test('completes Phone -> OTP -> Security Setup -> Lock -> Biometric/PIN unlock', () async {
    expect(cubit.state.status, AuthStatus.loggedOut);

    // Invalid Indian phone rejected
    cubit.submitPhoneNumber('12345');
    expect(cubit.state.status, AuthStatus.loggedOut);
    expect(cubit.state.errorMessage, isNotNull);

    // Valid phone accepted -> OTP sent
    cubit.submitPhoneNumber('9876543210');
    expect(cubit.state.status, AuthStatus.otpSent);

    // Wrong OTP rejected
    await cubit.verifyOtp('000000');
    expect(cubit.state.status, AuthStatus.otpSent);
    expect(cubit.state.errorMessage, isNotNull);

    // Correct demo OTP (123456) -> Security setup
    await cubit.verifyOtp(AppConstants.demoOtp);
    expect(cubit.state.status, AuthStatus.needsSecuritySetup);

    // Complete security setup with 6-digit PIN + biometric
    await cubit.completeSecuritySetup(pin: '654321', enableBiometric: true);
    expect(cubit.state.status, AuthStatus.authenticated);

    // Simulate app reopen: new AuthCubit reads persisted settings -> locked
    final reopenedCubit = AuthCubit(authRepository)..initialize();
    expect(reopenedCubit.state.status, AuthStatus.locked);
    expect(reopenedCubit.state.biometricEnabled, isTrue);

    // Unlock via 6-digit PIN
    for (final d in ['6', '5', '4', '3', '2', '1']) {
      reopenedCubit.appendPinDigit(d);
    }
    expect(reopenedCubit.state.status, AuthStatus.authenticated);

    // Logout -> loggedOut
    await reopenedCubit.logout();
    expect(reopenedCubit.state.status, AuthStatus.loggedOut);
    await reopenedCubit.close();
  });

  test('isolates persisted data by phone number across logout and login', () async {
    cubit.submitPhoneNumber('9876543210');
    await cubit.verifyOtp(AppConstants.demoOtp);
    await cubit.completeSecuritySetup(pin: '111111', enableBiometric: false);
    await persistence.writeInt(
      AppConstants.walletBox,
      AppConstants.walletBalanceKey,
      50000000,
    );

    await cubit.logout();
    expect(persistence.activeUserScope, 'default');

    // Second user logs in -> has fresh data (null stored balance)
    cubit.submitPhoneNumber('9988776655');
    await cubit.verifyOtp(AppConstants.demoOtp);
    await cubit.completeSecuritySetup(pin: '222222', enableBiometric: false);
    expect(
      persistence.readInt(
        AppConstants.walletBox,
        AppConstants.walletBalanceKey,
      ),
      isNull,
    );

    // First user logs back in -> original balance restored
    await cubit.logout();
    cubit.submitPhoneNumber('9876543210');
    await cubit.verifyOtp(AppConstants.demoOtp);
    await cubit.completeSecuritySetup(pin: '111111', enableBiometric: false);
    expect(
      persistence.readInt(
        AppConstants.walletBox,
        AppConstants.walletBalanceKey,
      ),
      50000000,
    );
  });
}
