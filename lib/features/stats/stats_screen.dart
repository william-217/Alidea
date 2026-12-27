import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formats.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../widgets/common.dart';
import 'charts.dart';
import 'reviews_screen.dart';
import 'stats_calc.dart';

const _chipKinds = [PeriodKind.week, PeriodKind.month, PeriodKind.threeMonths, PeriodKind.year, PeriodKind.all];

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(statsKindProvider);
    final period = ref.watch(statsPeriodProvider);
    final format = ref.watch(statsFormatProvider);
    final stats = ref.watch(statsProvider);
    final loading = ref.watch(entriesProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics', style: TextStyle(fontWeight: FontWeight.w600))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                // Period chips (feedback from Prof. Elsa: more periods than "this year" and "all time").
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      for (final k in [..._chipKinds, if (kind == PeriodKind.custom) PeriodKind.custom])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(k.label),
                            selected: kind == k,
                            onSelected: (_) {
                              if (k == PeriodKind.custom) return;
                              ref.read(statsAnchorProvider.notifier).state = DateTime.now();
                              ref.read(statsKindProvider.notifier).state = k;
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                if (kind != PeriodKind.all) _PeriodNav(period: period),
                const _FormatFilter(),
                const _Label('Summary'),
                _Summary(stats: stats),
                if (stats.count == 0)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(children: [
                      Icon(Icons.bar_chart, size: 44, color: context.cs.onSurfaceVariant),
                      const SizedBox(height: 8),
                      Text('Nothing finished in this period', style: TextStyle(color: context.cs.onSurfaceVariant)),
                      const SizedBox(height: 12),
                      if (kind != PeriodKind.all)
                        OutlinedButton(
                          onPressed: () => ref.read(statsKindProvider.notifier).state = PeriodKind.all,
                          child: const Text('Show all time'),
                        ),
                    ]),
                  )
                else ...[
                  _Card(
                    title: 'Titles finished',
                    subtitle: stats.bucketTitle.replaceFirst('Titles finished ', ''),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BucketBarChart(buckets: stats.buckets),
                        const SizedBox(height: 4),
                        Text('Based on ${stats.count} ${stats.count == 1 ? 'title' : 'titles'}', style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (format == null) _ConsumeCard(stats: stats),
                  _Card(
                    title: 'Your ratings',
                    subtitle: stats.ratedCount == 0 ? 'No rated titles in this period' : '${stats.ratedCount} rated',
                    child: Column(children: [
                      for (var s = 5; s >= 1; s--)
                        HBarRow(
                          label: '$s ★ ${ratingLabels[s - 1]}',
                          value: stats.ratingCounts[s - 1].toDouble(),
                          maxValue: stats.ratingCounts.fold<int>(0, (m, c) => c > m ? c : m).toDouble(),
                          valueText: '${stats.ratingCounts[s - 1]}',
                        ),
                    ]),
                  ),
                  if (format == null && stats.formatAverages.isNotEmpty)
                    _Card(
                      title: 'Average rating by type',
                      subtitle: 'Hatched bars have fewer than 3 ratings, so they are not reliable yet',
                      child: Column(children: [
                        for (final a in stats.formatAverages)
                          HBarRow(
                            label: a.format.label,
                            icon: a.format.icon,
                            value: a.average,
                            maxValue: 5,
                            valueText: '${a.average.toStringAsFixed(1)} (${a.count})',
                            hatched: a.lowSample,
                          ),
                      ]),
                    ),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Your reviews'),
                    onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ReviewsScreen())),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.cs.onSurfaceVariant)),
      );
}

