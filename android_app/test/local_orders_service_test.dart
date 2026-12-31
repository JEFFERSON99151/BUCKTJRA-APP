import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:bucktjra_app/services/local_orders_service.dart';

void main() {
  test('PIX payload uses EMV BR Code fields and a valid CRC16', () {
    final payload = LocalOrdersService.buildPixPayload(
      amount: 125.50,
      txid: 'BJR123456789',
    );
    expect(payload, contains('br.gov.bcb.pix'));
    expect(payload, contains('125.50'));
    final crcIndex = payload.lastIndexOf('6304');
    expect(crcIndex, greaterThan(0));
    final input = payload.substring(0, crcIndex + 4);
    var crc = 0xFFFF;
    for (final byte in ascii.encode(input)) {
      crc ^= byte << 8;
      for (var bit = 0; bit < 8; bit++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    expect(payload.substring(crcIndex + 4), crc.toRadixString(16).toUpperCase().padLeft(4, '0'));
  });
}
