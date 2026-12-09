import 'package:flutter/material.dart';

import '../session.dart';
import 'cashier.dart';
import 'dashboard.dart';
import 'menu.dart';
import 'products.dart';

class _Section {
  const _Section(this.label, this.icon, this.perms, this.build);
  final String label;
  final IconData icon;
  final List<String> perms;
  final Widget Function() build;
}

final _sections = [
  _Section('Dashboard', Icons.dashboard_outlined, ['dashboard.view'], () => const DashboardScreen()),
  _Section('Cashier', Icons.point_of_sale, ['pos.use'], () => const CashierScreen()),
  _Section('Products', Icons.inventory_2_outlined, ['products.view'], () => const ProductsScreen()),
  _Section("Today's Menu", Icons.restaurant_menu, ['menu.manage'], () => const MenuScreen()),
];

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final allowed = _sections.where((s) => app.can(s.perms)).toList();
    final user = app.user;
    final name = '${user['fullName'] ?? user['email'] ?? ''}';
    if (allowed.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('${app.store['store_name'] ?? 'POS'}')),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Your account has no screens available in the app. Ask your administrator to tick what you can use, or use the website.',
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: app.signOut, child: const Text('Logout')),
          ]),
        )),
      );
    }
    if (_index >= allowed.length) _index = 0;
    final current = allowed[_index];
    return Scaffold(
      appBar: AppBar(title: Text(current.label)),
      drawer: Drawer(
        child: SafeArea(
          child: Column(children: [
            Container(
              width: double.infinity,
              color: const Color(0xFF14532D),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${app.store['store_name'] ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(name, style: const TextStyle(color: Colors.white70)),
                Text('${app.ctx?['role']?['name'] ?? ''}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ]),
            ),
            for (var i = 0; i < allowed.length; i++)
              ListTile(
                leading: Icon(allowed[i].icon),
                title: Text(allowed[i].label),
                selected: i == _index,
                onTap: () { setState(() => _index = i); Navigator.pop(context); },
              ),
            const Spacer(),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () { Navigator.pop(context); app.signOut(); },
            ),
          ]),
        ),
      ),
      body: KeyedSubtree(key: ValueKey(current.label), child: current.build()),
    );
  }
}
