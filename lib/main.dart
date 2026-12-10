import 'dart:ui' as ui;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'controllers/theme_controller.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/settings/settings_screen.dart';

const MethodChannel _shortcutChannel =
    MethodChannel('com.shamim.encryptor/shortcut');

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
ThemeController? _rootThemeController;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await _initFirebase();

  // A shortcut tapped while the app is already running arrives here instead
  // of through the initial `getShortcutTarget` call.
  _shortcutChannel.setMethodCallHandler((call) async {
    if (call.method == 'shortcutTargetChanged' && call.arguments == 'settings') {
      final context = _rootNavigatorKey.currentContext;
      final controller = _rootThemeController;
      if (context != null && controller != null) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SettingsScreen(themeController: controller),
          ),
        );
      }
    }
  });

  runApp(const EncryptorApp());
}

/// Initializes Firebase before the first frame.
///
/// `Firebase.initializeApp` is required before any Dart Firebase API
/// (Analytics / Crashlytics) can be used — without it they throw
/// a `core/no-app` error. Analytics starts collecting its automatic events
/// as soon as the default app exists. Failures are swallowed so a
/// missing/invalid Firebase config on a platform can never block
/// app startup; the app simply runs without Firebase.
Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (kIsWeb) return; // Crashlytics error handlers are mobile-only.
    final crashlytics = FirebaseCrashlytics.instance;
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    ui.PlatformDispatcher.instance.onError = (error, stackTrace) {
      crashlytics.recordError(error, stackTrace, fatal: true);
      return true;
    };
  } catch (_) {}
}

class EncryptorApp extends StatefulWidget {
  const EncryptorApp({super.key});

  @override
  State<EncryptorApp> createState() => _EncryptorAppState();
}

class _EncryptorAppState extends State<EncryptorApp> {
  final ThemeController themeController = ThemeController();

  @override
  void initState() {
    super.initState();
    _rootThemeController = themeController;
    themeController.loadSettings();

    // The Flutter engine (and its MethodChannel handler) exists only after
    // the first frame, so read the shortcut target here, not in main().
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      String? target;
      try {
        target = await _shortcutChannel.invokeMethod<String>('getShortcutTarget');
      } catch (_) {}
      if (target == 'settings' && mounted) {
        final context = _rootNavigatorKey.currentContext;
        if (context != null) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SettingsScreen(themeController: themeController),
            ),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final hasDynamic = lightDynamic != null || darkDynamic != null;
        if (themeController.isDynamicSupported.value != hasDynamic) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            themeController.isDynamicSupported.value = hasDynamic;
          });
        }

        return ListenableBuilder(
          listenable: Listenable.merge([
            themeController.mode,
            themeController.color,
            themeController.isAmoled,
            themeController.isDynamicSupported,
          ]),
          builder: (context, _) {
            final selectedMode = themeController.mode.value;
            final selectedColor = themeController.color.value;
            final isAmoled = themeController.isAmoled.value;

            final dynamicSeed = lightDynamic?.primary ?? darkDynamic?.primary;

            final lightScheme = createColorScheme(
              brightness: Brightness.light,
              selectedColor: selectedColor,
              dynamicSeed: dynamicSeed,
            );

            final darkScheme = createColorScheme(
              brightness: Brightness.dark,
              selectedColor: selectedColor,
              dynamicSeed: dynamicSeed,
            );

            final effectiveDarkScheme = isAmoled
                ? darkScheme.copyWith(
                    surface: Colors.black,
                    surfaceDim: Colors.black,
                    surfaceBright: Colors.black,
                    surfaceContainerLowest: Colors.black,
                    surfaceContainerLow: Colors.black,
                    surfaceContainer: Colors.black,
                    surfaceContainerHigh: Colors.black,
                    surfaceContainerHighest: Colors.black,
                  )
                : darkScheme;

            return MaterialApp(
              debugShowCheckedModeBanner: false,
              navigatorKey: _rootNavigatorKey,
              theme: ThemeData(
                colorScheme: lightScheme,
                useMaterial3: true,
                scaffoldBackgroundColor: lightScheme.surface,
                appBarTheme: AppBarTheme(backgroundColor: lightScheme.surface),
                navigationBarTheme: NavigationBarThemeData(
                  backgroundColor: lightScheme.surface,
                  indicatorColor: lightScheme.secondaryContainer,
                ),
              ),
              darkTheme: ThemeData(
                colorScheme: effectiveDarkScheme,
                useMaterial3: true,
                scaffoldBackgroundColor: isAmoled
                    ? Colors.black
                    : effectiveDarkScheme.surface,
                appBarTheme: AppBarTheme(
                  backgroundColor: isAmoled
                      ? Colors.black
                      : effectiveDarkScheme.surface,
                ),
                navigationBarTheme: NavigationBarThemeData(
                  backgroundColor: isAmoled
                      ? Colors.black
                      : effectiveDarkScheme.surface,
                  indicatorColor: effectiveDarkScheme.secondaryContainer,
                ),
              ),
              themeMode: switch (selectedMode) {
                AppThemeMode.system => ThemeMode.system,
                AppThemeMode.light => ThemeMode.light,
                AppThemeMode.dark => ThemeMode.dark,
              },
              home: HomeScreen(themeController: themeController),
              builder: (context, child) {
                final brightness = MediaQuery.platformBrightnessOf(context);

                final bool isDark = switch (selectedMode) {
                  AppThemeMode.system => brightness == Brightness.dark,
                  AppThemeMode.light => false,
                  AppThemeMode.dark => true,
                };

                final surfaceColor = isDark
                    ? (isAmoled ? Colors.black : effectiveDarkScheme.surface)
                    : lightScheme.surface;

                final systemUiStyle = SystemUiOverlayStyle(
                  systemNavigationBarColor: surfaceColor,
                  systemNavigationBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  systemNavigationBarContrastEnforced: false,
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  statusBarBrightness: isDark
                      ? Brightness.dark
                      : Brightness.light,
                );

                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: systemUiStyle,
                  child: child ?? const SizedBox.shrink(),
                );
              },
            );
          },
        );
      },
    );
  }

  ColorScheme createColorScheme({
    required Brightness brightness,
    required AppThemeColor selectedColor,
    required Color? dynamicSeed,
  }) {
    final seedColor = switch (selectedColor) {
      AppThemeColor.emerald => Colors.green,
      AppThemeColor.blossom => Colors.pink,
      AppThemeColor.ocean => Colors.blue,
      AppThemeColor.amber => Colors.amber,
      AppThemeColor.coral => Colors.deepOrange,
      AppThemeColor.dynamic => dynamicSeed ?? const Color(0xFFE11E34),
    };

    return ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness);
  }
}