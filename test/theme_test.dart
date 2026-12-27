import 'package:alidea/core/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every palette builds a light and a dark scheme', () {
    for (final p in appPalettes) {
      for (final b in Brightness.values) {
        final s = AppTheme.scheme(p, b);
        expect(s.brightness, b, reason: p.name);
        expect(s.primary, isNot(s.onPrimary), reason: p.name);
      }
    }
  });

  test('palette ids are unique and the default exists', () {
    final ids = appPalettes.map((p) => p.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids, contains(defaultPaletteId));
  });

  test('unknown palette id falls back to the first palette', () {
    expect(paletteById('nope').id, appPalettes.first.id);
    expect(paletteById(null).id, appPalettes.first.id);
  });

  test('pure black only changes the dark scheme', () {
    final p = appPalettes.first;
    expect(AppTheme.scheme(p, Brightness.dark, pureBlack: true).surface, Colors.black);
    expect(AppTheme.scheme(p, Brightness.dark).surface, isNot(Colors.black));
    expect(AppTheme.scheme(p, Brightness.light, pureBlack: true).surface, isNot(Colors.black));
  });
}
