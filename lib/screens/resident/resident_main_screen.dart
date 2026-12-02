import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/animated_tab_stack.dart';
import '../../widgets/app_bottom_nav.dart';
import '../common/account_settings_screen.dart';
import '../common/messages_screen.dart';
import 'browse_services_screen.dart';
import 'inquiry_history_screen.dart';
import 'resident_home_screen.dart';

class ResidentMainScreen extends StatefulWidget {
  final int initialTabIndex;

  const ResidentMainScreen({super.key, this.initialTabIndex = 0});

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

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final inquiryCount =
        appState.getResidentInquiries().where((inq) => inq.isPending).length;

    final List<Widget> pages = [
      ResidentHomeScreen(onNavigateTab: _onTabTapped),
      const BrowseServicesScreen(showAppBar: false),
      const InquiryHistoryScreen(showAppBar: false),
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
            icon: Icons.home_outlined,
            label: 'Home',
          ),
          const AppBottomNavItem(
            icon: Icons.grid_view_outlined,
            label: 'Browse',
          ),
          AppBottomNavItem(
            icon: Icons.notifications_none,
            label: 'Inquiries',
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
