import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app_controller.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // 沉浸式：edge-to-edge，状态栏/导航栏透明，内容延伸到系统栏之下，
  // 图标明暗由 AnnotatedRegion 随主题切换（见 MaterialApp.builder）。
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  ));
  runApp(const MultiModelChatApp());
}

/// Design system — iOS质感统一语言：系统蓝点缀、墨黑主按钮、灰轨道白滑块、
/// 圆角分组卡片、发丝分隔。所有页面/弹窗共用，禁止 Material 紫色残留。
ThemeData buildAppTheme(Brightness brightness) {
  final schemeSeed = ColorScheme.fromSeed(
    seedColor: const Color(0xFF007AFF), // iOS systemBlue
    brightness: brightness,
  );
  final isDark = brightness == Brightness.dark;
  final scheme = schemeSeed.copyWith(
    primary: const Color(0xFF007AFF),
    onPrimary: Colors.white,
    primaryContainer: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
    onPrimaryContainer: isDark ? Colors.white : const Color(0xFF1C1C1E),
    secondary: const Color(0xFF8E8E93),
    secondaryContainer: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
    onSecondaryContainer: isDark ? Colors.white : const Color(0xFF1C1C1E),
    tertiary: const Color(0xFF8E8E93),
    tertiaryContainer: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
    onTertiaryContainer: isDark ? Colors.white : const Color(0xFF1C1C1E),
    error: const Color(0xFFFF3B30),
    errorContainer: isDark ? const Color(0xFF3A1D1B) : const Color(0xFFFFE9E8),
    onErrorContainer: isDark ? const Color(0xFFFF9D97) : const Color(0xFFB42318),
    surfaceContainerLow: isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
    surfaceContainer: isDark ? const Color(0xFF242426) : const Color(0xFFE9E9EB),
    surfaceContainerHighest: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
    onSurface: isDark ? Colors.white : const Color(0xFF1C1C1E),
    onSurfaceVariant: const Color(0xFF8E8E93),
    outline: const Color(0xFFC7C7CC),
    outlineVariant: isDark ? const Color(0xFF38383A) : const Color(0xFFE5E5EA),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final outline = scheme.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.7);

  return base.copyWith(
    scaffoldBackgroundColor: isDark ? const Color(0xFF111113) : const Color(0xFFF7F7F5),
    textTheme: base.textTheme.copyWith(
      titleLarge: base.textTheme.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.2),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 15.5, fontWeight: FontWeight.w600),
      titleSmall: base.textTheme.titleSmall?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 15, height: 1.6, letterSpacing: 0.1),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 12.5, color: scheme.onSurfaceVariant),
      labelMedium: base.textTheme.labelMedium?.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      // 透明 AppBar 自带 AnnotatedRegion 会盖掉外层样式，必须在此按主题定图标明暗：
      // 浅色主题深色图标、深色主题浅色图标。
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      // Muse 式顶栏：与页面背景同色、无分割线无阴影
      backgroundColor: isDark ? const Color(0xFF111113) : const Color(0xFFF7F7F5),
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: scheme.onSurface, letterSpacing: -0.2),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 22),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: outline, width: 0.7),
      ),
    ),
    dividerTheme: DividerThemeData(color: outline, thickness: 0.7, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.75), fontSize: 14),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: isDark ? Colors.white : const Color(0xFF1C1C1E),
        foregroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        disabledBackgroundColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
        disabledForegroundColor: const Color(0xFF8E8E93),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 44),
        backgroundColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
        foregroundColor: scheme.primary,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(44, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE9E9EB),
        selectedBackgroundColor: isDark ? const Color(0xFF636366) : Colors.white,
        selectedForegroundColor: isDark ? Colors.white : const Color(0xFF1C1C1E),
        foregroundColor: isDark ? Colors.white : const Color(0xFF1C1C1E),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
        minimumSize: const Size(48, 42),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? const Color(0xFF34C759) : (isDark ? const Color(0xFF39393D) : const Color(0xFFE9E9EB))),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      minTileHeight: 52,
      titleTextStyle: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: scheme.onSurface),
      subtitleTextStyle: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      dragHandleColor: scheme.outlineVariant,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: isDark ? const Color(0xFF242526) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: scheme.onSurface),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(color: scheme.onInverseSurface, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: scheme.onSurfaceVariant,
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF9F9FB),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? scheme.primary : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      shape: const CircleBorder(),
      side: BorderSide(color: scheme.outline, width: 1.4),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: TextStyle(fontSize: 15, color: scheme.onSurface),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: scheme.primary,
      selectionColor: scheme.primary.withValues(alpha: 0.25),
      selectionHandleColor: scheme.primary,
    ),
  );
}

class MultiModelChatApp extends StatefulWidget {
  const MultiModelChatApp({super.key});

  @override
  State<MultiModelChatApp> createState() => _MultiModelChatAppState();
}

class _MultiModelChatAppState extends State<MultiModelChatApp> {
  final AppController controller = AppController();

  @override
  void initState() {
    super.initState();
    controller.init();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: '翰林院',
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          debugShowCheckedModeBanner: false,
          themeMode: controller.themeMode,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          builder: (context, child) {
            final brightness = controller.themeMode == ThemeMode.system
                ? MediaQuery.platformBrightnessOf(context)
                : (controller.themeMode == ThemeMode.dark
                    ? Brightness.dark
                    : Brightness.light);
            final dark = brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness:
                    dark ? Brightness.light : Brightness.dark,
                statusBarBrightness: dark ? Brightness.dark : Brightness.light,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarIconBrightness:
                    dark ? Brightness.light : Brightness.dark,
                systemNavigationBarContrastEnforced: false,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: controller.initialized
              ? HomeScreen(controller: controller)
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
        );
      },
    );
  }
}
