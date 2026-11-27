import 'package:flutter/material.dart';

import '../../core/widgets/brand_tab_bar.dart';
import '../bookings/bookings_screen.dart';
import '../catalog/catalog_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';

// вкладки після входу. IndexedStack щоб не губилась прокрутка
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialTab = homeTab});

  static const homeTab = 0;
  static const catalogTab = 1;
  static const bookingsTab = 2;
  static const profileTab = 3;

  final int initialTab;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _tabs = [
    BrandTab('Головна', 'house'),
    BrandTab('Каталог', 'layout-grid'),
    BrandTab('Бронювання', 'calendar'),
    BrandTab('Профіль', 'user'),
  ];

  late int _index = widget.initialTab;

  void _select(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onOpenCatalog: () => _select(MainShell.catalogTab),
            onOpenBookings: () => _select(MainShell.bookingsTab),
          ),
          const CatalogScreen(),
          BookingsScreen(onNewBooking: () => _select(MainShell.catalogTab)),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BrandTabBar(tabs: _tabs, currentIndex: _index, onTap: _select),
    );
  }
}
