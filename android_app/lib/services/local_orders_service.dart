import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalOrderItem {
  const LocalOrderItem({
    required this.productId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.variant,
  });

  final String productId;
  final String name;
  final double unitPrice;
  final int quantity;
  final String variant;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'unitPrice': unitPrice,
    'quantity': quantity,
    'variant': variant,
  };

  factory LocalOrderItem.fromJson(Map<String, dynamic> json) => LocalOrderItem(
    productId: json['productId'] as String,
    name: json['name'] as String,
    unitPrice: (json['unitPrice'] as num).toDouble(),
    quantity: json['quantity'] as int,
    variant: json['variant'] as String? ?? '',
  );
}

class LocalOrder {
  const LocalOrder({
    required this.id,
    required this.createdAt,
    required this.address,
    required this.paymentMethod,
    required this.items,
    required this.subtotal,
    required this.shipping,
    required this.discount,
    required this.total,
    required this.status,
    this.pixPayload,
    this.postalCode = '',
    this.street = '',
    this.houseNumber = '',
    this.district = '',
    this.city = '',
    this.state = '',
    this.complement = '',
    this.reference = '',
    this.deliveryNote = '',
    this.latitude,
    this.longitude,
  });

  final String id;
  final DateTime createdAt;
  final String address;
  final String paymentMethod;
  final List<LocalOrderItem> items;
  final double subtotal;
  final double shipping;
  final double discount;
  final double total;
  final String status;
  final String? pixPayload;
  final String postalCode;
  final String street;
  final String houseNumber;
  final String district;
  final String city;
  final String state;
  final String complement;
  final String reference;
  final String deliveryNote;
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'address': address,
    'paymentMethod': paymentMethod,
    'items': items.map((item) => item.toJson()).toList(),
    'subtotal': subtotal,
    'shipping': shipping,
    'discount': discount,
    'total': total,
    'status': status,
    'pixPayload': pixPayload,
    'postalCode': postalCode,
    'street': street,
    'houseNumber': houseNumber,
    'district': district,
    'city': city,
    'state': state,
    'complement': complement,
    'reference': reference,
    'deliveryNote': deliveryNote,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory LocalOrder.fromJson(Map<String, dynamic> json) => LocalOrder(
    id: json['id'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    address: json['address'] as String,
    paymentMethod: json['paymentMethod'] as String,
    items: (json['items'] as List<dynamic>)
        .map((item) => LocalOrderItem.fromJson(item as Map<String, dynamic>))
        .toList(),
    subtotal: (json['subtotal'] as num).toDouble(),
    shipping: (json['shipping'] as num).toDouble(),
    discount: (json['discount'] as num).toDouble(),
    total: (json['total'] as num).toDouble(),
    status: json['status'] as String,
    pixPayload: json['pixPayload'] as String?,
    postalCode: json['postalCode'] as String? ?? '',
    street: json['street'] as String? ?? '',
    houseNumber: json['houseNumber'] as String? ?? '',
    district: json['district'] as String? ?? '',
    city: json['city'] as String? ?? '',
    state: json['state'] as String? ?? '',
    complement: json['complement'] as String? ?? '',
    reference: json['reference'] as String? ?? '',
    deliveryNote: json['deliveryNote'] as String? ?? '',
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}

class LocalOrdersService {
  static const _storageKey = 'local_orders';

  static Future<void> saveOrders(List<LocalOrder> orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      orders.map((order) => jsonEncode(order.toJson())).toList(),
    );
  }

  /// Builds a BR Code EMV payload with CRC16-CCITT (PIX static merchant account).
  /// The receiver key below is intentionally a clearly non-payment demo key.
  /// Replace it with a real merchant PIX key before accepting payments.
  static String buildPixPayload({required double amount, required String txid}) {
    String field(String id, String value) =>
        '$id${value.length.toString().padLeft(2, '0')}$value';
    final merchantAccount = field('00', 'br.gov.bcb.pix') +
        field('01', 'demo@bucktjra.invalid');
    final additional = field('05', txid.substring(0, txid.length > 25 ? 25 : txid.length));
    final amountText = amount.toStringAsFixed(2);
    final payload = field('00', '01') +
        field('01', '11') +
        field('26', merchantAccount) +
        field('52', '0000') +
        field('53', '986') +
        field('54', amountText) +
        field('58', 'BR') +
        field('59', 'BUCKTJRA') +
        field('60', 'SAO PAULO') +
        field('62', additional) +
        '6304';
    return '$payload${_crc16(payload).toRadixString(16).toUpperCase().padLeft(4, '0')}';
  }

  static int _crc16(String input) {
    var crc = 0xFFFF;
    for (final byte in ascii.encode(input)) {
      crc ^= byte << 8;
      for (var bit = 0; bit < 8; bit++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return crc;
  }
}
