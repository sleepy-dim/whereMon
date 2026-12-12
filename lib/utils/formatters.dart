import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/types.dart';

String currencySymbol(CurrencyCode currency) {
  switch (currency) {
    case CurrencyCode.EUR:
      return '€';
    case CurrencyCode.GBP:
      return '£';
    case CurrencyCode.JPY:
      return '¥';
    case CurrencyCode.INR:
      return '₹';
    case CurrencyCode.PKR:
      return 'Rs ';
    case CurrencyCode.SAR:
      return 'SAR ';
    case CurrencyCode.AED:
      return 'AED ';
    case CurrencyCode.CAD:
      return 'CA\$';
    case CurrencyCode.AUD:
      return 'A\$';
    case CurrencyCode.USD:
      return '\$';
  }
}

String formatCurrency(double amount, [CurrencyCode currency = CurrencyCode.USD]) {
  String locale = 'en_US';
  switch (currency) {
    case CurrencyCode.EUR:
      locale = 'de_DE';
      break;
    case CurrencyCode.GBP:
      locale = 'en_GB';
      break;
    case CurrencyCode.JPY:
      locale = 'ja_JP';
      break;
    case CurrencyCode.INR:
      locale = 'en_IN';
      break;
    case CurrencyCode.PKR:
      locale = 'en_PK';
      break;
    case CurrencyCode.SAR:
      locale = 'ar_SA';
      break;
    case CurrencyCode.AED:
      locale = 'ar_AE';
      break;
    case CurrencyCode.CAD:
      locale = 'en_CA';
      break;
    case CurrencyCode.AUD:
      locale = 'en_AU';
      break;
    case CurrencyCode.USD:
      locale = 'en_US';
      break;
  }

  try {
    final formatter = NumberFormat.currency(
      locale: locale,
      name: currency.name,
      symbol: currencySymbol(currency),
      decimalDigits: 0,
    );
    return formatter.format(amount);
  } catch (_) {
    return '${currencySymbol(currency)}${amount.toStringAsFixed(0)}';
  }
}

DateTime parseLocalDate(String dateStr) {
  if (dateStr.isEmpty) return DateTime.now();
  final parts = dateStr.split('-');
  if (parts.length != 3) {
    return DateTime.tryParse(dateStr) ?? DateTime.now();
  }
  final year = int.tryParse(parts[0]) ?? DateTime.now().year;
  final month = int.tryParse(parts[1]) ?? 1;
  final day = int.tryParse(parts[2]) ?? 1;
  return DateTime(year, month, day);
}

