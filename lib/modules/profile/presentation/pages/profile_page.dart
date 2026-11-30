import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_bottom_navigation_bar.dart';
import '../../../music/domain/entities/recognition_difficulty.dart';
import '../controllers/profile_controller.dart';

class ProfilePage extends GetView<ProfileController> {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(selectedIndex: 4),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.45),
                ),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.primaryLight,
                size: 38,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Seu perfil',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Personalize sua experiência de aprendizado.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        color: AppColors.primaryLight,
                        size: 20,
                      ),
                      SizedBox(width: 9),
                      Text(
                        'Dificuldade',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Define como as palavras são avaliadas em todas as músicas.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Obx(
                    () => SegmentedButton<RecognitionDifficulty>(
                      segments: RecognitionDifficulty.values
                          .map(
                            (RecognitionDifficulty value) =>
                                ButtonSegment<RecognitionDifficulty>(
                                  value: value,
                                  label: Text(value.label),
                                ),
                          )
                          .toList(),
                      selected: <RecognitionDifficulty>{
                        controller.difficulty.value,
                      },
                      onSelectionChanged: (Set<RecognitionDifficulty> values) {
                        controller.setDifficulty(values.first);
                      },
                      showSelectedIcon: false,
                    ),
                  ),
                  Obx(() {
                    final String? error = controller.errorMessage.value;
                    if (error == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error,
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
