import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../config.dart';
import '../session.dart';
import '../util.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  List<Map<String, dynamic>> _products = [];
  Map<String, dynamic>? _menu;
  List<String> _selected = [];
  final _note = TextEditingController();
  bool _markSoldOut = true;
  bool _dirty = false;
  bool _busy = false;
  bool _onlySelected = false;
  String _search = '';
  Object? _error;

  String get _date => '${_menu?['date']}';
  String get _today => '${_menu?['today']}';
  bool get _isToday => _date == _today;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() { _error = null; _menu = null; });
    try {
      final rows = <Map<String, dynamic>>[];
      for (var off = 0; ; off += 500) {
        final res = await rpc('list_products', {'p_store_id': app.storeId, 'p_status': 'active', 'p_sort': 'name', 'p_limit': 500, 'p_offset': off});
        final page = (res['rows'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
        rows.addAll(page);
        if (page.isEmpty || rows.length >= toNum(res['total'])) break;
      }
      _products = rows;
      await _loadMenu(null);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _loadMenu(String? date) async {
    final m = Map<String, dynamic>.from(await rpc('get_menu', {'p_store_id': app.storeId, 'p_date': date}));
    _apply(m);
  }

  void _apply(Map<String, dynamic> m) {
    if (!mounted) return;
    final ids = _products.map((p) => '${p['id']}').toSet();
    setState(() {
      _menu = m;
      _selected = List<String>.from(m['product_ids'] as List).where(ids.contains).toList();
      _note.text = '${m['note'] ?? ''}';
      _markSoldOut = m['mark_sold_out'] != false;
      _dirty = false;
    });
  }

  String _link() {
    final u = Uri.parse('${publicWebUrl}menu.html').replace(queryParameters: {
      's': '${_menu!['token']}',
      if (!_isToday) 'd': _date,
    });
    return u.toString();
  }

  String _dayLabel() {
    if (_isToday) return 'today';
    final t = DateTime.parse(_today).add(const Duration(days: 1));
    if (_date == isoDate(t)) return 'tomorrow';
    return 'on ${fmtDate(_date)}';
  }

  String _shareText() {
    final s = app.store;
    final head = _isToday ? 'Available today at ${s['store_name']}' : 'Menu for ${fmtDate(_date)} at ${s['store_name']}';
    final byId = {for (final p in _products) '${p['id']}': p};
    final lines = _selected.map((id) => byId[id]).whereType<Map<String, dynamic>>().map((p) => '• ${p['name']} — ${money(p['selling_price'])}');
    return [head, '', ...lines, if (_note.text.trim().isNotEmpty) ...['', _note.text.trim()], '', 'See the menu: ${_link()}'].join('\n');
  }

  Future<bool> _save() async {
    setState(() => _busy = true);
    try {
      final m = Map<String, dynamic>.from(await rpc('save_menu', {
        'p_store_id': app.storeId, 'p_date': _date, 'p_product_ids': _selected,
        'p_note': _note.text, 'p_mark_sold_out': _markSoldOut,
      }));
      _apply(m);
      if (mounted) showOk(context, 'Menu saved: ${_selected.length} product${_selected.length == 1 ? '' : 's'} ${_dayLabel()}.');
      return true;
    } catch (e) {
      if (mounted) showError(context, e);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _ensureSaved() async {
    if (_selected.isEmpty) { showError(context, 'Choose at least one product first.'); return false; }
    if (!_dirty && _menu?['saved'] == true) return true;
    return _save();
  }

  Future<void> _pickDate() async {
    final today = DateTime.parse(_today);
    final d = await showDatePicker(context: context, initialDate: DateTime.parse(_date),
        firstDate: today.subtract(const Duration(days: 30)), lastDate: today.add(const Duration(days: 60)));
    if (d == null || isoDate(d) == _date) return;
    if (_dirty) {
      if (!mounted) return;
      final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
        title: const Text('Discard changes?'), content: const Text('You have unsaved changes for this day.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Discard'))],
      ));
      if (ok != true) return;
    }
    try { await _loadMenu(isoDate(d)); } catch (e) { if (mounted) showError(context, e); }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorRetry(_error!, _init);
    if (_menu == null) return const Center(child: CircularProgressIndicator());
    final q = _search.toLowerCase();
    final visible = _products.where((p) {
      if (_onlySelected && !_selected.contains('${p['id']}')) return false;
      return q.isEmpty || '${p['name']} ${p['sku'] ?? ''}'.toLowerCase().contains(q);
    }).toList();

    return Column(children: [
      Material(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(children: [
            Row(children: [
              Expanded(child: Text('Available ${_dayLabel()}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
              TextButton.icon(onPressed: _pickDate, icon: const Icon(Icons.event), label: Text(DateFormat('EEE, MMM d').format(DateTime.parse(_date)))),
            ]),
            Row(children: [
              Expanded(child: TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search product', isDense: true, border: OutlineInputBorder()),
                onChanged: (v) => setState(() => _search = v.trim()),
              )),
              const SizedBox(width: 8),
              FilterChip(label: Text('On menu (${_selected.length})'), selected: _onlySelected, onSelected: (v) => setState(() => _onlySelected = v)),
            ]),
            if (_dirty) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Not saved yet', style: TextStyle(color: Colors.orange))),
          ]),
        ),
      ),
      Expanded(
        child: ListView(children: [
          for (final p in visible)
            CheckboxListTile(
              value: _selected.contains('${p['id']}'),
              secondary: ProductThumb(p['image_url'] as String?, size: 40),
              title: Text('${p['name']}'),
              subtitle: Text('${money(p['selling_price'])} · ${p['stock_quantity']} in stock'),
              onChanged: (v) => setState(() {
                final id = '${p['id']}';
                if (v == true) { _selected.add(id); } else { _selected.remove(id); }
                _dirty = true;
              }),
            ),
          if (visible.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No products.'))),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _note, maxLength: 500, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note for customers (optional)', hintText: 'e.g. Order before 10 AM', border: OutlineInputBorder()),
              onChanged: (_) => setState(() => _dirty = true),
            ),
          ),
          SwitchListTile(
            title: const Text('Show sold-out items as "Sold out"'),
            value: _markSoldOut,
            onChanged: (v) => setState(() { _markSoldOut = v; _dirty = true; }),
          ),
          const SizedBox(height: 8),
        ]),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: OutlinedButton.icon(
              icon: const Icon(Icons.save), label: Text(_busy ? 'Saving…' : 'Save'),
              onPressed: _busy ? null : _save,
            )),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Copy link',
              icon: const Icon(Icons.link),
              onPressed: () async {
                if (!await _ensureSaved()) return;
                await Clipboard.setData(ClipboardData(text: _link()));
                if (context.mounted) showOk(context, 'Link copied. Paste it in Messenger or any chat.');
              },
            ),
            const SizedBox(width: 8),
            Expanded(child: FilledButton.icon(
              icon: const Icon(Icons.share), label: const Text('Share'),
              onPressed: _busy ? null : () async {
                if (!await _ensureSaved()) return;
                await Share.share(_shareText(), subject: '${app.store['store_name']} — menu');
              },
            )),
          ]),
        ),
      ),
    ]);
  }
}
