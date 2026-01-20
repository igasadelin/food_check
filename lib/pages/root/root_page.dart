import 'package:flutter/material.dart';

import '../home/home_page.dart';
import '../scan/scan_page.dart';
import '../history/history_page.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  static _RootPageState? of(BuildContext context) {
    return context.findAncestorStateOfType<_RootPageState>();
  }

  /// Helper: schimbă tab-ul din orice pagină (Home -> Scan etc.)
  static void goToTab(BuildContext context, int index) {
    final st = of(context);
    st?.setTab(index);
  }

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _index = 0;

  void setTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomePage(),
      const ScanPage(),
      const HistoryPage(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: setTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.center_focus_strong_rounded),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
