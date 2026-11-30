import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../music/domain/entities/recognition_difficulty.dart';

class ProfileController extends GetxController {
  ProfileController({required SharedPreferences preferences})
    : _preferences = preferences,
      difficulty = _storedDifficulty(
        preferences.getString(_difficultyStorageKey),
      ).obs;

  static const String _difficultyStorageKey =
      'cara_oq_recognition_difficulty_v1';

  final SharedPreferences _preferences;
  final Rx<RecognitionDifficulty> difficulty;
  final RxnString errorMessage = RxnString();

  Future<void> setDifficulty(RecognitionDifficulty value) async {
    errorMessage.value = null;
    if (value == difficulty.value) {
      return;
    }

    try {
      final bool saved = await _preferences.setString(
        _difficultyStorageKey,
        value.name,
      );
      if (!saved) {
        throw Exception('Não foi possível salvar a dificuldade.');
      }
      difficulty.value = value;
    } on Exception catch (error) {
      errorMessage.value = 'Não foi possível salvar a dificuldade: $error';
    }
  }

  static RecognitionDifficulty _storedDifficulty(String? value) =>
      RecognitionDifficulty.values.firstWhere(
        (RecognitionDifficulty difficulty) => difficulty.name == value,
        orElse: () => RecognitionDifficulty.easy,
      );
}
