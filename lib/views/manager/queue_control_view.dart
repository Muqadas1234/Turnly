import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../models/doctor_model.dart';
import '../../services/manager_api.dart';
import '../../services/queue_socket.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

/// Redesigned 3-Tab Manager Queue Control matching Screens 6–8:
/// - Date navigator (< Tue, 2 Dec 2026 Today >) + Doctor selector ([Change])
/// - Tabs: Waiting (N) | Serving (N) | Done (N)
/// - Full Patient + Doctor details on every token card
class QueueControlView extends StatefulWidget {
  final bool embedded;

  const QueueControlView({super.key, this.embedded = false});

  @override
  State<QueueControlView> createState() => _QueueControlViewState();
}

class _QueueControlViewState extends State<QueueControlView> {
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);

  int _tab = 0; // 0 = Waiting, 1 = Serving, 2 = Done
  DateTime _selectedDate = DateTime.now();
  DoctorModel? _selectedDoctor;
  bool _loading = true;
  bool _actionBusy = false;
  int _loadGen = 0;
  StreamSubscription<Map<String, dynamic>>? _socketSub;

  List<Map<String, dynamic>> _waiting = [];
  Map<String, dynamic>? _serving;
  List<Map<String, dynamic>> _done = [];

  String get _dateStr => DateFormat('yyyy-MM-dd').format(_selectedDate);

  @override
  void initState() {
    super.initState();
    _socketSub = QueueSocket.instance.events.listen(_onSocketEvent);
    unawaited(QueueSocket.instance.ensureConnected());
    WidgetsBinding.instance.addPostFrameCallback((_) => _initAndLoad());
  }

  @override
  void dispose() {
    _socketSub?.cancel();
    QueueSocket.instance.watchManagerQueue(null);
    super.dispose();
  }

  void _watchSelectedQueue() {
    final doctor = _selectedDoctor;
    QueueSocket.instance.watchManagerQueue(
      doctor == null ? null : (doctorId: doctor.id, date: _dateStr),
    );
  }

  void _onSocketEvent(Map<String, dynamic> message) {
    if (message['event'] != 'queue.updated' || !mounted || _actionBusy) return;
    final data = message['data'];
    if (data is! Map) return;
    final doctorId = int.tryParse('${data['doctor_id']}');
    final date = data['date']?.toString() ?? '';
    final day = date.length >= 10 ? date.substring(0, 10) : date;
    if (doctorId == null || doctorId != _selectedDoctor?.id || day != _dateStr) {
      return;
    }
    _loadQueue(silent: true);
  }

  Future<void> _initAndLoad() async {
    await _vm.loadDoctors();
    if (!mounted) return;
    _selectedDoctor ??= _vm.doctors.isNotEmpty ? _vm.doctors.first : null;
    _watchSelectedQueue();
    if (_selectedDoctor != null) {
      await _loadQueue();
    } else if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadQueue({bool silent = false}) async {
    final doc = _selectedDoctor;
    if (doc == null) return;
    final gen = ++_loadGen;
    if (!silent && mounted) setState(() => _loading = true);
    try {
      final res = await ManagerApi.getQueueOverview(doc.id, date: _dateStr);
      if (!mounted || gen != _loadGen) return;
      if (res['success'] == true) {
        final queue = res['queue'] is Map
            ? Map<String, dynamic>.from(res['queue'] as Map)
            : res;
        final rawServing = queue['serving'] ?? queue['now_serving'];
        final rawWaiting = queue['waiting'];
        final rawDone = queue['done'];
        setState(() {
          _serving = rawServing is Map
              ? Map<String, dynamic>.from(rawServing)
              : null;
          _waiting = rawWaiting is List
              ? rawWaiting
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : [];
          _done = rawDone is List
              ? rawDone
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : [];
        });
      }
    } catch (_) {
      // keep existing state when offline
    } finally {
      if (!silent && mounted && gen == _loadGen) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _watchSelectedQueue();
      _loadQueue();
    }
  }

  Future<void> _pickDoctorSheet() async {
    if (_vm.doctors.isEmpty) await _vm.loadDoctors();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Select Doctor Queue',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ..._vm.doctors.map(
              (d) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryExtraLight,
                  child: Text(
                    d.name.isNotEmpty ? d.name[0].toUpperCase() : 'D',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                title: Text(
                  d.name.startsWith('Dr.') ? d.name : 'Dr. ${d.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(d.departmentName),
                trailing: _selectedDoctor?.id == d.id
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _selectedDoctor = d);
                  _watchSelectedQueue();
                  _loadQueue();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runAction(Future<Map<String, dynamic>> Function() fn,
      {String? successMsg, int? switchToTab}) async {
    if (_actionBusy) return;
    setState(() => _actionBusy = true);
    try {
      final res = await fn();
      if (res['success'] == true) {
        await _loadQueue(silent: true);
        if (switchToTab != null && mounted) {
          setState(() => _tab = switchToTab);
        }
        if (successMsg != null) {
          Get.snackbar(
            'Updated',
            successMsg,
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.shade50,
            colorText: Colors.green.shade900,
          );
        }
      } else {
        Get.snackbar(
          'Action Failed',
          (res['message'] ?? 'Could not update token.').toString(),
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  String _dateBadge() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return DateFormat('EEE').format(_selectedDate);
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        TurnlyHeroHeader(
          bottomRadius: 28,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Row(
            children: [
              if (!widget.embedded) ...[
                TurnlyBackButton(
                  dark: true,
                  onTap: () => Navigator.canPop(context)
                      ? Navigator.pop(context)
                      : Get.offAllNamed(AppRoutes.managerDashboard),
                ),
                const SizedBox(width: 12),
              ],
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Queue',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Call, serve & complete patient tokens',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadQueue,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              ),
            ],
          ),
        ),

        // Date Navigator + Doctor Selector
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Column(
            children: [
              TurnlyCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                radius: 14,
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() => _selectedDate =
                            _selectedDate.subtract(const Duration(days: 1)));
                        _loadQueue();
                      },
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: Column(
                          children: [
                            Text(
                              DateFormat('EEE, d MMM yyyy')
                                  .format(_selectedDate),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            TurnlyStatusPill(
                              label: _dateBadge(),
                              bg: AppColors.primaryExtraLight,
                              textColor: AppColors.primaryDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() => _selectedDate =
                            _selectedDate.add(const Duration(days: 1)));
                        _loadQueue();
                      },
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TurnlyCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                radius: 14,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primaryExtraLight,
                      child: Text(
                        _selectedDoctor != null &&
                                _selectedDoctor!.name.isNotEmpty
                            ? _selectedDoctor!.name[0].toUpperCase()
                            : 'D',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedDoctor != null
                                ? (_selectedDoctor!.name.startsWith('Dr.')
                                    ? _selectedDoctor!.name
                                    : 'Dr. ${_selectedDoctor!.name}')
                                : 'No Doctor Added',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          if (_selectedDoctor != null)
                            Text(
                              _selectedDoctor!.departmentName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _pickDoctorSheet,
                      child: const Text(
                        'Change',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // 3 Queue Tabs: Waiting | Serving | Done
        Container(
          color: AppColors.surface,
          child: Row(
            children: [
              _QueueTabHeader(
                label: 'Waiting (${_waiting.length})',
                active: _tab == 0,
                onTap: () => setState(() => _tab = 0),
              ),
              _QueueTabHeader(
                label: 'Serving (${_serving != null ? 1 : 0})',
                active: _tab == 1,
                onTap: () => setState(() => _tab = 1),
              ),
              _QueueTabHeader(
                label: 'Done (${_done.length})',
                active: _tab == 2,
                onTap: () => setState(() => _tab = 2),
              ),
            ],
          ),
        ),

        Expanded(
          child: _loading
              ? const SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: TurnlyShimmerList(itemCount: 3),
                )
              : _selectedDoctor == null
                  ? const Center(
                      child: Text(
                        'Add a doctor first to manage token queues.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _loadQueue,
                      child: _buildActiveTabBody(),
                    ),
        ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: body,
    );
  }

  Widget _buildActiveTabBody() {
    if (_tab == 0) return _buildWaitingTab();
    if (_tab == 1) return _buildServingTab();
    return _buildDoneTab();
  }

  Widget _buildWaitingTab() {
    if (_waiting.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          TurnlyCard(
            child: Column(
              children: [
                Icon(Icons.hourglass_empty_rounded,
                    size: 40, color: AppColors.primary),
                SizedBox(height: 10),
                Text(
                  'No Waiting Patients',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text(
                  'Booked tokens for this date will appear here.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: _waiting.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        final t = _waiting[idx];
        final isFirst = idx == 0;
        final tokenId = int.tryParse((t['id'] ?? 0).toString()) ?? 0;

        return _TokenCard(
          token: t,
          doctor: _selectedDoctor!,
          badgeLabel: isFirst ? 'Next' : 'App',
          badgeBg: isFirst ? AppColors.primary : AppColors.primaryExtraLight,
          badgeColor: isFirst ? Colors.white : AppColors.primaryDark,
          highlightBorder: isFirst,
          actions: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _actionBusy || tokenId == 0
                      ? null
                      : () => _runAction(
                            () => ManagerApi.skipToken(tokenId),
                            successMsg: 'Token skipped',
                          ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(isFirst ? 'Not here, skip' : 'Skip'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _actionBusy
                      ? null
                      : () => _runAction(
                            () => ManagerApi.callNext(_selectedDoctor!.id,
                                date: _dateStr),
                            successMsg: 'Patient called to room',
                            switchToTab: 1,
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Call now',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildServingTab() {
    final s = _serving;
    if (s == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TurnlyCard(
            child: Column(
              children: [
                const Icon(Icons.person_search_rounded,
                    size: 42, color: AppColors.primary),
                const SizedBox(height: 10),
                const Text(
                  'No Patient Currently Serving',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  _waiting.isNotEmpty
                      ? '${_waiting.length} patient(s) waiting in queue.'
                      : 'No waiting patients for this date.',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13),
                ),
                if (_waiting.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  CustomButton(
                    label:
                        'Call Token #${_waiting.first['token_number']} (${_waiting.first['patient_name'] ?? 'Patient'})',
                    isLoading: _actionBusy,
                    onPressed: () => _runAction(
                      () => ManagerApi.callNext(_selectedDoctor!.id,
                          date: _dateStr),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    final tokenId = int.tryParse((s['id'] ?? 0).toString()) ?? 0;
    final upNext = _waiting.isNotEmpty ? _waiting.first : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        const Text(
          'NOW IN CONSULTATION',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        _TokenCard(
          token: s,
          doctor: _selectedDoctor!,
          badgeLabel: 'Serving',
          badgeBg: AppColors.successBg,
          badgeColor: AppColors.successDark,
          highlightBorder: true,
          actions: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _actionBusy || tokenId == 0
                      ? null
                      : () => _runAction(
                            () => ManagerApi.skipToken(tokenId),
                            successMsg: 'Marked as no show',
                          ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                        color: AppColors.error.withValues(alpha: 0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('No show'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _actionBusy || tokenId == 0
                      ? null
                      : () => _runAction(
                            () => ManagerApi.completeToken(tokenId),
                            successMsg: 'Consultation completed',
                            switchToTab: 2,
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0E7A55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Mark Complete',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (upNext != null) ...[
          const SizedBox(height: 18),
          const Text(
            'UP NEXT',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TurnlyCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryExtraLight,
                  child: Text(
                    '${upNext['token_number'] ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (upNext['patient_name'] ?? 'Patient').toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        [
                          if (upNext['patient_age'] != null)
                            '${upNext['patient_age']} years',
                          if ((upNext['notes'] ?? '').toString().isNotEmpty)
                            upNext['notes'].toString(),
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          CustomButton(
            label:
                'Complete & Call Next (Token ${upNext['token_number']}, ${upNext['patient_name'] ?? ''})',
            isLoading: _actionBusy,
            onPressed: () => _runAction(
              () => ManagerApi.callNext(_selectedDoctor!.id, date: _dateStr),
              successMsg: 'Completed & called next patient',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDoneTab() {
    if (_done.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          TurnlyCard(
            child: Column(
              children: [
                Icon(Icons.check_circle_outline_rounded,
                    size: 40, color: AppColors.primary),
                SizedBox(height: 10),
                Text(
                  'No Completed Tokens Yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text(
                  'Completed consultations will appear here.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: _done.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        if (idx == 0) {
          return Text(
            '${_done.length} patient${_done.length == 1 ? '' : 's'} seen, average ${_selectedDoctor!.avgConsultMinutes} min each',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          );
        }
        return _TokenCard(
          token: _done[idx - 1],
          doctor: _selectedDoctor!,
          badgeLabel: 'Done',
          badgeBg: AppColors.successBg,
          badgeColor: AppColors.successDark,
        );
      },
    );
  }
}

class _QueueTabHeader extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QueueTabHeader({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? AppColors.primary : AppColors.border,
                width: active ? 2.5 : 1,
              ),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AppColors.primaryDark : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TokenCard extends StatelessWidget {
  final Map<String, dynamic> token;
  final DoctorModel doctor;
  final String badgeLabel;
  final Color badgeBg;
  final Color badgeColor;
  final bool highlightBorder;
  final Widget? actions;

  const _TokenCard({
    required this.token,
    required this.doctor,
    required this.badgeLabel,
    required this.badgeBg,
    required this.badgeColor,
    this.highlightBorder = false,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final num = (token['token_number'] ?? '').toString();
    final name = (token['patient_name'] ?? 'Patient').toString();
    final age = token['patient_age'];
    final gender = (token['patient_gender'] ?? '').toString();
    final phone =
        (token['patient_phone'] ?? token['account_phone'] ?? '').toString();
    final problem = (token['notes'] ?? '').toString();
    final bookingDate = (token['booking_date'] ?? '').toString();
    final docName = doctor.name.startsWith('Dr.')
        ? doctor.name
        : 'Dr. ${doctor.name}';

    final subMeta = [
      if (age != null) '$age years',
      if (gender.isNotEmpty) gender,
    ].join(', ');

    return TurnlyCard(
      padding: const EdgeInsets.all(16),
      borderColor: highlightBorder ? AppColors.primary : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryExtraLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    num,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryDark,
                    ),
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
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subMeta.isNotEmpty)
                      Text(
                        subMeta,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              TurnlyStatusPill(
                label: badgeLabel,
                bg: badgeBg,
                textColor: badgeColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (phone.isNotEmpty) _metaLine('Phone', phone),
          if (problem.isNotEmpty) _metaLine('Problem', problem),
          _metaLine(
            'Doctor',
            doctor.departmentName.isNotEmpty
                ? '$docName, ${doctor.departmentName}'
                : docName,
          ),
          if (bookingDate.isNotEmpty) _metaLine('Booked for', bookingDate),
          if (actions != null) ...[
            const SizedBox(height: 12),
            actions!,
          ],
        ],
      ),
    );
  }

  Widget _metaLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
