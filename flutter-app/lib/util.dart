import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'session.dart';

String money(dynamic v, [String? currency]) {
  final c = currency ?? app.currency;
  final symbol = c == 'PHP' ? '₱' : '$c ';
  return NumberFormat.currency(locale: 'en_PH', symbol: symbol, decimalDigits: 2).format(num.tryParse('$v') ?? 0);
}

num toNum(dynamic v) => num.tryParse('$v') ?? 0;

String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String fmtDate(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  final f = '${app.store['date_format'] ?? 'DD/MM/YYYY'}';
  final p = f == 'MM/DD/YYYY' ? 'MM/dd/yyyy' : f == 'YYYY-MM-DD' ? 'yyyy-MM-dd' : 'dd/MM/yyyy';
  return DateFormat(p).format(iso.length == 10 ? d : d.toLocal());
}

String fmtDateTime(String? iso) {
  if (iso == null) return '';
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${fmtDate(iso)} ${DateFormat('h:mm a').format(d.toLocal())}';
}

const paymentLabels = {'cash': 'Cash', 'gcash': 'GCash', 'maya': 'Maya', 'other': 'Card / Other', 'bank_transfer': 'Bank transfer'};

const businessTypes = [
  ['retail', 'Retail Store'], ['grocery', 'Grocery Store'], ['convenience', 'Convenience Store'], ['restaurant', 'Restaurant'],
  ['school_canteen', 'School Canteen'], ['pharmacy', 'Pharmacy'], ['other', 'Other'],
];

final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? passwordProblem(String pw) {
  final p = <String>[];
  if (pw.length < 8) p.add('at least 8 characters');
  if (!RegExp('[a-z]').hasMatch(pw)) p.add('a lowercase letter');
  if (!RegExp('[A-Z]').hasMatch(pw)) p.add('an uppercase letter');
  if (!RegExp('[0-9]').hasMatch(pw)) p.add('a number');
  return p.isEmpty ? null : 'Password needs ${p.join(', ')}.';
}

String newRequestId() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

void showError(BuildContext context, Object e) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Theme.of(context).colorScheme.error));

void showOk(BuildContext context, String msg) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(msg)));

class ProductThumb extends StatelessWidget {
  const ProductThumb(this.url, {super.key, this.size = 48});
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .5);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: size, height: size, color: bg,
        child: (url == null || url!.isEmpty)
            ? Icon(Icons.inventory_2_outlined, size: size * .5, color: Theme.of(context).colorScheme.primary)
            : Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined)),
      ),
    );
  }
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry(this.error, this.onRetry, {super.key});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$error', textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ]),
        ),
      );
}
