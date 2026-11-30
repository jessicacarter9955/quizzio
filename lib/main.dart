import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:wordweaver/l10n/app_localizations.dart';
import 'package:wordweaver/services/theme_service.dart';
import 'package:wordweaver/services/locale_service.dart';
import 'screens/home_page.dart';

void main() {
  runApp(const WordweaverApp());
}

class WordweaverApp extends StatelessWidget {
  const WordweaverApp({super.key});

  // High-contrast yellow accents for buttons, chips, icons and progress bars.
  // Keep page surfaces neutral so quiz text stays easy to read.
  static ColorScheme _yellowScheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ColorScheme.fromSeed(
      seedColor: const Color(0xFFFFD56C),
      brightness: brightness,
    ).copyWith(
      primary: const Color(0xFFFFD56C),
      onPrimary: const Color(0xFF181818),
      primaryContainer: dark
          ? const Color(0xFF4A3A16)
          : const Color(0xFFFFF1CC),
      onPrimaryContainer: dark
          ? const Color(0xFFFFF1CC)
          : const Color(0xFF181818),
      secondary: const Color(0xFFFFD56C),
      onSecondary: const Color(0xFF181818),
      tertiary: const Color(0xFFE6A92D),
      onTertiary: const Color(0xFF181818),
      surfaceTint: const Color(0xFFFFD56C),
      surface: dark ? const Color(0xFF181818) : const Color(0xFFFFFDF8),
      onSurface: dark ? const Color(0xFFFFFDF8) : const Color(0xFF181818),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeService = ThemeService();
    final localeService = LocaleService();

    return ListenableBuilder(
      listenable: Listenable.merge([themeService, localeService]),
      builder: (context, _) {
        final lightScheme = _yellowScheme(Brightness.light);
        final darkScheme = _yellowScheme(Brightness.dark);

        return MaterialApp(
          title: 'Wordweaver',
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en'),
            Locale('es'),
            Locale('it'),
            Locale('fr'),
            Locale('de'),
          ],
          theme: ThemeData(useMaterial3: true, fontFamily: 'Poppins', colorScheme: lightScheme),
          darkTheme: ThemeData(useMaterial3: true, fontFamily: 'Poppins', colorScheme: darkScheme),
          themeMode: themeService.themeMode,
          locale: localeService.locale,
          home: const HomePage(),
        );
      },
    );
  }
}

