import 'package:flutter/material.dart';
import 'components_tab.dart';
import 'reports_tab.dart';

class MainScreen extends StatefulWidget {
  final Future<void> Function() onCloseDb;
  const MainScreen({super.key, required this.onCloseDb});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedTab = 0;
  final List<String> _tabs = ['Компоненти', 'Звіти'];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWide = constraints.maxWidth > 900;
        return Scaffold(
          body: Row(
            children: [
              NavigationDrawer(
                selectedIndex: _selectedTab,
                onDestinationSelected: (int index) {
                  setState(() => _selectedTab = index);
                },
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32.0),
                    child: Center(
                      child: Text(
                        'Меню',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  NavigationDrawerDestination(
                    icon: const Icon(Icons.widgets),
                    label: const Text('Компоненти'),
                  ),
                  NavigationDrawerDestination(
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('Звіти'),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Закрити базу'),
                    onTap: () async {
                      await widget.onCloseDb();
                    },
                  ),
                ],
              ),
              Expanded(
                child: Container(
                  color: Theme.of(context).colorScheme.surface,
                  child: IndexedStack(
                    index: _selectedTab,
                    children: [
                      ComponentsTab(isWide: isWide),
                      const ReportsTab(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