String formatDateForInput(DateTime d) {
  final year = d.year.toString();
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime getStartOfWeek(DateTime date) {
  final d = DateTime(date.year, date.month, date.day);
  final weekday = d.weekday; // 1 (Mon) .. 7 (Sun)
  return d.subtract(Duration(days: weekday - 1));
}

DateTime getEndOfWeek(DateTime date) {
  return getStartOfWeek(date).add(const Duration(days: 6));
}

DateTime calculateNextDueDate(DateTime currentDate, RecurrenceFrequency frequency) {
  switch (frequency) {
    case RecurrenceFrequency.daily:
      return currentDate.add(const Duration(days: 1));
    case RecurrenceFrequency.weekly:
      return currentDate.add(const Duration(days: 7));
    case RecurrenceFrequency.monthly:
      return DateTime(currentDate.year, currentDate.month + 1, currentDate.day);
    case RecurrenceFrequency.yearly:
      return DateTime(currentDate.year + 1, currentDate.month, currentDate.day);
  }
}

List<DailyGroup> groupTransactionsByDate(List<Transaction> transactions) {
  final groups = <String, List<Transaction>>{};
  for (final t in transactions) {
    groups.putIfAbsent(t.date, () => []).add(t);
  }
  final sortedKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return sortedKeys.map((date) {
    final items = groups[date]!;
    final totalIncome = items
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final totalExpense = items
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    return DailyGroup(
      date: date,
      data: items,
      totalExpense: totalExpense,
      totalIncome: totalIncome,
    );
  }).toList();
}

Color hexToColor(String hex, [Color fallback = const Color(0xFF6B7280)]) {
  var cleaned = hex.trim();
  if (cleaned.startsWith('hsl(')) {
    // Parse hsl(h, s%, l%)
    final inner = cleaned.substring(4, cleaned.length - 1).split(',');
    if (inner.length == 3) {
      final h = double.tryParse(inner[0].trim()) ?? 0;
      final s = (double.tryParse(inner[1].replaceAll('%', '').trim()) ?? 70) / 100;
      final l = (double.tryParse(inner[2].replaceAll('%', '').trim()) ?? 50) / 100;
      return HSLColor.fromAHSL(1.0, h % 360, s.clamp(0.0, 1.0), l.clamp(0.0, 1.0)).toColor();
    }
  }
  if (cleaned.startsWith('#')) cleaned = cleaned.substring(1);
  if (cleaned.length == 6) cleaned = 'FF$cleaned';
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return fallback;
  return Color(value);
}

String colorToHex(Color color) {
  final argb = color.toARGB32();
  return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
}

double hexToHue(String hex) {
  final c = hexToColor(hex);
  return HSLColor.fromColor(c).hue;
}

Color stringToColor(String str, String parentColor, List<Category> allCategories) {
  final isDefaultOther = parentColor.toLowerCase() == '#6b7280';

  int hash = 0;
  for (int i = 0; i < str.length; i++) {
    hash = str.codeUnitAt(i) + ((hash << 5) - hash);
  }
  final normalizedHash = (hash % 1000).abs() / 1000.0;

  if (!isDefaultOther) {
    final baseHue = hexToHue(parentColor);
    final s = (60 + (normalizedHash * 30)) / 100.0;
    final l = (40 + (((normalizedHash * 1337) % 100) / 100.0 * 30)) / 100.0;
    return HSLColor.fromAHSL(1.0, baseHue, s.clamp(0.0, 1.0), l.clamp(0.0, 1.0)).toColor();
  }

  final otherHues = allCategories
      .where((c) => c.name != 'Other' && c.enabled)
      .map((c) => hexToHue(c.color))
      .toList();

  double hue = normalizedHash * 360.0;
  for (int attempt = 0; attempt < 10; attempt++) {
    final tooClose = otherHues.any(
      (h) => (h - hue).abs() < 30 || (h - hue).abs() > 330,
    );
    if (!tooClose) break;
    hue = (hue + 77) % 360.0;
  }

  return HSLColor.fromAHSL(1.0, hue, 0.70, 0.50).toColor();
}

Future<String> saveReceiptImage(String sourcePath) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    if (sourcePath.startsWith(dir.path)) return sourcePath;
    final filename = p.basename(sourcePath).isNotEmpty
        ? p.basename(sourcePath)
        : 'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final destPath = p.join(dir.path, filename);
    await File(sourcePath).copy(destPath);
    return destPath;
  } catch (_) {
    return sourcePath;
  }
}

Future<bool> exportToCsv(
  List<Transaction> transactions,
  List<Category> categories, {
  List<Wallet> wallets = const [],
}) async {
  try {
    final buffer = StringBuffer();
    buffer.writeln(
      'Date,Type,Amount,Category,Note,Source Wallet,Destination Wallet,Original Currency,Original Amount,Exchange Rate',
    );
    for (final t in transactions) {
      final cat = categories.where((c) => c.id == t.categoryId).firstOrNull;
      final catName = cat?.name ??
          (t.type == TransactionType.transfer ? 'Transfer' : t.categoryId);
      final safeNote =
          t.note.isNotEmpty ? '"${t.note.replaceAll('"', '""')}"' : '';
      final sourceWallet =
          wallets.where((w) => w.id == t.walletId).firstOrNull?.name ?? 'Global';
      final destWallet = t.type == TransactionType.transfer
          ? (wallets.where((w) => w.id == t.transferWalletId).firstOrNull?.name ?? '')
          : '';
      buffer.writeln(
        '${t.date},${t.type.name},${t.amount},"$catName",$safeNote,"$sourceWallet","$destWallet",${t.originalCurrency?.name ?? ''},${t.originalAmount ?? ''},${t.exchangeRate ?? ''}',
      );
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'transactions_export.csv'));
    await file.writeAsString(buffer.toString());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Export Transactions',
      ),
    );
    return true;
  } catch (e) {
    debugPrint('Export CSV failed: $e');
    return false;
  }
}

double roundMax(double v) => math.max(0, v);
