import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/language_picker_screen.dart';
import 'state/ledger_providers.dart';
import 'utils/ui_helpers.dart';

void main() {
  runApp(const ProviderScope(child: PattuBookApp()));
}

class PattuBookApp extends ConsumerWidget {
  const PattuBookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledger = ref.watch(ledgerProvider);
    final cloud = ref.watch(cloudSyncProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'PattuBook',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppPalette.emerald600,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppPalette.slate50,
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppPalette.slate900,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          actionTextColor: AppPalette.teal500,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppPalette.emerald600,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0B1120),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1E293B),
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          actionTextColor: const Color(0xFF34D399),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      home: (ledger.initializing || cloud.initializing)
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : (!cloud.isSignedIn
              ? const AuthScreen()
              : (cloud.needsLanguageSetup
                  ? const LanguagePickerScreen()
                  : const HomeScreen())),
    );
  }
}
