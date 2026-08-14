import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final NumberFormat _currency = NumberFormat.currency(symbol: '₱');
  static final DateFormat _day = DateFormat('MMM d, yyyy');
  static final DateFormat _month = DateFormat('MMMM yyyy');
  static final DateFormat _dateTime = DateFormat('MMM d, yyyy h:mm a');

  static String currency(num value) => _currency.format(value);
  static String day(DateTime date) => _day.format(date);
  static String month(DateTime date) => _month.format(date);
  static String dateTime(DateTime date) => _dateTime.format(date);
}
