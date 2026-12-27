import 'package:material_ui/material_ui.dart';
import '../../core/theme.dart';
import 'stats_calc.dart';

/// Vertical bars, one per bucket, with the count above and the label below.
class BucketBarChart extends StatelessWidget {
  const BucketBarChart({super.key, required this.buckets, this.height = 140});
  final List<Bucket> buckets;
  final double height;

  @override
  Widget build(BuildContext context) {
    final max = buckets.fold<int>(0, (m, b) => b.count > m ? b.count : m);
    final dense = buckets.length > 12;
    return SizedBox(
      height: height + 40,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final b in buckets)
            Expanded(
              child: Semantics(
                label: '${b.label}: ${b.count}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!dense || b.count > 0)
                      Text('${b.count}', style: TextStyle(fontSize: 11, color: context.cs.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: max == 0 ? 2 : (b.count / max) * height + (b.count > 0 ? 0 : 2),
                      decoration: BoxDecoration(
                        color: b.count > 0 ? context.cs.primary : context.cs.outlineVariant,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 18,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(b.label, style: TextStyle(fontSize: 11, color: context.cs.onSurfaceVariant)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One horizontal bar per row. A hatched bar means "few ratings, not reliable".
class HBarRow extends StatelessWidget {
  const HBarRow({
    super.key,
    required this.label,
    required this.value,
    required this.maxValue,
    required this.valueText,
    this.hatched = false,
    this.icon,
  });
  final String label;
  final double value;
  final double maxValue;
  final String valueText;
  final bool hatched;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fraction = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 16, color: context.cs.onSurfaceVariant), const SizedBox(width: 4)],
                Expanded(child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => Stack(
                children: [
                  Container(height: 16, decoration: BoxDecoration(color: context.cs.primaryContainer.withAlpha(120), borderRadius: BorderRadius.circular(4))),
                  SizedBox(
                    width: c.maxWidth * fraction,
                    height: 16,
                    child: hatched
                        ? CustomPaint(painter: _HatchPainter(context.cs.primary, context.cs.primaryContainer))
                        : DecoratedBox(decoration: BoxDecoration(color: context.cs.primary, borderRadius: BorderRadius.circular(4))),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 76, child: Text(valueText, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _HatchPainter extends CustomPainter {
  _HatchPainter(this.line, this.fill);
  final Color line;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final clip = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4));
    canvas.save();
    canvas.clipRRect(clip);
    canvas.drawRect(Offset.zero & size, Paint()..color = fill);
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 2;
    for (double x = -size.height; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), stroke);
    }
    canvas.drawRRect(clip, Paint()
      ..style = PaintingStyle.stroke
      ..color = line
      ..strokeWidth = 1);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HatchPainter old) => old.line != line || old.fill != fill;
}
