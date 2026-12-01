import 'package:equatable/equatable.dart';

/// Represents a user-facing failure returned across repository boundaries.
sealed class AppFailure extends Equatable {
  const AppFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

class InsufficientBalanceFailure extends AppFailure {
  const InsufficientBalanceFailure(super.message);
}

class InsufficientHoldingsFailure extends AppFailure {
  const InsufficientHoldingsFailure(super.message);
}

class OrderExecutionFailure extends AppFailure {
  const OrderExecutionFailure(super.message);
}

class MarketDataFailure extends AppFailure {
  const MarketDataFailure(super.message);
}

class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure(super.message);
}
