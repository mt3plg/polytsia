import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/services/analytics_service.dart';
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

  // вкладки не окремі маршрути, тому screen_view шлемо самі
  static const _screenNames = ['home', 'catalog', 'bookings', 'profile'];

  @override
  void initState() {
    super.initState();
    context.read<AnalyticsService>().screen(_screenNames[_index]);
  }

  void _select(int i) {
    if (i == _index) return;
    // клавіатура з пошуку каталогу не має їхати на іншу вкладку
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _index = i);
    context.read<AnalyticsService>().screen(_screenNames[i]);
  }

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
