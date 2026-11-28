import 'package:flutter/material.dart';
import '../../../catalog/presentation/pages/map_page.dart';
import '../../../explore/presentation/pages/explore_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../trips/presentation/pages/trips_page.dart';
import 'home_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int index = 0;
  final Map<int, Widget> _pages = {0: const HomePage()};
  static const labels = [
    'Trang chủ',
    'Khám phá',
    'Bản đồ',
    'Lịch trình',
    'Tài khoản',
  ];
  static const icons = [
    Icons.home_outlined,
    Icons.explore_outlined,
    Icons.map_outlined,
    Icons.route_outlined,
    Icons.person_outline,
  ];
  static const selected = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.map_rounded,
    Icons.route_rounded,
    Icons.person_rounded,
  ];
  void select(int value) => setState(() {
    index = value;
    _pages.putIfAbsent(
      value,
      () => switch (value) {
        1 => const ExplorePage(),
        2 => const MapPage(),
        3 => const TripsPage(),
        4 => const ProfilePage(),
        _ => const HomePage(),
      },
    );
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 1024;
      final content = IndexedStack(
        index: index,
        children: List.generate(5, (i) => _pages[i] ?? const SizedBox.shrink()),
      );
      return Scaffold(
        body: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: index,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Icon(Icons.landscape_rounded, size: 32),
                    ),
                    destinations: List.generate(
                      5,
                      (i) => NavigationRailDestination(
                        icon: Icon(icons[i]),
                        selectedIcon: Icon(selected[i]),
                        label: Text(labels[i]),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: index,
                onDestinationSelected: select,
                destinations: List.generate(
                  5,
                  (i) => NavigationDestination(
                    icon: Icon(icons[i]),
                    selectedIcon: Icon(selected[i]),
                    label: labels[i],
                  ),
                ),
              ),
      );
    },
  );
}
