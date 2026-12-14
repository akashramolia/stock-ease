import 'package:flutter/material.dart';

import '../theme.dart';
import 'dashboard_screen.dart';
import 'items/items_screen.dart';
import 'more_screen.dart';
import 'orders/orders_screen.dart';
import 'parties/parties_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Lets any screen switch the bottom tab.
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _pages = const [
    DashboardScreen(),
    ItemsScreen(),
    OrdersScreen(),
    PartiesScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: HomeShell.tab,
      builder: (context, index, _) {
        return PopScope(
          canPop: index == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) HomeShell.tab.value = 0;
          },
          child: Scaffold(
            body: IndexedStack(index: index, children: _pages),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: NavigationBar(
                selectedIndex: index,
                height: 70,
                backgroundColor: Colors.white,
                indicatorColor: AppColors.purpleSoft,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (i) => HomeShell.tab.value = i,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.inventory_2_outlined),
                    selectedIcon: Icon(Icons.inventory_2_rounded, color: AppColors.primary),
                    label: 'Items',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long_rounded, color: AppColors.primary),
                    label: 'Orders',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.people_alt_outlined),
                    selectedIcon: Icon(Icons.people_alt_rounded, color: AppColors.primary),
                    label: 'Parties',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded, color: AppColors.primary),
                    label: 'More',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
