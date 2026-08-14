import 'package:flutter_test/flutter_test.dart';
import 'package:lelelemon_pos/core/utils/formatters.dart';
import 'package:lelelemon_pos/core/utils/validators.dart';

void main() {
  test('Formatters.currency formats with peso sign', () {
    expect(Formatters.currency(12.5), '₱12.50');
  });

  test('Validators.email rejects malformed addresses', () {
    expect(Validators.email('not-an-email'), isNotNull);
    expect(Validators.email('someone@example.com'), isNull);
  });
}
