import 'package:trading_app_021/core/error/app_failure.dart';

/// Functional result wrapper for repository and use-case boundaries.
sealed class AppResult<T> {
  const AppResult();

  bool get isSuccess => this is AppSuccess<T>;
  bool get isFailure => this is AppResultFailure<T>;

  R when<R>({
    required R Function(T data) success,
    required R Function(AppFailure failure) failure,
  }) {
    return switch (this) {
      AppSuccess<T>(:final data) => success(data),
      AppResultFailure<T>(failure: final err) => failure(err),
    };
  }
}

final class AppSuccess<T> extends AppResult<T> {
  const AppSuccess(this.data);
  final T data;
}

final class AppResultFailure<T> extends AppResult<T> {
  const AppResultFailure(this.failure);
  final AppFailure failure;
}
