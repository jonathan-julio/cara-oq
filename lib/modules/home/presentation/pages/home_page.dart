import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/routes/app_route_names.dart';
import '../../../../core/widgets/app_bottom_navigation_bar.dart';
import '../../../music/domain/entities/song.dart';
import '../controllers/home_progress_controller.dart';
import '../widgets/home_header.dart';
import '../widgets/learning_progress_card.dart';
import '../widgets/library_access_card.dart';

class HomePage extends GetView<HomeProgressController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const HomeHeader(),
              const SizedBox(height: 34),
              const Text(
                'BEM-VINDO(A)!',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.7,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Que bom ter você por aqui.',
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontSize: 27),
              ),
              const SizedBox(height: 8),
              Text(
                'Aprenda no seu ritmo, uma música de cada vez.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 30),
              const _SectionHeading(
                title: 'Sua biblioteca',
                subtitle: 'Música e aprendizado lado a lado',
              ),
              const SizedBox(height: 14),
              LibraryAccessCard(
                onTap: () => Get.toNamed<void>(AppRouteNames.musicLibrary),
              ),
              const SizedBox(height: 28),
              const _SectionHeading(
                title: 'Seu aprendizado',
                subtitle: 'Um passo de cada vez',
              ),
              const SizedBox(height: 14),
              Obx(() {
                final String? error = controller.errorMessage.value;
                if (error != null) {
                  return Text(
                    error,
                    style: const TextStyle(color: AppColors.accent),
                  );
                }
                if (controller.isLoading.value &&
                    controller.songsInProgress.isEmpty) {
                  return const LinearProgressIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.surfaceRaised,
                  );
                }
                if (controller.songsInProgress.isEmpty) {
                  return const LearningProgressCard();
                }
                return Column(
                  children: [
                    for (final Song song in controller.songsInProgress) ...[
                      LearningProgressCard(
                        song: song,
                        progress: controller.progressBySong[song.id]!,
                        onTap: () async {
                          await Get.toNamed<void>(
                            AppRouteNames.songDetails,
                            arguments: song,
                          );
                          await controller.loadProgress();
                        },
                      ),
                      if (song != controller.songsInProgress.last)
                        const SizedBox(height: 12),
                    ],
                  ],
                );
              }),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
