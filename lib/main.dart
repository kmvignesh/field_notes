import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_controller.dart';
import 'data/photo_store.dart';
import 'data/visit_repository.dart';
import 'ui/today_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final root = await getApplicationSupportDirectory();
    await root.create(recursive: true);
    final repository = await VisitRepository.open(
      p.join(root.path, 'objectbox'),
    );
    final photos = PhotoStore(Directory(p.join(root.path, 'photos')));
    String? recoveryError;
    try {
      await photos.recover();
    } catch (_) {
      recoveryError = 'The interrupted photo could not be recovered. Please select it again.';
    }
    runApp(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repository),
          photosProvider.overrideWithValue(photos),
        ],
        child: VisitApp(recoveryError: recoveryError),
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Phone storage could not be opened. Free some space and reopen the app. '
                  'Existing visits have not been cleared.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VisitApp extends StatelessWidget {
  const VisitApp({super.key, this.recoveryError});
  final String? recoveryError;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Field Note',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF146B54)),
      scaffoldBackgroundColor: const Color(0xFFF6F7F2),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF6F7F2),
        centerTitle: false,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    ),
    home: TodayScreen(recoveryError: recoveryError),
  );
}
