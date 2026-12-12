import 'package:flutter/foundation.dart' hide Category;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/types.dart';
import '../utils/formatters.dart';

Future<bool> generatePdfReport(
  List<Transaction> transactions,
  List<Category> categories,
  DateTime viewDate,
  ReportPeriod reportPeriod,
  CurrencyCode currency,
) async {
  try {
    final income = transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final expense = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final net = income - expense;

    final expenseCategories = categories
        .where((c) => c.type == TransactionType.expense)
        .map((c) {
          final amount = transactions
              .where((t) =>
                  t.type == TransactionType.expense && t.categoryId == c.id)
              .fold(0.0, (s, t) => s + t.amount);
          return MapEntry(c, amount);
        })
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final doc = pw.Document();
    final dateFmt = DateFormat.yMMMd();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 16),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFFFD700), width: 2),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'Where Money',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'FINANCIAL REPORT: ${reportPeriod.name.toUpperCase()} OF ${dateFmt.format(viewDate)}',
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _summaryCard(
                'TOTAL INCOME',
                '+${formatCurrency(income, currency)}',
                const PdfColor.fromInt(0xFF4ECDC4),
              ),
              pw.SizedBox(width: 12),
              _summaryCard(
                'TOTAL EXPENSES',
                '-${formatCurrency(expense, currency)}',
                const PdfColor.fromInt(0xFFFF6B6B),
              ),
              pw.SizedBox(width: 12),
              _summaryCard(
                'NET CASH FLOW',
                formatCurrency(net, currency),
                net >= 0
                    ? const PdfColor.fromInt(0xFF4ECDC4)
                    : const PdfColor.fromInt(0xFFFF6B6B),
              ),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Top Expenses by Category',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (expenseCategories.isEmpty)
            pw.Text(
              'No expenses recorded in this period.',
              style: const pw.TextStyle(color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: ['Category', 'Amount'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
              },
              data: expenseCategories
                  .map((e) => [
                        e.key.name,
                        '-${formatCurrency(e.value, currency)}',
                      ])
                  .toList(),
            ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Transaction Log',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (transactions.isEmpty)
            pw.Text(
              'No transactions in this period.',
              style: const pw.TextStyle(color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Category / Note', 'Amount'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
              },
              data: transactions.map((t) {
                final catName = categories
                        .where((c) => c.id == t.categoryId)
                        .firstOrNull
                        ?.name ??
                    t.categoryId;
                final noteStr = t.note.isNotEmpty ? ' - ${t.note}' : '';
                final sign = t.type == TransactionType.income ? '+' : '-';
                return [
                  dateFmt.format(parseLocalDate(t.date)),
                  '$catName$noteStr',
                  '$sign${formatCurrency(t.amount, currency)}',
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 24),
          pw.Center(
            child: pw.Text(
              'Generated by Where Money App on ${dateFmt.format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
            ),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'where_money_report_${formatDateForInput(viewDate)}.pdf',
    );
    return true;
  } catch (e) {
    debugPrint('Failed to generate PDF: $e');
    return false;
  }
}

pw.Widget _summaryCard(String label, String value, PdfColor valueColor) {
  return pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    ),
  );
}
