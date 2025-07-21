import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import '../models/product.dart';

class PdfTemplateService {
  static Future<Uint8List> generateModernInvoice({
    required String invoiceId,
    required DateTime date,
    required String phoneNumber,
    required List<Product> items,
    required double totalAmount,
    required String status,
  }) async {
    final pdf = pw.Document();
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
    final dateFormat = DateFormat('dd/MM/yyyy');
    final timeFormat = DateFormat('HH:mm');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Text('TAX INVOICE',
                  style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('Invoice No: $invoiceId'),
              pw.Text('Date: ${dateFormat.format(date)}'),
              pw.Text('Time: ${timeFormat.format(date)}'),
              pw.Divider(),

              // Customer Info
              pw.SizedBox(height: 16),
              pw.Text('Billed To:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text('Phone: $phoneNumber'),
              pw.SizedBox(height: 16),

              // Items Table
              pw.Table.fromTextArray(
                cellAlignment: pw.Alignment.centerLeft,
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                headers: ['S.No', 'Item Name', 'Code', 'Qty', 'Price', 'Total'],
                data: List<List<String>>.generate(
                  items.length,
                  (index) {
                    final item = items[index];
                    final total = item.price * item.quantity;
                    return [
                      '${index + 1}',
                      item.productName,
                      item.proCode,
                      '${item.quantity}',
                      currencyFormat.format(item.price),
                      currencyFormat.format(total),
                    ];
                  },
                ),
                border: pw.TableBorder.all(width: 0.5, color: PdfColors.black),
                headerDecoration: pw.BoxDecoration(color: PdfColors.grey300),
                cellPadding: const pw.EdgeInsets.all(8),
              ),

              // Totals
              pw.SizedBox(height: 16),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 200,
                    child: pw.Table(
                      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
                      border: pw.TableBorder.all(width: 0.5, color: PdfColors.black),
                      children: [
                        pw.TableRow(children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('Subtotal'),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(currencyFormat.format(totalAmount)),
                          ),
                        ]),
                        pw.TableRow(children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('Total',
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(currencyFormat.format(totalAmount),
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),

              // Footer
              pw.SizedBox(height: 24),
              pw.Text(
                'Thank you for your purchase!',
                style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'For queries, contact: support@yourcompany.com',
                style: pw.TextStyle(fontSize: 10),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }
}
