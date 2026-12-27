import 'package:material_ui/material_ui.dart';

/// A selectable colour palette. The whole colour scheme (light, dark and pure
/// black) is generated from [seed].
class AppPalette {
  const AppPalette(this.id, this.name, this.seed, {this.monochrome = false});
  final String id;
  final String name;
  final Color seed;

  /// Grey palette (no hue), like "Yin & Yang".
  final bool monochrome;
}

const defaultPaletteId = 'alidea';

const appPalettes = <AppPalette>[
  AppPalette('alidea', 'Alidea Blue', Color(0xFF3B5BDB)),
  AppPalette('lavender', 'Lavender', Color(0xFF9B6BFF)),
  AppPalette('green', 'Green Apple', Color(0xFF4CB86A)),
  AppPalette('teal', 'Teal & Turquoise', Color(0xFF14B8A6)),
  AppPalette('tidal', 'Tidal Wave', Color(0xFF1479B8)),
  AppPalette('dusk', 'Midnight Dusk', Color(0xFFE0245E)),
  AppPalette('sunset', 'Sunset', Color(0xFFF2711C)),
  AppPalette('mono', 'Yin & Yang', Color(0xFF8A8A8A), monochrome: true),
];

AppPalette paletteById(String? id) => appPalettes.firstWhere((p) => p.id == id, orElse: () => appPalettes.first);

class AppTheme {
  /// The colours of [palette] for one brightness. [pureBlack] only applies to dark.
  static ColorScheme scheme(AppPalette palette, Brightness brightness, {bool pureBlack = false}) {
    var s = ColorScheme.fromSeed(
      seedColor: palette.seed,
      brightness: brightness,
      dynamicSchemeVariant: palette.monochrome ? DynamicSchemeVariant.monochrome : DynamicSchemeVariant.tonalSpot,
    );
    if (brightness == Brightness.dark && pureBlack) {
      s = s.copyWith(
        surface: Colors.black,
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: const Color(0xFF0A0A0A),
        surfaceContainer: const Color(0xFF101010),
        surfaceContainerHigh: const Color(0xFF171717),
        surfaceContainerHighest: const Color(0xFF1F1F1F),
      );
    }
    return s;
  }

  static ThemeData build(AppPalette palette, Brightness brightness, {bool pureBlack = false}) {
    final s = scheme(palette, brightness, pureBlack: pureBlack);
    return ThemeData(
      useMaterial3: true,
      colorScheme: s,
      scaffoldBackgroundColor: s.surface,
      appBarTheme: AppBarTheme(centerTitle: false, scrolledUnderElevation: 0, backgroundColor: s.surface),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: s.surfaceContainer,
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ),
      chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    );
  }
}

/// Short access to the active palette from any widget, so no screen hard-codes a colour.
extension ThemeColors on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;

  /// Fill of cards and text fields (white-ish in light, raised grey in dark).
  Color get cardFill => Theme.of(this).brightness == Brightness.light ? cs.surfaceContainerLowest : cs.surfaceContainerHigh;
}