/// ‹  December 2026 ▾  ›   Tap the name to jump to any period, or pick a custom range.
class _PeriodNav extends ConsumerWidget {
  const _PeriodNav({required this.period});
  final StatsPeriod period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final isCurrent = period.end.isAfter(now);
    void shift(int n) => ref.read(statsAnchorProvider.notifier).state = period.shift(n).start;
    return Row(
      children: [
        IconButton(icon: const Icon(Icons.chevron_left), tooltip: 'Previous', onPressed: period.canShift ? () => shift(-1) : null),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _pickPeriod(context, ref, period),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Text(period.label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                const Icon(Icons.arrow_drop_down),
              ]),
            ),
          ),
        ),
        IconButton(icon: const Icon(Icons.chevron_right), tooltip: 'Next', onPressed: period.canShift && !isCurrent ? () => shift(1) : null),
      ],
    );
  }

  Future<void> _pickPeriod(BuildContext context, WidgetRef ref, StatsPeriod current) async {
    final kind = current.kind == PeriodKind.custom ? PeriodKind.month : current.kind;
    final count = switch (kind) {
      PeriodKind.week => 12,
      PeriodKind.month => 12,
      PeriodKind.threeMonths => 8,
      _ => 6,
    };
    final base = StatsPeriod.containing(kind, DateTime.now());
    final options = [for (var i = 0; i < count; i++) base.shift(-i)];
    final choice = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(shrinkWrap: true, children: [
            for (final p in options)
              ListTile(
                title: Text(p.label),
                trailing: p.start == current.start && current.kind == kind ? Icon(Icons.check, color: context.cs.primary) : null,
                onTap: () => Navigator.pop(ctx, p),
              ),
            ListTile(
              leading: const Icon(Icons.date_range),
              title: const Text('Custom range'),
              onTap: () => Navigator.pop(ctx, 'custom'),
            ),
          ]),
        ),
      ),
    );
    if (choice is StatsPeriod) {
      ref.read(statsAnchorProvider.notifier).state = choice.start;
      ref.read(statsKindProvider.notifier).state = choice.kind;
    } else if (choice == 'custom' && context.mounted) {
      final now = DateTime.now();
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(now.year + 1, 12, 31),
        helpText: 'Choose a period',
      );
      if (range == null) return;
      ref.read(statsCustomProvider.notifier).state = StatsPeriod.custom(range.start, range.end);
      ref.read(statsKindProvider.notifier).state = PeriodKind.custom;
    }
  }
}

class _FormatFilter extends ConsumerWidget {
  const _FormatFilter();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(statsFormatProvider);
    void set(MediaFormat? f) => ref.read(statsFormatProvider.notifier).state = f;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Label('Format'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, runSpacing: 0, children: [
            ChoiceChip(label: const Text('All formats'), selected: selected == null, onSelected: (_) => set(null)),
            for (final f in MediaFormat.values) ChoiceChip(label: Text(f.label), selected: selected == f, onSelected: (_) => set(f)),
          ]),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.stats});
  final StatsResult stats;

  @override
  Widget build(BuildContext context) {
    final delta = deltaText(stats);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(children: [
            Expanded(child: _Tile(label: 'Titles finished', value: '${stats.count}', note: delta ?? '–')),
            const SizedBox(width: 8),
            Expanded(child: _Tile(label: 'Hours', value: _hours(stats.hours), note: stats.count == 0 ? '–' : 'estimated')),
            const SizedBox(width: 8),
            Expanded(
              child: _Tile(
                label: 'Average rating',
                value: stats.average == null ? '–' : '${stats.average!.toStringAsFixed(1)} ★',
                note: stats.ratedCount == 0 ? '–' : '${stats.ratedCount} rated',
              ),
            ),
          ]),
          Padding(
            padding: EdgeInsets.fromLTRB(2, 8, 2, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              // Usability test U7: one line that says what the average is made of.
              child: Text(
                'Average rating is the mean of the stars you gave to titles finished in this period.',
                style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _hours(double h) => h >= 100 || h == h.roundToDouble() ? h.round().toString() : h.toStringAsFixed(1);
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.note});
  final String label;
  final String value;
  final String note;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: context.cs.onSurfaceVariant)),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
            Text(note, style: TextStyle(fontSize: 11, color: context.cs.onSurfaceVariant)),
          ],
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.subtitle, required this.child, this.trailing});
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
                  ]),
                ),
                if (trailing != null) trailing!,
              ]),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      );
}

/// "What you consume": titles or hours, by type of media, with a share in percent.
class _ConsumeCard extends StatefulWidget {
  const _ConsumeCard({required this.stats});
  final StatsResult stats;
  @override
  State<_ConsumeCard> createState() => _ConsumeCardState();
}

class _ConsumeCardState extends State<_ConsumeCard> {
  bool _hours = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.stats;
    final values = <MediaFormat, double>{
      for (final f in MediaFormat.values)
        if ((s.byFormat[f] ?? 0) > 0) f: _hours ? (s.hoursByFormat[f] ?? 0) : s.byFormat[f]!.toDouble(),
    };
    final total = values.values.fold<double>(0, (a, b) => a + b);
    final max = values.values.fold<double>(0, (a, b) => b > a ? b : a);
    final sorted = values.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return _Card(
      title: 'What you consume',
      subtitle: 'By type of media',
      trailing: SegmentedButton<bool>(
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: const [ButtonSegment(value: false, label: Text('Titles')), ButtonSegment(value: true, label: Text('Hours'))],
        selected: {_hours},
        onSelectionChanged: (v) => setState(() => _hours = v.first),
      ),
      child: Column(children: [
        for (final e in sorted)
          HBarRow(
            label: e.key.label,
            icon: e.key.icon,
            value: e.value,
            maxValue: max,
            valueText: '${_hours ? e.value.round() : e.value.toInt()} · ${total == 0 ? 0 : (e.value / total * 100).round()}%',
          ),
      ]),
    );
  }
}
