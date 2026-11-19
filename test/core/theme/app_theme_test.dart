import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/core/theme/app_theme.dart';
import 'package:learn_ateso/providers/appearance_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('contrast (WCAG AA, 4.5:1 for text)', () {
    const pairNames = [
      'onSurface/surface',
      'onSurface/card',
      'onPrimary/primary',
      'onSecondary/secondary',
      'onTertiary/tertiary',
      'onError/error',
      'primary/surface (outlined + text buttons)',
      'error/surface (error text)',
      'onSuccess/success',
      'onWarning/warning',
    ];
    for (final mode in ['light', 'dark']) {
      for (final name in pairNames) {
        testWidgets('$mode: $name', (tester) async {
          final theme = mode == 'light' ? AppTheme.light() : AppTheme.dark();
          final scheme = theme.colorScheme;
          final semantic = theme.extension<AppSemanticColors>()!;
          final (fg, bg) = switch (name) {
            'onSurface/surface' => (scheme.onSurface, scheme.surface),
            'onSurface/card' => (scheme.onSurface, scheme.surfaceContainerLowest),
            'onPrimary/primary' => (scheme.onPrimary, scheme.primary),
            'onSecondary/secondary' => (scheme.onSecondary, scheme.secondary),
            'onTertiary/tertiary' => (scheme.onTertiary, scheme.tertiary),
            'onError/error' => (scheme.onError, scheme.error),
            'primary/surface (outlined + text buttons)' => (scheme.primary, scheme.surface),
            'error/surface (error text)' => (scheme.error, scheme.surface),
            'onSuccess/success' => (semantic.onSuccess, semantic.success),
            _ => (semantic.onWarning, semantic.warning),
          };
          expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
        });
      }
    }
  });

  testWidgets('both themes expose semantic success/warning tokens', (tester) async {
    expect(AppTheme.light().extension<AppSemanticColors>(), isNotNull);
    expect(AppTheme.dark().extension<AppSemanticColors>(), isNotNull);
  });

  group('AppearanceProvider theme mode', () {
    Future<AppearanceProvider> loaded() async {
      final p = AppearanceProvider();
      await Future<void>.delayed(Duration.zero);
      return p;
    }

    test('defaults to System Default', () async {
      expect((await loaded()).themeMode, ThemeMode.system);
    });

    test('persists the chosen mode across a fresh provider (app restart)', () async {
      for (final mode in ThemeMode.values) {
        final first = await loaded();
        await first.setThemeMode(mode);
        final second = await loaded();
        expect(second.themeMode, mode);
      }
    });
  });

  group('MaterialApp theme switching', () {
    Widget app(ThemeMode mode) => MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: Builder(
            builder: (context) => Scaffold(
              body: Text(
                Theme.of(context).brightness.name,
                textDirection: TextDirection.ltr,
              ),
            ),
          ),
        );

    testWidgets('light and dark apply immediately', (tester) async {
      await tester.pumpWidget(app(ThemeMode.light));
      expect(find.text('light'), findsOneWidget);
      await tester.pumpWidget(app(ThemeMode.dark));
      await tester.pumpAndSettle();
      expect(find.text('dark'), findsOneWidget);
    });

    testWidgets('system mode follows the device brightness live', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(app(ThemeMode.system));
      expect(find.text('light'), findsOneWidget);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(find.text('dark'), findsOneWidget);
    });
  });
}
