import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../util.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const _page = 50;
  final _search = TextEditingController();
  final _rows = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _categories = [];
  String _status = 'active';
  int _total = 0;
  bool _loading = false;
  Object? _error;
  Timer? _debounce;

  bool get _canManage => app.can(['products.manage']);

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final v = await rpc('list_categories', {'p_store_id': app.storeId});
      if (mounted) setState(() => _categories = List<Map<String, dynamic>>.from((v as List).map((e) => Map<String, dynamic>.from(e))));
    } catch (_) {}
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() { _loading = true; _error = null; if (reset) _rows.clear(); });
    try {
      final res = await rpc('list_products', {
        'p_store_id': app.storeId, 'p_search': _search.text.trim().isEmpty ? null : _search.text.trim(),
        'p_status': _status, 'p_sort': 'name', 'p_limit': _page, 'p_offset': _rows.length,
      });
      _rows.addAll((res['rows'] as List).map((e) => Map<String, dynamic>.from(e)));
      _total = toNum(res['total']).toInt();
    } catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleActive(Map<String, dynamic> p) async {
    final active = p['is_active'] == true;
    try {
      await rpc('set_product_active', {'p_store_id': app.storeId, 'p_id': p['id'], 'p_active': !active});
      if (mounted) showOk(context, active ? 'Product archived' : 'Product restored');
      _load(reset: true);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _openForm([Map<String, dynamic>? p]) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => ProductForm(product: p, categories: _categories),
    ));
    if (saved == true) _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(onPressed: _openForm, icon: const Icon(Icons.add), label: const Text('Add Product'))
          : null,
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _search,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search name, SKU or barcode', border: OutlineInputBorder(), isDense: true),
            onChanged: (_) { _debounce?.cancel(); _debounce = Timer(const Duration(milliseconds: 300), () => _load(reset: true)); },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            Text('$_total product${_total == 1 ? '' : 's'}', style: const TextStyle(color: Colors.black54)),
            const Spacer(),
            DropdownButton<String>(
              value: _status,
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active')),
                DropdownMenuItem(value: 'archived', child: Text('Archived')),
                DropdownMenuItem(value: 'all', child: Text('All')),
              ],
              onChanged: (v) { _status = v!; _load(reset: true); },
            ),
          ]),
        ),
        Expanded(child: _list()),
      ]),
    );
  }

  Widget _list() {
    if (_error != null && _rows.isEmpty) return ErrorRetry(_error!, () => _load(reset: true));
    if (_loading && _rows.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_rows.isEmpty) return const Center(child: Text('No products found.'));
    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 300 && _rows.length < _total && !_loading) _load();
          return false;
        },
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: _rows.length + (_rows.length < _total ? 1 : 0),
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            if (i >= _rows.length) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
            final p = _rows[i];
            final stock = toNum(p['stock_quantity']);
            final low = stock <= toNum(p['minimum_stock']);
            return ListTile(
              leading: ProductThumb(p['image_url'] as String?),
              title: Text('${p['name']}', maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text([
                if (p['category_name'] != null) '${p['category_name']}',
                if ('${p['sku'] ?? ''}'.isNotEmpty) 'SKU ${p['sku']}',
                if (p['is_active'] != true) 'Archived',
              ].join(' · ')),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(money(p['selling_price']), style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('$stock in stock', style: TextStyle(fontSize: 12, color: low ? Colors.amber.shade900 : Colors.black54)),
              ]),
              onTap: _canManage ? () => _openForm(p) : null,
              onLongPress: _canManage ? () => _actions(p) : null,
            );
          },
        ),
      ),
    );
  }

  void _actions(Map<String, dynamic> p) {
    showModalBottomSheet(context: context, builder: (ctx) => SafeArea(child: Wrap(children: [
      ListTile(leading: const Icon(Icons.edit), title: const Text('Edit'), onTap: () { Navigator.pop(ctx); _openForm(p); }),
      ListTile(
        leading: Icon(p['is_active'] == true ? Icons.archive_outlined : Icons.unarchive_outlined),
        title: Text(p['is_active'] == true ? 'Archive' : 'Restore'),
        onTap: () { Navigator.pop(ctx); _toggleActive(p); },
      ),
    ])));
  }
}

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, this.product, required this.categories});
  final Map<String, dynamic>? product;
  final List<Map<String, dynamic>> categories;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;
  String? _categoryId;
  bool _busy = false;
  static final _money2 = RegExp(r'^\d+(\.\d{1,2})?$');
  static final _whole = RegExp(r'^\d+$');

  Map<String, dynamic>? get p => widget.product;

  @override
  void initState() {
    super.initState();
    String v(String k, [Object? d]) => '${p?[k] ?? d ?? ''}';
    _c = {
      'name': TextEditingController(text: v('name')),
      'sku': TextEditingController(text: v('sku')),
      'barcode': TextEditingController(text: v('barcode')),
      'cost_price': TextEditingController(text: v('cost_price')),
      'selling_price': TextEditingController(text: v('selling_price')),
      'minimum_stock': TextEditingController(text: v('minimum_stock', app.store['default_low_stock_threshold'])),
      'initial_stock': TextEditingController(text: '0'),
      'description': TextEditingController(text: v('description')),
    };
    _categoryId = p?['category_id'] as String?;
    if (!widget.categories.any((c) => c['id'] == _categoryId)) _categoryId = null;
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    String t(String k) => _c[k]!.text.trim();
    try {
      final data = {
        'name': t('name'), 'sku': t('sku'), 'barcode': t('barcode'), 'category_id': _categoryId ?? '',
        'description': t('description'), 'cost_price': t('cost_price').isEmpty ? '0' : t('cost_price'),
        'selling_price': t('selling_price'), 'minimum_stock': t('minimum_stock'),
      };
      await rpc('save_product', {
        'p_store_id': app.storeId, 'p_id': p?['id'], 'p_data': data,
        'p_initial_stock': p == null ? int.parse(t('initial_stock').isEmpty ? '0' : t('initial_stock')) : 0,
      });
      if (!mounted) return;
      showOk(context, p == null ? 'Product added' : 'Product updated');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) { setState(() => _busy = false); showError(context, e); }
    }
  }

  Widget _field(String k, String label, {String? Function(String)? check, TextInputType? keyboard, int lines = 1, String? hint}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _c[k], keyboardType: keyboard, maxLines: lines,
          decoration: InputDecoration(labelText: label, helperText: hint, border: const OutlineInputBorder()),
          validator: check == null ? null : (v) => check((v ?? '').trim()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const dec = TextInputType.numberWithOptions(decimal: true);
    return Scaffold(
      appBar: AppBar(title: Text(p == null ? 'Add Product' : 'Edit Product')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _field('name', 'Product Name *', check: (v) => v.isEmpty ? 'Product name is required.' : null),
          _field('sku', 'SKU'),
          _field('barcode', 'Barcode'),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String?>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Uncategorized')),
                for (final c in widget.categories) DropdownMenuItem<String?>(value: c['id'] as String, child: Text('${c['name']}')),
              ],
              onChanged: (v) => _categoryId = v,
            ),
          ),
          _field('cost_price', 'Cost Price', keyboard: dec,
              check: (v) => v.isNotEmpty && !_money2.hasMatch(v) ? 'Enter a valid cost (up to 2 decimals).' : null),
          _field('selling_price', 'Selling Price *', keyboard: dec,
              check: (v) => !_money2.hasMatch(v) ? 'Enter a valid price (up to 2 decimals).' : null),
          _field('minimum_stock', 'Minimum Stock', keyboard: TextInputType.number, hint: 'Low-stock alert threshold.',
              check: (v) => v.isNotEmpty && !_whole.hasMatch(v) ? 'Whole number required.' : null),
          if (p == null)
            _field('initial_stock', 'Initial Stock', keyboard: TextInputType.number, hint: 'Recorded as a Stock In movement.',
                check: (v) => v.isNotEmpty && !_whole.hasMatch(v) ? 'Whole number required.' : null)
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('Current stock: ${p!['stock_quantity']}. Change stock on the website (Stock / Inventory) so every change is recorded.',
                  style: const TextStyle(color: Colors.black54)),
            ),
          _field('description', 'Description', lines: 3),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Saving…' : (p == null ? 'Add Product' : 'Save Changes')),
          ),
        ]),
      ),
    );
  }
}
