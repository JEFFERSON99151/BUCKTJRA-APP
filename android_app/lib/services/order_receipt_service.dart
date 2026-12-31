import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'local_orders_service.dart';

class OrderReceiptService {
  static Future<void> preview(LocalOrder order) async {
    await Printing.layoutPdf(name: 'BUCKTJRA-${order.id}.pdf', onLayout: (format) async {
      final doc = pw.Document(title: 'Comprovante BUCKTJRA ${order.id}', author: 'BUCKTJRA');
      doc.addPage(pw.MultiPage(pageFormat: format, margin: const pw.EdgeInsets.all(36), build: (_) => [
        pw.Text('BUCKTJRA', style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFF493078))),
        pw.Text('COMPROVANTE DE PEDIDO', style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
        pw.SizedBox(height: 18),
        pw.Text('Pedido: ${order.id}'),
        pw.Text('Data: ${order.createdAt.toLocal()}'),
        pw.Text('Endereço: ${order.address}'),
        pw.Text('CEP: ${order.postalCode}'),
        pw.Text('Logradouro: ${order.street}'),
        pw.Text('Número: ${order.houseNumber}'),
        pw.Text('Bairro: ${order.district}'),
        pw.Text('Cidade/UF: ${order.city} - ${order.state}'),
        if (order.latitude != null && order.longitude != null)
          pw.Text('Coordenadas: ${order.latitude!.toStringAsFixed(6)}, ${order.longitude!.toStringAsFixed(6)}'),
        if (order.complement.isNotEmpty) pw.Text('Complemento: ${order.complement}'),
        if (order.reference.isNotEmpty) pw.Text('Ponto de referência: ${order.reference}'),
        if (order.deliveryNote.isNotEmpty) pw.Text('Recado para o entregador: ${order.deliveryNote}'),
        pw.Text('Pagamento selecionado: ${order.paymentMethod}'),
        pw.Text('Status: ${order.status}'),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(headers: const ['Produto', 'Qtd.', 'Unitário', 'Total'], data: order.items.map((item) => [item.name, '${item.quantity}', 'R\$ ${item.unitPrice.toStringAsFixed(2)}', 'R\$ ${(item.unitPrice * item.quantity).toStringAsFixed(2)}']).toList()),
        pw.SizedBox(height: 16),
        _row('Subtotal', order.subtotal), _row('Frete', order.shipping), _row('Desconto', order.discount),
        pw.Divider(), _row('TOTAL', order.total, strong: true),
        pw.SizedBox(height: 24),
        pw.Text('Registro local de pedido. Este documento não comprova liquidação financeira nem confirma pagamento junto a banco ou instituição de pagamento.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 24),
        pw.Center(child: pw.Text('Desenvolvido por Jefferson Rhuan de Andrade', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600))),
      ]));
      return doc.save();
    });
  }

  static pw.Widget _row(String label, double value, {bool strong = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(label, style: pw.TextStyle(fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal)),
      pw.Text('R\$ ${value.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal)),
    ]),
  );
}