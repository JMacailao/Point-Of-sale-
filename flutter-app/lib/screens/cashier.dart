import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../session.dart';
import '../util.dart';

class _Line {
  _Line(this.product, this.quantity);
  Map<String, dynamic> product;
  int quantity;
  String get id => '${product['id']}';
  int get stock => toNum(product['stock_quantity']).toInt();
}

int _cents(dynamic v) => (toNum(v) * 100).round();
String _m(int cents) => money(cents / 100);

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});
  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  String? _category;
  Object? _error;
  bool _loading = true;
  final List<_Line> _cart = [];
  String _discountType = 'none';
  String _discountValue = '';
  String _requestId = newRequestId();
  Timer? _debounce;

  bool get _canDiscount => app.can(['sales.discount']) || app.store['allow_cashier_discount'] == true;
  num get _discountLimit => app.can(['sales.discount']) ? 100 : toNum(app.store['max_discount_percent']);

  @override
  void initState() {
    super.initState();
    rpc('list_categories', {'p_store_id': app.storeId}).then((v) {
      if (mounted) setState(() => _categories = List<Map<String, dynamic>>.from((v as List).map((e) => Map<String, dynamic>.from(e))));
    }).catchError((_) {});
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await rpc('list_products', {
        'p_store_id': app.storeId, 'p_search': _search.text.trim().isEmpty ? null : _search.text.trim(),
        'p_category_id': _category, 'p_status': 'active', 'p_limit': 200,
      });
      _products = List<Map<String, dynamic>>.from((res['rows'] as List).map((e) => Map<String, dynamic>.from(e)));
      // keep cart stock numbers fresh
      for (final l in _cart) {
        final p = _products.where((x) => '${x['id']}' == l.id);
        if (p.isNotEmpty) l.product = p.first;
      }
    } catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _lookup(String code) async {
    try {
      final p = Map<String, dynamic>.from(await rpc('lookup_product', {'p_store_id': app.storeId, 'p_code': code}));
      _add(p);
      _search.clear();
      _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _add(Map<String, dynamic> p) {
    final line = _cart.where((l) => l.id == '${p['id']}').firstOrNull;
    final next = (line?.quantity ?? 0) + 1;
    final stock = toNum(p['stock_quantity']).toInt();
    if (next > stock) {
      showError(context, stock <= 0 ? '${p['name']} is out of stock' : 'Only $stock of ${p['name']} in stock');
      return;
    }
    setState(() {
      if (line == null) {
        _cart.add(_Line(p, 1));
      } else {
        line.quantity = next;
      }
    });
  }

  void _setQty(_Line l, int q) {
    setState(() {
      if (q <= 0) {
        _cart.remove(l);
      } else {
        if (q > l.stock) showError(context, 'Only ${l.stock} of ${l.product['name']} in stock');
        l.quantity = q.clamp(1, l.stock);
      }
    });
  }

  void _reset() => setState(() { _cart.clear(); _discountType = 'none'; _discountValue = ''; _requestId = newRequestId(); });

  ({int subtotal, int discount, int tax, int total, double pct, int items}) _totals() {
    final s = app.store;
    final subtotal = _cart.fold<int>(0, (a, l) => a + _cents(l.product['selling_price']) * l.quantity);
    final value = toNum(_discountValue);
    var discount = 0;
    if (_discountType == 'amount') discount = (value * 100).round().clamp(0, subtotal);
    if (_discountType == 'percent') discount = (subtotal * (value.clamp(0, 100)) / 100).round();
    final taxable = subtotal - discount;
    var tax = 0, total = taxable;
    final r = toNum(s['tax_rate']);
    if (s['tax_enabled'] == true && r > 0) {
      if (s['tax_inclusive'] == true) {
        tax = (taxable * r / (100 + r)).round();
      } else {
        tax = (taxable * r / 100).round();
        total = taxable + tax;
      }
    }
    return (subtotal: subtotal, discount: discount, tax: tax, total: total,
        pct: subtotal == 0 ? 0 : discount * 100 / subtotal, items: _cart.fold(0, (a, l) => a + l.quantity));
  }

  String? _cartProblem() {
    final t = _totals();
    if (_cart.isEmpty) return 'Cart is empty';
    if (_discountType != 'none' && t.pct > _discountLimit + 1e-9) return 'Discount exceeds the $_discountLimit% limit';
    return null;
  }

  // ------------------------------------------------------------------ UI
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final products = _productPane();
    if (wide) {
      return Row(children: [
        Expanded(flex: 3, child: products),
        const VerticalDivider(width: 1),
        SizedBox(width: 380, child: _cartPane()),
      ]);
    }
    final t = _totals();
    return Stack(children: [
      Padding(padding: EdgeInsets.only(bottom: _cart.isEmpty ? 0 : 72), child: products),
      if (_cart.isNotEmpty)
        Positioned(
          left: 12, right: 12, bottom: 12,
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _openCartSheet,
            child: Row(children: [
              const Icon(Icons.shopping_cart),
              const SizedBox(width: 8),
              Text('${t.items} item${t.items == 1 ? '' : 's'}'),
              const Spacer(),
              Text(_m(t.total), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
    ]);
  }

  void _openCartSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        return FractionallySizedBox(heightFactor: .9, child: _cartPane(onChanged: () => setSheet(() {}), close: () => Navigator.pop(ctx)));
      }),
    ).then((_) => setState(() {}));
  }

  Widget _productPane() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: TextField(
          controller: _search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search), hintText: 'Search product, or type SKU / barcode + Enter',
            border: const OutlineInputBorder(), isDense: true,
            suffixIcon: _search.text.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () { _search.clear(); _load(); }),
          ),
          textInputAction: TextInputAction.search,
          onChanged: (_) { _debounce?.cancel(); _debounce = Timer(const Duration(milliseconds: 300), _load); setState(() {}); },
          onSubmitted: (v) { if (v.trim().isNotEmpty) _lookup(v.trim()); },
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final c in [<String, dynamic>{'id': null, 'name': 'All'}, ..._categories])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text('${c['name']}'), selected: _category == c['id'],
                onSelected: (_) { _category = c['id'] as String?; _load(); },
              ),
            ),
        ]),
      ),
      Expanded(child: _productGrid()),
    ]);
  }

  Widget _productGrid() {
    if (_error != null) return ErrorRetry(_error!, _load);
    if (_loading && _products.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_products.isEmpty) return const Center(child: Text('No products found.'));
    return RefreshIndicator(
      onRefresh: _load,
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, mainAxisExtent: 196, crossAxisSpacing: 8, mainAxisSpacing: 8),
        itemCount: _products.length,
        itemBuilder: (_, i) {
          final p = _products[i];
          final inCart = _cart.where((l) => l.id == '${p['id']}').fold(0, (a, l) => a + l.quantity);
          final stock = toNum(p['stock_quantity']).toInt();
          final out = stock - inCart <= 0;
          final low = stock <= toNum(p['minimum_stock']);
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: out ? null : () => _add(p),
              child: Opacity(
                opacity: out ? .5 : 1,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Center(child: Stack(children: [
                      ProductThumb(p['image_url'] as String?, size: 84),
                      if (inCart > 0) Positioned(right: 0, top: 0, child: CircleAvatar(radius: 12, child: Text('$inCart', style: const TextStyle(fontSize: 12)))),
                    ])),
                    const SizedBox(height: 6),
                    Text('${p['name']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(money(p['selling_price']), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                    Text(out && stock <= 0 ? 'Out of stock' : '$stock in stock',
                        style: TextStyle(fontSize: 12, color: low ? Colors.amber.shade900 : Colors.black54)),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _cartPane({VoidCallback? onChanged, VoidCallback? close}) {
    void changed(VoidCallback f) { f(); onChanged?.call(); }
    final t = _totals();
    final problem = _cartProblem();
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(children: [
        ListTile(
          title: Text('Cart (${t.items})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          trailing: _cart.isEmpty ? null : TextButton.icon(
            icon: const Icon(Icons.delete_outline), label: const Text('Clear'),
            onPressed: () async {
              final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
                title: const Text('Cancel transaction?'), content: const Text('All items in the cart will be removed.'),
                actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear Cart'))],
              ));
              if (ok == true) { changed(_reset); close?.call(); }
            },
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _cart.isEmpty
              ? const Center(child: Text('Tap a product to add it.'))
              : ListView(children: [
                  for (final l in _cart)
                    ListTile(
                      title: Text('${l.product['name']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${money(l.product['selling_price'])} · ${_m(_cents(l.product['selling_price']) * l.quantity)}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => changed(() => _setQty(l, l.quantity - 1))),
                        Text('${l.quantity}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.add_circle_outline),
                            onPressed: l.quantity >= l.stock ? null : () => changed(() => _setQty(l, l.quantity + 1))),
                      ]),
                    ),
                ]),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            if (_canDiscount && _cart.isNotEmpty) Row(children: [
              const Text('Discount'),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _discountType,
                items: const [
                  DropdownMenuItem(value: 'none', child: Text('None')),
                  DropdownMenuItem(value: 'amount', child: Text('Amount')),
                  DropdownMenuItem(value: 'percent', child: Text('Percent %')),
                ],
                onChanged: (v) => changed(() => setState(() { _discountType = v!; _discountValue = ''; })),
              ),
              const SizedBox(width: 8),
              if (_discountType != 'none') Expanded(child: TextField(
                key: ValueKey(_discountType),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(isDense: true, hintText: _discountType == 'percent' ? 'max $_discountLimit%' : '0.00'),
                onChanged: (v) => changed(() => setState(() => _discountValue = v)),
              )),
            ]),
            _row('Subtotal', _m(t.subtotal)),
            if (t.discount > 0) _row('Discount', '−${_m(t.discount)}'),
            if (t.tax > 0) _row(app.store['tax_inclusive'] == true ? 'VAT (included)' : 'Tax', _m(t.tax)),
            _row('Total', _m(t.total), bold: true),
            const SizedBox(height: 8),
            if (problem != null && _cart.isNotEmpty) Text(problem, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              icon: const Icon(Icons.payments),
              label: Text('Pay ${_m(t.total)}'),
              onPressed: problem != null ? null : () async {
                final sale = await _openPayment(t.total);
                if (sale != null) {
                  close?.call();
                  _reset();
                  _load();
                  if (mounted) _showReceipt(sale);
                }
              },
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(k, style: TextStyle(fontSize: bold ? 18 : 14, fontWeight: bold ? FontWeight.bold : null)),
          const Spacer(),
          Text(v, style: TextStyle(fontSize: bold ? 20 : 14, fontWeight: bold ? FontWeight.bold : null)),
        ]),
      );

  Future<Map<String, dynamic>?> _openPayment(int total) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (ctx) => _PaymentSheet(total: total, submit: (method, received, reference) async {
        final cashLike = method == 'cash' || method == 'other';
        final res = Map<String, dynamic>.from(await rpc('process_sale', {
          'p_store_id': app.storeId, 'p_client_request_id': _requestId,
          'p_items': [for (final l in _cart) {'product_id': l.id, 'quantity': l.quantity}],
          'p_discount_type': _discountType, 'p_discount_value': _discountType == 'none' ? 0 : toNum(_discountValue),
          'p_payment_method': method, 'p_amount_received': cashLike && received != null ? received : null,
          'p_reference_number': (reference ?? '').trim().isEmpty ? null : reference!.trim(),
        }));
        final sale = Map<String, dynamic>.from(await rpc('get_sale', {'p_store_id': app.storeId, 'p_sale_id': res['sale_id']}));
        if (ctx.mounted) {
          showOk(ctx, res['duplicate'] == true
              ? 'This payment was already recorded as ${res['transaction_number']}'
              : 'Payment completed · ${res['transaction_number']}');
        }
        return sale;
      }, onStockError: _load),
    );
  }

  void _showReceipt(Map<String, dynamic> sale) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReceiptScreen(sale: sale)));
  }
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.total, required this.submit, required this.onStockError});
  final int total;
  final Future<Map<String, dynamic>> Function(String method, num? received, String? reference) submit;
  final VoidCallback onStockError;
  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  String _method = 'cash';
  final _received = TextEditingController();
  final _reference = TextEditingController();
  bool _busy = false;
  String? _error;

  int get _rc => (toNum(_received.text) * 100).round();

  String? get _problem {
    if (_method == 'cash' && (_received.text.isEmpty || _rc < widget.total)) return 'Cash received is less than the total';
    if (_method == 'other' && _received.text.isNotEmpty && _rc < widget.total) return 'Amount received is less than the total';
    if ((_method == 'gcash' || _method == 'maya') && _reference.text.trim().length < 4) return 'Enter the reference number';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cashLike = _method == 'cash' || _method == 'other';
    final quick = <int>{widget.total, ...[20, 50, 100, 200, 500, 1000].map((x) => x * 100).where((x) => x >= widget.total)}.take(5);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Amount due', style: Theme.of(context).textTheme.labelLarge),
          Text(_m(widget.total), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'cash', label: Text('Cash')),
              ButtonSegment(value: 'gcash', label: Text('GCash')),
              ButtonSegment(value: 'maya', label: Text('Maya')),
              ButtonSegment(value: 'other', label: Text('Card')),
            ],
            selected: {_method},
            onSelectionChanged: (s) => setState(() { _method = s.first; _received.clear(); _reference.clear(); }),
          ),
          const SizedBox(height: 12),
          if (cashLike) ...[
            TextField(
              controller: _received, autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: _method == 'cash' ? 'Cash received' : 'Amount received (optional)', border: const OutlineInputBorder()),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: [
              for (final q in quick)
                ActionChip(label: Text(q == widget.total ? 'Exact' : _m(q)), onPressed: () => setState(() => _received.text = (q / 100).toStringAsFixed(2))),
            ]),
            const SizedBox(height: 8),
            Text('Change: ${_m((_rc - widget.total).clamp(0, 1 << 40))}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ],
          if (!cashLike || _method == 'other') ...[
            const SizedBox(height: 8),
            TextField(
              controller: _reference,
              decoration: InputDecoration(labelText: _method == 'other' ? 'Reference (optional)' : 'Reference number', border: const OutlineInputBorder()),
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (_error != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _busy || _problem != null ? null : () async {
              setState(() { _busy = true; _error = null; });
              try {
                final sale = await widget.submit(_method, _received.text.isEmpty ? null : toNum(_received.text), _reference.text);
                if (context.mounted) Navigator.pop(context, sale);
              } on ApiError catch (e) {
                setState(() { _busy = false; _error = e.message; });
                if (['INSUFFICIENT_STOCK', 'PRODUCT_UNAVAILABLE'].contains(e.code)) widget.onStockError();
              } catch (e) {
                setState(() { _busy = false; _error = '$e'; });
              }
            },
            child: Text(_busy ? 'Processing…' : (_problem ?? 'Confirm payment')),
          ),
        ]),
      ),
    );
  }
}

