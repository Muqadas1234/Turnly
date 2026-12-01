import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/admin_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/mobile_ui.dart';
import 'platform_stats_view.dart';
import 'review_registration_view.dart';

class AdminPanelView extends StatelessWidget {
  const AdminPanelView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = Get.find<AdminViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        switch (vm.selectedTab.value) {
          case 0:
            return _buildApprovalsTab(context, vm);
          case 1:
            return const PlatformStatsView();
          case 2:
            return _buildManagersTab(context, vm);
          case 3:
            return _buildProfileTab(context);
          default:
            return _buildApprovalsTab(context, vm);
        }
      }),
      bottomNavigationBar: Obx(() => TurnlyBottomNav(
        currentIndex: vm.selectedTab.value,
        onTap: (index) {
          vm.selectedTab.value = index;
          if (index == 0) vm.fetchHospitals();
          if (index == 1) vm.fetchStats();
          if (index == 2) vm.fetchManagers();
        },
        items: const [
          TurnlyNavItem(
            icon: Icons.verified_user_outlined,
            activeIcon: Icons.verified_user_rounded,
            label: 'Approvals',
          ),
          TurnlyNavItem(
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
            label: 'Stats',
          ),
          TurnlyNavItem(
            icon: Icons.manage_accounts_outlined,
            activeIcon: Icons.manage_accounts_rounded,
            label: 'Managers',
          ),
          TurnlyNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
      )),
    );
  }

  // Tab 0: Approvals screen
  Widget _buildApprovalsTab(BuildContext context, AdminViewModel vm) {
    return Column(
      children: [
        TurnlyHeroHeader(
          bottomRadius: 26,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin Portal',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Review hospital registrations & licenses',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => vm.fetchHospitals(),
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(Icons.refresh_rounded,
                        size: 20, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => vm.fetchHospitals(),
            color: AppColors.adminPrimary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

              // Filter chips row (Pending, Approved, Rejected, Suspended)
              Obx(() => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(
                      title: 'Pending',
                      count: vm.pendingCount.value,
                      filterKey: 'pending',
                      isSelected: vm.selectedFilter.value == 'pending',
                      onTap: () => vm.setFilter('pending'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      title: 'Approved',
                      count: vm.approvedCount.value,
                      filterKey: 'approved',
                      isSelected: vm.selectedFilter.value == 'approved',
                      onTap: () => vm.setFilter('approved'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      title: 'Rejected',
                      count: vm.rejectedCount.value,
                      filterKey: 'rejected',
                      isSelected: vm.selectedFilter.value == 'rejected',
                      onTap: () => vm.setFilter('rejected'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      title: 'Suspended',
                      count: vm.suspendedCount.value,
                      filterKey: 'suspended',
                      isSelected: vm.selectedFilter.value == 'suspended',
                      onTap: () => vm.setFilter('suspended'),
                    ),
                  ],
                ),
              )),
              const SizedBox(height: 20),

              // Hospital cards list
              Obx(() {
                if (vm.isLoading.value) {
                  return const TurnlyShimmerList(itemCount: 3, itemHeight: 150);
                }

                if (vm.hospitals.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: Text(
                        'No ${vm.selectedFilter.value} hospitals found',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: vm.hospitals.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final hospital = vm.hospitals[index];
                    return _buildHospitalCard(context, hospital, vm);
                  },
                );
              }),
            ],
          ),
        ),
      ),
        ),
      ],
    );
  }

  // Filter chip widget
  Widget _buildFilterChip({
    required String title,
    required int count,
    required String filterKey,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.adminPrimary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.adminPrimary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.2)
                    : AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // "2 hours ago" style label for the Submitted line
  String _timeAgo(dynamic raw) {
    final d = DateTime.tryParse((raw ?? '').toString());
    if (d == null) return 'recently';
    final diff = DateTime.now().difference(d.toLocal());
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'yesterday';
    return '${diff.inDays} days ago';
  }

  // Asks the admin for an optional reason, then rejects the registration
  Future<void> _showRejectDialog(AdminViewModel vm, int id, String name) async {
    final controller = TextEditingController();
    final reason = await Get.dialog<String>(
      AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reject $name?',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Reason shown to the manager (optional)',
            hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 13),
            filled: true,
            fillColor: AppColors.background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.adminPrimary, width: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: controller.text.trim()),
            style: TextButton.styleFrom(foregroundColor: AppColors.adminRejectText),
            child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null) return; // admin cancelled
    await vm.rejectHospital(id, reason: reason);
  }

  // Delete hospital confirmation dialog
  Future<void> _showDeleteDialog(AdminViewModel vm, int id, String name) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Hospital', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Are you sure you want to permanently delete "$name"? This will remove all associated departments, doctors, and queues from the database. This action cannot be undone.',
          style: const TextStyle(height: 1.4, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await vm.deleteHospital(id);
    }
  }

  // Hospital card for Approvals tab
  Widget _buildHospitalCard(
      BuildContext context,
      Map<String, dynamic> hospital,
      AdminViewModel vm,
      ) {
    final status = (hospital['status'] ?? 'pending').toString().toLowerCase();
    final hospitalId = hospital['id'] as int? ?? 0;
    final name = (hospital['name'] ?? 'Unnamed Hospital').toString();
    final city = (hospital['city'] ?? '').toString();
    final managerName = (hospital['manager_name'] ?? '').toString();

    final words = name.trim().split(RegExp(r'\s+'));
    final initials = words.length >= 2
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : name.length).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.adminPrimaryLight,
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.adminPrimaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (city.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        city,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _buildStatusBadge(status),
            ],
          ),
          if (managerName.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Manager: $managerName',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.access_time,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Submitted ${_timeAgo(hospital['created_at'])}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Get.to(() => ReviewRegistrationView(hospital: hospital));
              },
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Review details & documents'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.adminPrimary,
                side: const BorderSide(color: AppColors.adminPrimary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          // Action buttons based on status
          if (status == 'pending') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showRejectDialog(vm, hospitalId, name),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.adminRejectBg,
                      foregroundColor: AppColors.adminRejectText,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Reject',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => vm.approveHospital(hospitalId),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text(
                      'Approve',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.adminPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (status == 'rejected') ...[
            const SizedBox(height: 10),
            if ((hospital['rejection_note'] ?? '').toString().isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Text(
                  'Reason: ${hospital['rejection_note']}',
                  style: TextStyle(fontSize: 12.5, color: Colors.red.shade900),
                ),
              ),
            ],
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => vm.approveHospital(hospitalId),
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text(
                  'Approve hospital',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ] else if (status == 'suspended') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => vm.approveHospital(hospitalId),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text(
                      'Reactivate',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.adminPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showDeleteDialog(vm, hospitalId, name),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text(
                      'Delete',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red.shade800,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (status == 'approved') ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => vm.suspendHospital(hospitalId),
                icon: Icon(Icons.block, size: 18, color: Colors.red.shade700),
                label: Text(
                  'Suspend hospital',
                  style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    switch (status) {
      case 'approved':
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        break;
      case 'suspended':
      case 'rejected':
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade700;
        break;
      default:
        bgColor = Colors.orange.shade50;
        textColor = Colors.orange.shade700;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.capitalizeFirst ?? status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  // Tab 2: Registered Hospital Managers screen
  Widget _buildManagersTab(BuildContext context, AdminViewModel vm) {
    final searchController = TextEditingController(text: vm.managerSearchText.value);

    return Column(
      children: [
        const TurnlyHeroHeader(
          bottomRadius: 26,
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hospital Managers',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Registered hospital managers & facilities',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => vm.fetchManagers(),
            color: AppColors.adminPrimary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

              // Search field
              TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: 'Search by manager name, email, or hospital...',
                  hintStyle: const TextStyle(fontSize: 13, color: AppColors.textHint),
                  prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            searchController.clear();
                            vm.searchManagers('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.adminPrimary, width: 1.5),
                  ),
                ),
                onSubmitted: (val) => vm.searchManagers(val),
                onChanged: (val) {
                  if (val.isEmpty) vm.searchManagers('');
                },
              ),
              const SizedBox(height: 12),

              // Status Filter Chips (All, Approved, Pending, Rejected, Suspended)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildManagerFilterChip(vm, 'all', 'All Managers'),
                    const SizedBox(width: 8),
                    _buildManagerFilterChip(vm, 'approved', 'Approved'),
                    const SizedBox(width: 8),
                    _buildManagerFilterChip(vm, 'pending', 'Pending'),
                    const SizedBox(width: 8),
                    _buildManagerFilterChip(vm, 'rejected', 'Rejected'),
                    const SizedBox(width: 8),
                    _buildManagerFilterChip(vm, 'suspended', 'Suspended'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Managers List
              Obx(() {
                if (vm.isManagersLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.adminPrimary),
                    ),
                  );
                }

                if (vm.managers.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.manage_accounts_outlined, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          const Text(
                            'No managers found',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: vm.managers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final manager = vm.managers[index];
                    final name = (manager['name'] ?? 'Manager').toString();
                    final email = (manager['email'] ?? '').toString();
                    final phone = (manager['phone'] ?? '').toString();
                    final hospitalId = manager['hospital_id'] as int?;
                    final hospitalName = (manager['hospital_name'] ?? '').toString();
                    final hospitalStatus = (manager['hospital_status'] ?? '').toString().toLowerCase();

                    final words = name.trim().split(RegExp(r'\s+'));
                    final initials = words.length >= 2
                        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
                        : name.substring(0, name.length >= 2 ? 2 : name.length).toUpperCase();

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.tealLight,
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.tealPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(Icons.email_outlined, size: 13, color: AppColors.textSecondary),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            email,
                                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (hospitalStatus.isNotEmpty)
                                _buildStatusBadge(hospitalStatus),
                            ],
                          ),
                          if (phone.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.phone_outlined, size: 13, color: AppColors.textSecondary),
                                const SizedBox(width: 5),
                                Text(
                                  phone,
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_hospital_outlined,
                                  size: 16,
                                  color: hospitalName.isNotEmpty ? AppColors.tealPrimary : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    hospitalName.isNotEmpty ? hospitalName : 'No hospital registered yet',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: hospitalName.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
                                      color: hospitalName.isNotEmpty ? AppColors.textPrimary : AppColors.textHint,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (hospitalId != null && hospitalId > 0)
                                  GestureDetector(
                                    onTap: () {
                                      // Review details
                                      Get.to(() => ReviewRegistrationView(hospital: {
                                        'id': hospitalId,
                                        'name': hospitalName,
                                        'status': hospitalStatus,
                                        'manager_name': name,
                                        'manager_email': email,
                                      }));
                                    },
                                    child: const Text(
                                      'View',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.adminPrimary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
        ),
      ],
    );
  }

  Widget _buildManagerFilterChip(AdminViewModel vm, String statusKey, String label) {
    return Obx(() {
      final isSelected = vm.managerStatusFilter.value == statusKey;
      return GestureDetector(
        onTap: () => vm.setManagerStatusFilter(statusKey),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.adminPrimary : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.adminPrimary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      );
    });
  }

  // Tab 3: Admin Profile screen
  Widget _buildProfileTab(BuildContext context) {
    final authVm = Get.find<AuthViewModel>();
    return Column(
      children: [
        TurnlyHeroHeader(
          bottomRadius: 28,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Admin Profile',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 28,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'System Administrator',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Platform Verification & Operations',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(() {
                  final adminVm = Get.find<AdminViewModel>();
                  return Row(
                    children: [
                      Expanded(
                        child: TurnlyCard(
                          onTap: () {
                            adminVm.selectedTab.value = 0;
                            adminVm.setFilter('pending');
                          },
                          padding: const EdgeInsets.all(16),
                          radius: 18,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.pending_actions_rounded,
                                  color: AppColors.adminPendingText, size: 22),
                              const SizedBox(height: 10),
                              Text(
                                '${adminVm.pendingCount.value}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const Text(
                                'Pending review',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TurnlyCard(
                          onTap: () {
                            adminVm.selectedTab.value = 0;
                            adminVm.setFilter('approved');
                          },
                          padding: const EdgeInsets.all(16),
                          radius: 18,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.verified_rounded,
                                  color: AppColors.adminApprovedText, size: 22),
                              const SizedBox(height: 10),
                              Text(
                                '${adminVm.approvedCount.value}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const Text(
                                'Approved hospitals',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                const SizedBox(height: 16),
                TurnlyCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  radius: 20,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.primaryExtraLight,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.verified_user_outlined,
                              color: AppColors.primary, size: 20),
                        ),
                        title: const Text('Review Registrations',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14.5)),
                        trailing: const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textHint),
                        onTap: () {
                          final adminVm = Get.find<AdminViewModel>();
                          adminVm.selectedTab.value = 0;
                          adminVm.fetchHospitals();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.skyBlueBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.bar_chart_rounded,
                              color: AppColors.skyBlue, size: 20),
                        ),
                        title: const Text('Platform Analytics',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14.5)),
                        trailing: const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textHint),
                        onTap: () {
                          final adminVm = Get.find<AdminViewModel>();
                          adminVm.selectedTab.value = 1;
                          adminVm.fetchStats();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.indigoBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.manage_accounts_outlined,
                              color: AppColors.indigo, size: 20),
                        ),
                        title: const Text('Hospital Managers',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14.5)),
                        trailing: const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textHint),
                        onTap: () {
                          final adminVm = Get.find<AdminViewModel>();
                          adminVm.selectedTab.value = 2;
                          adminVm.fetchManagers();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TurnlyCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  radius: 18,
                  child: ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.errorBg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(Icons.logout_rounded,
                          color: AppColors.error, size: 20),
                    ),
                    title: const Text(
                      'Log out',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.error,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textHint),
                    onTap: () => authVm.logout(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}