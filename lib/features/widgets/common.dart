import 'package:material_ui/material_ui.dart';
import '../../core/formats.dart';
import '../../core/theme.dart';
import '../../models/entry.dart';

/// Cover image with a graceful placeholder (no cover, loading or error).
class CoverImage extends StatelessWidget {
  const CoverImage({super.key, required this.url, required this.format, this.radius = 10});
  final String? url;
  final MediaFormat format;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: context.cs.primaryContainer,
      alignment: Alignment.center,
      child: Icon(format.icon, color: context.cs.primary, size: 32),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null || url!.isEmpty
          ? placeholder
          : Image.network(
              url!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => placeholder,
              loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
            ),
    );
  }
}

/// Library cover: the title sits over the picture, a blue badge shows the
/// progress, a small icon shows the format and "+1" adds one episode at once.
class CoverCard extends StatelessWidget {
  const CoverCard({super.key, required this.entry, required this.onTap, this.onPlus});
  final Entry entry;
  final VoidCallback onTap;

  /// Quick "+1". Only shown for titles that are in progress.
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final active = e.status == EntryStatus.inProgress && e.hasProgress;
    return Semantics(
      button: true,
      label: '${e.title}, ${e.format.singular}${active ? ', ${e.progressSentence}' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(url: e.coverUrl, format: e.format),
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xCC000000)],
                    ),
                  ),
                ),
              ),
            ),
            if (active)
              Positioned(
                left: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: context.cs.primary, borderRadius: BorderRadius.circular(6)),
                  child: Text(e.badge, style: TextStyle(color: context.cs.onPrimary, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
            Positioned(
              right: 6,
              top: 6,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Color(0x99000000), shape: BoxShape.circle),
                child: Icon(e.format.icon, size: 12, color: Colors.white),
              ),
            ),
            Positioned(
              left: 8,
              right: active && onPlus != null ? 40 : 8,
              bottom: 8,
              child: Text(
                e.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            if (active && onPlus != null)
              Positioned(
                right: 4,
                bottom: 4,
                child: Semantics(
                  button: true,
                  label: e.format.quickLabel,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onPlus,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: context.cs.primary, shape: BoxShape.circle),
                        child: Text('+${e.format.quickStep}', style: TextStyle(color: context.cs.onPrimary, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// White rounded card with a thin border, used on Detail, Stats and Settings.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.margin});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: context.cardFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Five stars. Always tappable, whatever the status (usability fix U1).
/// Tapping the star that is already selected clears the rating.
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.value, this.onChanged, this.size = 36});
  final int value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Semantics(
            label: '$i of 5 stars',
            button: onChanged != null,
            selected: i == value,
            child: InkResponse(
              radius: size * 0.7,
              onTap: onChanged == null ? null : () => onChanged!(value == i ? 0 : i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(
                  i <= value ? Icons.star : Icons.star_border,
                  size: size,
                  color: i <= value ? context.cs.primary : context.cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: context.cs.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
              if (message != null) ...[
                const SizedBox(height: 6),
                Text(message!, textAlign: TextAlign.center, style: TextStyle(color: context.cs.onSurfaceVariant)),
              ],
              if (action != null) ...[const SizedBox(height: 16), action!],
            ],
          ),
        ),
      );
}

/// Text tabs with a blue underline: All, Books, Comics, Films, Series, Animation, Games.
class FormatUnderlineTabs extends StatelessWidget {
  const FormatUnderlineTabs({super.key, required this.selected, required this.onChanged});
  final MediaFormat? selected;
  final ValueChanged<MediaFormat?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          _tab(context, 'All', selected == null, () => onChanged(null)),
          for (final f in MediaFormat.values) _tab(context, f.label, selected == f, () => onChanged(f)),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, String label, bool on, VoidCallback tap) {
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: on ? context.cs.primary : Colors.transparent, width: 3)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              color: on ? context.cs.primary : context.cs.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small outlined pill, e.g. the status under the title on the detail screen.
class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(color: context.cs.primary),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: TextStyle(color: context.cs.primary, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

void showMessage(BuildContext context, String text, {bool success = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        if (success) ...[const Icon(Icons.check, size: 18), const SizedBox(width: 8)],
        Expanded(child: Text(text)),
      ]),
    ));
}