String receiptText(Map<String, dynamic> sale) {
  final s = app.store;
  final b = StringBuffer();
  b.writeln('${s['store_name'] ?? ''}');
  if ('${s['store_address'] ?? ''}'.isNotEmpty) b.writeln('${s['store_address']}');
  if ('${s['contact_number'] ?? ''}'.isNotEmpty) b.writeln('${s['contact_number']}');
  b.writeln('--------------------------------');
  b.writeln('No: ${sale['transaction_number']}');
  b.writeln('Date: ${fmtDateTime(sale['created_at'] as String?)}');
  if (sale['cashier_name'] != null) b.writeln('Cashier: ${sale['cashier_name']}');
  b.writeln('--------------------------------');
  for (final it in (sale['items'] as List? ?? [])) {
    b.writeln('${it['product_name']}');
    b.writeln('  ${it['quantity']} x ${money(it['unit_price'])} = ${money(it['subtotal'])}');
  }
  b.writeln('--------------------------------');
  b.writeln('Subtotal: ${money(sale['subtotal'])}');
  if (toNum(sale['discount']) > 0) b.writeln('Discount: -${money(sale['discount'])}');
  if (toNum(sale['tax_amount']) > 0) b.writeln('${sale['tax_inclusive'] == true ? 'VAT (included)' : 'Tax'}: ${money(sale['tax_amount'])}');
  b.writeln('TOTAL: ${money(sale['total_amount'])}');
  b.writeln('Paid by: ${paymentLabels[sale['payment_method']] ?? sale['payment_method']}');
  if (sale['amount_received'] != null) b.writeln('Received: ${money(sale['amount_received'])}');
  if (toNum(sale['change_amount']) > 0) b.writeln('Change: ${money(sale['change_amount'])}');
  if ('${s['receipt_footer'] ?? ''}'.isNotEmpty) { b.writeln(); b.writeln('${s['receipt_footer']}'); }
  return b.toString();
}

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.sale});
  final Map<String, dynamic> sale;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment completed')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: SelectableText(receiptText(sale), style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
        )),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.share), label: const Text('Share receipt'),
          onPressed: () => Share.share(receiptText(sale), subject: 'Receipt ${sale['transaction_number']}'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: const Icon(Icons.add_shopping_cart), label: const Text('New Sale'),
          onPressed: () => Navigator.pop(context),
        ),
      ]),
    );
  }
}
