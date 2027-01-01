import 'package:flutter/material.dart';

@immutable
class ProductVariant {
  const ProductVariant(this.name, this.color);
  final String name;
  final Color color;
}

@immutable
class Product {
  const Product(
    this.id,
    this.name,
    this.category,
    this.price,
    this.oldPrice,
    this.rating,
    this.description,
    this.icon, {
    this.variants = const [],
    this.imageAsset = '',
    this.specifications = const [],
    this.reviewCount = 0,
    this.stock = 99,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final double price;
  final double oldPrice;
  final double rating;
  final IconData icon;
  final List<ProductVariant> variants;
  final String imageAsset;
  final List<String> specifications;
  final int reviewCount;
  final int stock;

  Product copyWith({double? price, int? stock}) => Product(
    id, name, category, price ?? this.price, oldPrice, rating, description, icon,
    variants: variants,
    imageAsset: imageAsset,
    specifications: specifications,
    reviewCount: reviewCount,
    stock: stock ?? this.stock,
  );

  int get discountPercent {
    if (oldPrice <= 0 || oldPrice <= price) return 0;
    return (((oldPrice - price) / oldPrice) * 100).round();
  }

  ProductVariant? variantNamed(String name) {
    for (final variant in variants) {
      if (variant.name == name) return variant;
    }
    return null;
  }
}
