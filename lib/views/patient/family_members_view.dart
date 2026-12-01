import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';

class FamilyMembersView extends StatefulWidget {
  const FamilyMembersView({super.key});
  @override
  State<FamilyMembersView> createState() => _FamilyMembersViewState();
}

class _FamilyMembersViewState extends State<FamilyMembersView> {
  final PatientViewModel vm = Get.find<PatientViewModel>();
  final name = TextEditingController();
  final relation = TextEditingController();
  final age = TextEditingController();

  @override
  void initState() {
    super.initState();
    vm.fetchFamilyMembers();
  }

  @override
  void dispose() {
    name.dispose();
    relation.dispose();
    age.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final n = name.text.trim();
    final r = relation.text.trim();
    final a = int.tryParse(age.text.trim());
    if (n.length < 2 || r.isEmpty || a == null || a < 0 || a > 120) {
      Get.snackbar(
          'Check details', 'Enter a valid name, relation and age (0–120).');
      return;
    }
    final result = await vm.createFamilyMember(name: n, relation: r, age: a);
    if (result['success'] == true) {
      name.clear();
      relation.clear();
      age.clear();
      Get.back();
      Get.snackbar('Saved', 'Family member added.');
    } else {
      Get.snackbar('Unable to save', '${result['message'] ?? ''}');
    }
  }

  void _openAddSheet() {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.only(
          top: 16,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const Text(
                'Add Family Member',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: name,
                label: 'Full name',
                hint: 'e.g. Sara Khan',
                prefixIcon: Icons.person_outline_rounded,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: relation,
                label: 'Relation',
                hint: 'e.g. Mother, Son, Spouse',
                prefixIcon: Icons.family_restroom_rounded,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: age,
                label: 'Age',
                hint: 'e.g. 52',
                prefixIcon: Icons.cake_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 22),
              CustomButton(
                label: 'Save Member',
                onPressed: add,
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openAddSheet,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text(
            'Add Member',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: Column(
          children: [
            TurnlyHeroHeader(
              bottomRadius: 26,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(
                children: [
                  TurnlyBackButton(dark: true, onTap: () => Get.back()),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Family Members',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Book OPD tokens for your loved ones',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                if (vm.familyMembers.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: TurnlyCard(
                        padding: EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.family_restroom_rounded,
                                size: 46, color: AppColors.primary),
                            SizedBox(height: 12),
                            Text(
                              'No family members saved yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Tap "+ Add Member" below to save a family profile for fast booking.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 88),
                  itemCount: vm.familyMembers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final m = vm.familyMembers[i];
                    final memberName = '${m['name'] ?? 'Member'}';
                    return TurnlyCard(
                      padding: const EdgeInsets.all(14),
                      radius: 18,
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.primaryExtraLight,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: Text(
                                memberName.isNotEmpty
                                    ? memberName[0].toUpperCase()
                                    : 'F',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  memberName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${m['relation'] ?? 'Family'} · ${m['age'] ?? '—'} years',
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
                    );
                  },
                );
              }),
            ),
          ],
        ),
      );
}
