import 'package:trading_app_021/core/error/app_exception.dart';
import 'package:trading_app_021/core/error/app_failure.dart';

/// Maps thrown exceptions into typed [AppFailure] instances.
abstract final class ErrorHandler {
  static AppFailure toFailure(Object error) {
    if (error is AppFailure) return error;
    if (error is StorageException) return StorageFailure(error.message);
    if (error is ValidationException) return ValidationFailure(error.message);
    if (error is InsufficientBalanceException) {
      return InsufficientBalanceFailure(error.message);
    }
    if (error is InsufficientHoldingsException) {
      return InsufficientHoldingsFailure(error.message);
    }
    if (error is OrderExecutionException) {
      return OrderExecutionFailure(error.message);
    }
    if (error is MarketDataException) return MarketDataFailure(error.message);
    if (error is DuplicateItemException) return ValidationFailure(error.message);
    return UnexpectedFailure('An unexpected error occurred: $error');
  }
}
