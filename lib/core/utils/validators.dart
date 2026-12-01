/// Input validation helpers for trading and watchlist operations.
abstract final class Validators {
  /// Validates a positive integer order quantity string.
  ///
  /// Returns `null` when valid, or a user-friendly error message.
  static String? validateOrderQuantity(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Enter a quantity';
    }
    final trimmed = raw.trim();
    if (trimmed.contains('.')) {
      return 'Fractional quantities are not allowed';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Enter a valid whole number';
    }
    if (parsed <= 0) {
      return 'Quantity must be greater than zero';
    }
    if (parsed > 1000000) {
      return 'Maximum order quantity is 10,00,000 shares';
    }
    return null;
  }

  /// Validates a watchlist name.
  static String? validateWatchlistName(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Watchlist name cannot be empty';
    }
    if (raw.trim().length > 30) {
      return 'Watchlist name must be 30 characters or fewer';
    }
    return null;
  }
}
