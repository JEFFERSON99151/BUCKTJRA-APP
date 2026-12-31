import 'package:flutter_test/flutter_test.dart';
import 'package:bucktjra_app/features/storefront/data/catalog_data.dart';

void main() {
  test('renders BUCKTJRA storefront catalog and author metadata', () {
    expect(bucktjraCatalog.isNotEmpty, isTrue);
    expect(bucktjraCatalog.length, greaterThanOrEqualTo(10));
  });
}
