import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/routes/app_route_names.dart';
import '../../../../core/widgets/app_bottom_navigation_bar.dart';
import '../../domain/entities/learning_progress.dart';
import '../controllers/song_details_controller.dart';
import '../widgets/song_cover.dart';

class SongDetailsPage extends GetView<SongDetailsController> {
  const SongDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(),
      appBar: AppBar(
        title: const Text('Detalhes da música'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: SongCover(
                        assetPath: controller.song.coverAssetPath,
                        size: 112,
                        borderRadius: 22,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      controller.song.title,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      controller.song.artist,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    Obx(() {
                      final LearningProgress progress =
                          controller.progress.value;
                      final bool hasProgress = progress.learnedPhraseCount > 0;
                      return Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.outline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  progress.isFirstStageComplete
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: progress.isFirstStageComplete
                                      ? AppColors.success
                                      : AppColors.primaryLight,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Situação atual',
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        progress.isFirstStageComplete
                                            ? 'Primeira etapa concluída'
                                            : hasProgress
                                            ? 'Em andamento'
                                            : 'Não iniciada',
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  hasProgress
                                      ? '${progress.displayPercentage}%'
                                      : 'Sem progresso',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            LinearProgressIndicator(
                              value: progress.stageCompletion,
                              color: AppColors.primary,
                              backgroundColor: AppColors.surfaceRaised,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Etapa inicial · até 50% da música',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: null,
                              icon: const Icon(Icons.lock_outline_rounded),
                              label: const Text('Desafio final · 50% a 100%'),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 14),
                    Obx(() {
                      if (controller.isLoading.value) {
                        return const LinearProgressIndicator(
                          color: AppColors.primary,
                          backgroundColor: AppColors.surfaceRaised,
                        );
                      }

                      final String? error = controller.errorMessage.value;
                      if (error != null) {
                        return Text(
                          error,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.accent),
                        );
                      }

                      final String? progressError =
                          controller.progressErrorMessage.value;
                      if (progressError != null) {
                        return Text(
                          progressError,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.accent),
                        );
                      }

                      final int phraseCount = controller.phrases.length;
                      return Text(
                        phraseCount == 0
                            ? 'Esta música ainda não tem frases disponíveis.'
                            : '$phraseCount ${phraseCount == 1 ? 'frase disponível' : 'frases disponíveis'}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      );
                    }),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: SizedBox(
                height: 54,
                width: double.infinity,
                child: Obx(
                  () {
                    final LearningProgress progress =
                        controller.progress.value;
                    final String label = progress.learnedPhraseCount == 0
                        ? 'Iniciar aprendizado'
                        : progress.isFirstStageComplete
                        ? 'Revisar aprendizado'
                        : 'Continuar aprendizado';
                    return FilledButton.icon(
                      onPressed: controller.canStartLearning
                          ? () => Get.toNamed<void>(
                              AppRouteNames.learning,
                              arguments: controller.song,
                            )
                          : null,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(label),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Obx(
                () {
                  final LearningProgress progress =
                      controller.progress.value;
                  final String message = progress.learnedPhraseCount == 0
                      ? 'Comece pela primeira frase.'
                      : progress.isFirstStageComplete
                      ? 'Você pode revisar as frases aprovadas.'
                      : 'Continue de onde parou.';
                  return Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
