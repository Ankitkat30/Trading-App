import 'package:intl/intl.dart';

/// Date and timestamp formatting helpers.
abstract final class DateFormatter {
  static final DateFormat _timeWithSeconds = DateFormat('HH:mm:ss');
  static final DateFormat _orderTimestamp = DateFormat('dd MMM yyyy, hh:mm:ss a');

  static String formatTickTime(DateTime dateTime) {
    return _timeWithSeconds.format(dateTime);
  }

  static String formatOrderTimestamp(DateTime dateTime) {
    return _orderTimestamp.format(dateTime);
  }
}
