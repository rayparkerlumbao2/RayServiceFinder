import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import '../common/account_settings_screen.dart';
import 'provider_dashboard_screen.dart';
import 'provider_inquiries_screen.dart';
import 'provider_services_list_screen.dart';

class ProviderMainScreen extends StatefulWidget {
  final int initialTabIndex;

  const ProviderMainScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<ProviderMainScreen> createState() => _ProviderMainScreenState();
}

class _ProviderMainScreenState extends State<ProviderMainScreen> {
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
    final provider = appState.currentProvider ?? appState.providers.first;
    final inquiryCount = appState.getProviderInquiries(provider.id).length;

    final List<Widget> pages = [
      ProviderDashboardScreen(onNavigateTab: _onTabTapped),
      const ProviderServicesListScreen(showAppBar: false),
      const ProviderInquiriesScreen(showAppBar: false),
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
                Icons.dashboard_outlined,
                size: 22,
                color: Color(0xFF6B7280),
              ),
              filledIcon: const Icon(
                Icons.dashboard_rounded,
                size: 22,
                color: Color(0xFF4338CA),
              ),
              label: 'Dashboard',
            ),
            _buildNavItem(
              outlineIcon: const Icon(
                Icons.inventory_2_outlined,
                size: 22,
                color: Color(0xFF6B7280),
              ),
              filledIcon: const Icon(
                Icons.inventory_2_rounded,
                size: 22,
                color: Color(0xFF4338CA),
              ),
              label: 'Services',
            ),
            _buildNavItem(
              outlineIcon: const Icon(
                Icons.mark_email_unread_outlined,
                size: 22,
                color: Color(0xFF6B7280),
              ),
              filledIcon: const Icon(
                Icons.mark_email_unread_rounded,
                size: 22,
                color: Color(0xFF4338CA),
              ),
              label: 'Leads',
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
