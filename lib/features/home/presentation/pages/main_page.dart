import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

import '../../../booking/presentation/pages/booking_page.dart';
import '../../../explore/presentation/pages/explore_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import 'home_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _index = 0;

  late final _pages = [
    HomePage(onBookingRequested: () => setState(() => _index = 2)),
    const ExplorePage(),
    const BookingPage(),
    const ProfilePage(),
  ];

  static const _brandBlue = Color(0xFF005BAC);
  static const _inactiveIcon = Color(0xFF8A97A8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8FBFF), Color(0xFFFFFFFF)],
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x1A005BAC),
              blurRadius: 28,
              spreadRadius: 0,
              offset: Offset(0, -8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: SafeArea(
          top: false,
          child: GNav(
            selectedIndex: _index,
            onTabChange: (value) => setState(() => _index = value),
            rippleColor: _brandBlue.withValues(alpha: 0.08),
            hoverColor: _brandBlue.withValues(alpha: 0.08),
            haptic: true,
            curve: Curves.easeOutCubic,
            duration: const Duration(milliseconds: 100),
            gap: 8,
            iconSize: 23,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            tabBorderRadius: 16,
            tabBackgroundColor: _brandBlue.withValues(alpha: 0.12),
            color: _inactiveIcon,
            activeColor: _brandBlue,
            tabMargin: const EdgeInsets.symmetric(horizontal: 2),
            tabs: const [
              GButton(icon: Icons.home_rounded, text: 'Home'),
              GButton(icon: Icons.explore_rounded, text: 'Explore'),
              GButton(icon: Icons.calendar_month_rounded, text: 'Booking'),
              GButton(icon: Icons.person_rounded, text: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }
}
