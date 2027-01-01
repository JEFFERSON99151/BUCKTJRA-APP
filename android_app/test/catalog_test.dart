import 'package:flutter_test/flutter_test.dart';

import 'package:bucktjra_app/core/models/product.dart';
import 'package:bucktjra_app/features/storefront/data/catalog.dart';

void main() {
  test('V5 catalog contains 240 products across eight departments', () {
    expect(products, hasLength(240));
    expect(products.map((product) => product.id).toSet(), hasLength(240));
    final departments = products.map((product) => product.category).toSet();
    expect(departments, hasLength(8));
    for (final department in departments) {
      expect(
        products.where((product) => product.category == department),
        hasLength(30),
        reason: department,
      );
    }
  });

  test('every product has five named colors and a local WebP asset', () {
    for (final product in products) {
      expect(product.variants, hasLength(5), reason: product.name);
      expect(
        product.variants.map((variant) => variant.name).toSet(),
        hasLength(5),
        reason: product.name,
      );
      expect(product.imageAsset, startsWith('assets/products/'));
      expect(product.imageAsset, endsWith('.webp'));
      expect(product.discountPercent, greaterThan(0));
      expect(product.rating, inInclusiveRange(4.5, 5.0));
      expect(product.stock, greaterThanOrEqualTo(0));
    }
  });

  test('catalog covers all eight V5 departments', () {
    expect(
      products.map((product) => product.category).toSet(),
      containsAll([
        'Academia & Fitness',
        'Suplementos & Vitaminas',
        'Calçados & Tênis',
        'Infantil & Kids',
        'Moda Masculina & Streetwear',
        'Moda Feminina & Casual',
        'Eletrônicos & Tech',
        'Casa, Escritório & Utilidades',
      ]),
    );
  });

  test('variant lookup preserves the exact selected color', () {
    final product = products.first;
    final selected = product.variants[2];
    expect(product.variantNamed(selected.name), isA<ProductVariant>());
    expect(product.variantNamed(selected.name)?.color, selected.color);
  });
}
