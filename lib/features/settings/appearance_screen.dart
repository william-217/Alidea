import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../models/misc.dart';
import '../../providers.dart';
import '../widgets/common.dart';

/// Theme (System / Light / Dark), colour palette and pure black dark mode.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull ?? const UserProfile();
    final uid = ref.watch(uidProvider);

    Future<void> update(Map<String, dynamic> data) async {
      if (uid == null) return;
      try {
        await ref.read(repoProvider).updateProfile(uid, data);
      } catch (_) {
        if (context.mounted) showMessage(context, 'Could not save the setting.');
      }
    }

    // What the screen looks like right now, so the previews match it.
    final brightness = Theme.of(context).brightness;

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        children: [
          const _Header('Theme'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'system', label: Text('System')),
                  ButtonSegment(value: 'light', label: Text('Light')),
                  ButtonSegment(value: 'dark', label: Text('Dark')),
                ],
                selected: {profile.themeMode},
                onSelectionChanged: (s) => update({'themeMode': s.first}),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 236,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: appPalettes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                final p = appPalettes[i];
                return _PalettePreview(
                  palette: p,
                  brightness: brightness,
                  pureBlack: profile.pureBlack,
                  selected: p.id == profile.palette,
                  onTap: () => update({'palette': p.id}),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Pure black dark mode'),
            subtitle: const Text('A black background in the dark theme. Saves battery on OLED screens.'),
            value: profile.pureBlack,
            onChanged: (v) => update({'pureBlack': v}),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Text(text, style: TextStyle(color: context.cs.primary, fontSize: 16, fontWeight: FontWeight.w600)),
      );
}

/// A tiny phone drawn in the palette's colours, with its name below.
class _PalettePreview extends StatelessWidget {
  const _PalettePreview({
    required this.palette,
    required this.brightness,
    required this.pureBlack,
    required this.selected,
    required this.onTap,
  });
  final AppPalette palette;
  final Brightness brightness;
  final bool pureBlack;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppTheme.scheme(palette, brightness, pureBlack: pureBlack);
    final frame = selected ? s.primary : context.cs.outlineVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: '${palette.name} palette',
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: SizedBox(
          width: 110,
          child: Column(
            children: [
              Container(
                width: 110,
                height: 170,
                decoration: BoxDecoration(
                  color: s.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: frame, width: selected ? 4 : 2),
                ),
                child: Stack(
                  children: [
                    // app bar pill
                    Positioned(
                      left: 10,
                      top: 14,
                      child: Container(
                        width: 52,
                        height: 16,
                        decoration: BoxDecoration(color: s.onSurface.withAlpha(220), borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    if (selected)
                      Positioned(
                        right: 8,
                        top: 10,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(color: s.primary, shape: BoxShape.circle),
                          child: Icon(Icons.check, size: 14, color: s.onPrimary),
                        ),
                      ),
                    // card with the two accent colours
                    Positioned(
                      left: 10,
                      top: 42,
                      child: Container(
                        width: 44,
                        height: 66,
                        decoration: BoxDecoration(color: s.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: SizedBox(
                                width: 22,
                                height: 12,
                                child: Row(children: [
                                  Expanded(child: ColoredBox(color: s.primaryContainer)),
                                  Expanded(child: ColoredBox(color: s.primary)),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // bottom bar
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: s.surfaceContainer,
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                        ),
                        child: Row(children: [
                          Container(width: 13, height: 13, decoration: BoxDecoration(color: s.primary, shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              height: 11,
                              decoration: BoxDecoration(color: s.secondaryContainer, borderRadius: BorderRadius.circular(6)),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                palette.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w400),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
