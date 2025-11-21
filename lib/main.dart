import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';         // ⬅️ charge .env
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'app_router.dart';
import 'package:sweatly/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) Variables d'environnement (.env) — pour ta clé EXERCISEDB_KEY
  // Place un fichier .env à la racine avec: EXERCISEDB_KEY=ta_cle
  await dotenv.load(fileName: ".env");

  // 2) Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 3) Initialisation du thème pour l'utilisateur actuel (si déjà connecté)
  await ThemeController.instance.initForCurrentUser();

  // 4) Recharger le thème quand l'utilisateur change (login/logout)
  FirebaseAuth.instance.authStateChanges().listen((_) {
    ThemeController.instance.initForCurrentUser();
  });

  runApp(const SweatlyApp());
}

class SweatlyApp extends StatelessWidget {
  const SweatlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Sweatly',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5E5CE6)),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF5E5CE6),
              brightness: Brightness.dark,
            ),
          ),
          themeMode: mode,
          initialRoute: AppRouter.signup,          // ta route de départ
          onGenerateRoute: AppRouter.onGenerateRoute,
        );
      },
    );
  }
}
