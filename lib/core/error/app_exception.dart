/// Base exception for domain and infrastructure errors.
sealed class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

class StorageException extends AppException {
  const StorageException(super.message, [super.cause]);
}

class ValidationException extends AppException {
  const ValidationException(super.message, [super.cause]);
}

class InsufficientBalanceException extends AppException {
  const InsufficientBalanceException(super.message, [super.cause]);
}

class InsufficientHoldingsException extends AppException {
  const InsufficientHoldingsException(super.message, [super.cause]);
}

class OrderExecutionException extends AppException {
  const OrderExecutionException(super.message, [super.cause]);
}

class MarketDataException extends AppException {
  const MarketDataException(super.message, [super.cause]);
}

class DuplicateItemException extends AppException {
  const DuplicateItemException(super.message, [super.cause]);
}
