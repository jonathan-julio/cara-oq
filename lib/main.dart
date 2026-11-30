import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'modules/profile/presentation/controllers/profile_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  Get.put<ProfileController>(
    ProfileController(preferences: preferences),
    permanent: true,
  );
  runApp(const CaraOqApp());
}

class CaraOqApp extends StatelessWidget {
  const CaraOqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Cara, oq?',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialRoute: AppRoutes.home,
      getPages: AppRoutes.pages,
    );
  }
}
