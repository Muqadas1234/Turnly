import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/notification_service.dart';
import '../../utils/app_assets.dart';
import '../../utils/app_colors.dart';
import '../../widgets/mobile_ui.dart';
import 'my_tokens_view.dart';
import 'patient_home_tab.dart';
import 'profile_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    const PatientHomeTab(),
    MyTokensView(onBack: () => setState(() => _currentIndex = 0)),
    const ProfileView(),
  ];

  Worker? _tabWorker;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<NotificationService>()) {
      final svc = Get.find<NotificationService>();
      _applyPendingTab(svc);
      _tabWorker = ever(svc.pendingTab, (_) => _applyPendingTab(svc));
    }
  }

  void _applyPendingTab(NotificationService svc) {
    final tab = svc.pendingTab.value;
    if (tab == null) return;
    svc.pendingTab.value = null;
    if (mounted && tab >= 0 && tab < _screens.length) {
      setState(() => _currentIndex = tab);
    }
  }

  @override
  void dispose() {
    _tabWorker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: TurnlyBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          TurnlyNavItem(
            label: 'Home',
            svgAsset: AppAssets.hospitalIcon,
          ),
          TurnlyNavItem(
            label: 'My Tokens',
            svgAsset: AppAssets.ticketIcon,
          ),
          TurnlyNavItem(
            label: 'Profile',
            svgAsset: AppAssets.userIcon,
          ),
        ],
      ),
    );
  }
}
