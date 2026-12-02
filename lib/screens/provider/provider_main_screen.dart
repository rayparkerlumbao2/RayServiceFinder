import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/animated_tab_stack.dart';
import '../../widgets/app_bottom_nav.dart';
import '../common/account_settings_screen.dart';
import '../common/messages_screen.dart';
import 'provider_dashboard_screen.dart';
import 'provider_inquiries_screen.dart';
import 'provider_services_list_screen.dart';

class ProviderMainScreen extends StatefulWidget {
  final int initialTabIndex;

  const ProviderMainScreen({super.key, this.initialTabIndex = 0});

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

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final provider = appState.currentProvider;
    final inquiryCount = provider != null
        ? appState
            .getProviderInquiries(provider.id)
            .where((inq) => inq.isPending)
            .length
        : 0;

    final List<Widget> pages = [
      ProviderDashboardScreen(onNavigateTab: _onTabTapped),
      const ProviderServicesListScreen(showAppBar: false),
      const ProviderInquiriesScreen(showAppBar: false),
      const MessagesScreen(),
      const AccountSettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: AnimatedTabStack(
        currentIndex: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        isHidden: appState.isBottomNavHidden,
        items: [
          const AppBottomNavItem(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
          ),
          const AppBottomNavItem(
            icon: Icons.inventory_2_outlined,
            label: 'Services',
          ),
          AppBottomNavItem(
            icon: Icons.notifications_none,
            label: 'Leads',
            badgeCount: inquiryCount,
          ),
          AppBottomNavItem(
            icon: Icons.chat_outlined,
            label: 'Messages',
            badgeCount: appState.unreadMessageCount,
          ),
          const AppBottomNavItem(
            icon: Icons.person_outline,
            label: 'Account',
          ),
        ],
      ),
    );
  }
}
