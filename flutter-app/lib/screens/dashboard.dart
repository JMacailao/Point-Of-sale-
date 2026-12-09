import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../util.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _preset = 'today';
  Future<Map<String, dynamic>>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final now = DateTime.now();
    final from = switch (_preset) {
      '7d' => now.subtract(const Duration(days: 6)),
      'month' => DateTime(now.year, now.month, 1),
      _ => now,
    };
    setState(() {
      _future = rpc('dashboard_summary', {'p_store_id': app.storeId, 'p_from': isoDate(from), 'p_to': isoDate(now)})
          .then((v) => Map<String, dynamic>.from(v));
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return ErrorRetry(snap.error!, _load);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          final label = {'today': "Today's sales", '7d': 'Last 7 days', 'month': 'This month'}[_preset]!;
          final recent = List<Map<String, dynamic>>.from((d['recent_sales'] as List).map((e) => Map<String, dynamic>.from(e)));
          final best = List<Map<String, dynamic>>.from((d['best_sellers'] as List).map((e) => Map<String, dynamic>.from(e)));
          return ListView(padding: const EdgeInsets.all(12), children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'today', label: Text('Today')),
                ButtonSegment(value: '7d', label: Text('7 days')),
                ButtonSegment(value: 'month', label: Text('Month')),
              ],
              selected: {_preset},
              onSelectionChanged: (s) { _preset = s.first; _load(); },
            ),
            if (!app.can(['sales.view_all'])) const Padding(
              padding: EdgeInsets.only(top: 8), child: Text('Showing your own sales.', style: TextStyle(color: Colors.black54))),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.7,
              children: [
                _stat(context, Icons.shopping_cart_outlined, label, money(d['total_sales'])),
                _stat(context, Icons.receipt_long, 'Transactions', '${d['transactions']}', sub: '${d['items_sold']} items sold'),
                _stat(context, Icons.payments_outlined, 'Cash', money(d['cash_sales'])),
                _stat(context, Icons.credit_card, 'Card / GCash / Maya', money(d['non_cash_sales'])),
                _stat(context, Icons.inventory_2_outlined, 'Products', '${d['total_products']}'),
                _stat(context, Icons.warning_amber, 'Low stock', '${d['low_stock_count']}', warn: toNum(d['low_stock_count']) > 0),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Recent sales', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 6),
            Card(child: recent.isEmpty
                ? const Padding(padding: EdgeInsets.all(16), child: Text('No sales yet.'))
                : Column(children: [
                    for (final s in recent) ListTile(
                      dense: true,
                      title: Text('${s['transaction_number']}'),
                      subtitle: Text('${fmtDateTime(s['created_at'])} · ${paymentLabels[s['payment_method']] ?? s['payment_method']}'),
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(money(s['total_amount']), style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (s['status'] == 'refunded') const Text('Refunded', style: TextStyle(color: Colors.red, fontSize: 12)),
                      ]),
                    ),
                  ])),
            const SizedBox(height: 16),
            const Text('Best sellers', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 6),
            Card(child: best.isEmpty
                ? const Padding(padding: EdgeInsets.all(16), child: Text('No items sold yet.'))
                : Column(children: [
                    for (final b in best) ListTile(
                      dense: true, title: Text('${b['product_name']}'), subtitle: Text('${b['quantity']} sold'),
                      trailing: Text(money(b['revenue'])),
                    ),
                  ])),
          ]);
        },
      ),
    );
  }

  Widget _stat(BuildContext context, IconData icon, String k, String v, {String? sub, bool warn = false}) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Row(children: [
              Icon(icon, size: 18, color: warn ? Colors.amber.shade800 : Theme.of(context).colorScheme.primary),
              const SizedBox(width: 6),
              Expanded(child: Text(k, style: const TextStyle(fontSize: 12, color: Colors.black54), overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 4),
            FittedBox(child: Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
            if (sub != null) Text(sub, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ]),
        ),
      );
}
