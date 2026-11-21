import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import '../common/account_settings_screen.dart';
import 'browse_services_screen.dart';
import 'inquiry_history_screen.dart';
import 'resident_home_screen.dart';

class ResidentMainScreen extends StatefulWidget {
  final int initialTabIndex;

  const ResidentMainScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<ResidentMainScreen> createState() => _ResidentMainScreenState();
}

class _ResidentMainScreenState extends State<ResidentMainScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex;
  }

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
  }

  BottomNavigationBarItem _buildNavItem({
    required Widget outlineIcon,
    required Widget filledIcon,
    required String label,
    int badgeCount = 0,
  }) {
    Widget wrapBadge(Widget icon) {
      if (badgeCount > 0) {
        return Badge(
          label: Text(
            '$badgeCount',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFFEF4444),
          child: icon,
        );
      }
      return icon;
    }

    return BottomNavigationBarItem(
      icon: Container(
        width: 64,
        height: 32,
        alignment: Alignment.center,
        child: wrapBadge(outlineIcon),
      ),
      activeIcon: Container(
        width: 64,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF2FF),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: wrapBadge(filledIcon),
      ),
      label: label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final inquiryCount = appState.getResidentInquiries().length;

    final List<Widget> pages = [
      ResidentHomeScreen(onNavigateTab: _onTabTapped),
      const BrowseServicesScreen(showAppBar: false),
      const InquiryHistoryScreen(showAppBar: false),
      const AccountSettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF111827),
          unselectedItemColor: const Color(0xFF6B7280),
          selectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111827),
            height: 1.4,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF6B7280),
            height: 1.4,
          ),
          items: [
            _buildNavItem(
              outlineIcon: const Icon(
                Icons.home_outlined,
                size: 22,
                color: Color(0xFF6B7280),
              ),
              filledIcon: const Icon(
                Icons.home_rounded,
                size: 22,
                color: Color(0xFF4338CA),
              ),
              label: 'Home',
            ),
            _buildNavItem(
              outlineIcon: const Icon(
                Icons.category_outlined,
                size: 22,
                color: Color(0xFF6B7280),
              ),
              filledIcon: const Icon(
                Icons.category_rounded,
                size: 22,
                color: Color(0xFF4338CA),
              ),
              label: 'Browse',
            ),
            _buildNavItem(
              outlineIcon: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 22,
                color: Color(0xFF6B7280),
              ),
              filledIcon: const Icon(
                Icons.chat_bubble_rounded,
                size: 22,
                color: Color(0xFF4338CA),
              ),
              label: 'Inquiries',
              badgeCount: inquiryCount,
            ),
            _buildNavItem(
              outlineIcon: const Icon(
                Icons.person_outline_rounded,
                size: 22,
                color: Color(0xFF6B7280),
              ),
              filledIcon: const Icon(
                Icons.person_rounded,
                size: 22,
                color: Color(0xFF4338CA),
              ),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
