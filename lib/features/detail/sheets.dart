import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formats.dart';
import '../../core/theme.dart';
import '../../models/catalog_item.dart';
import '../../models/entry.dart';
import '../../providers.dart';
import '../widgets/common.dart';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

Future<T?> _sheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SingleChildScrollView(child: child),
      ),
    );

/// One selectable row (a radio look without the Radio widget).
class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        inMutuallyExclusiveGroup: true,
        selected: selected,
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: selected ? context.cs.primaryContainer.withAlpha(150) : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(children: [
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: selected ? context.cs.primary : context.cs.onSurfaceVariant),
              const SizedBox(width: 12),
              Text(label),
            ]),
          ),
        ),
      );
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onChanged, this.min = 0, this.max});
  final int value;
  final int min;
  final int? max;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton.outlined(
          tooltip: 'Less',
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(width: 48, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
        IconButton.outlined(
          tooltip: 'More',
          onPressed: max == null || value < max! ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ]);
}

// ---------------------------------------------------------------- Add to library

class AddResult {
  const AddResult(this.status, this.progress, this.rating);
  final EntryStatus status;
  final int progress;
  final int rating;
}

/// "Add to library": Plan to start, In progress (with the episode) or Already finished (with a rating).
Future<AddResult?> showAddSheet(BuildContext context, CatalogItem item, {EntryStatus initial = EntryStatus.planned}) =>
    _sheet<AddResult>(context, _AddSheet(item: item, initial: initial));

class _AddSheet extends StatefulWidget {
  const _AddSheet({required this.item, required this.initial});
  final CatalogItem item;
  final EntryStatus initial;
  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  late EntryStatus _status = widget.initial;
  int _progress = 1;
  int _rating = 0;

  @override
  Widget build(BuildContext context) {
    final f = widget.item.format;
    final options = [
      (EntryStatus.planned, 'Plan to start'),
      if (f.tracksProgress) (EntryStatus.inProgress, 'In progress'),
      (EntryStatus.finished, 'Already finished'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Add to library', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final (s, label) in options) _OptionRow(label: label, selected: _status == s, onTap: () => setState(() => _status = s)),
        if (_status == EntryStatus.inProgress) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_cap(f.unitSingular), style: const TextStyle(fontWeight: FontWeight.w600)),
                if (widget.item.total != null)
                  Text('Out of ${widget.item.total} ${f.unitPlural}', style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
              ]),
            ),
            _Stepper(value: _progress, min: 0, max: widget.item.total, onChanged: (v) => setState(() => _progress = v)),
          ]),
        ],
        if (_status == EntryStatus.finished) ...[
          const SizedBox(height: 12),
          StarRating(value: _rating, onChanged: (r) => setState(() => _rating = r)),
          Text('Rating is optional', style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            AddResult(_status, _status == EntryStatus.inProgress ? _progress : 0, _status == EntryStatus.finished ? _rating : 0),
          ),
          child: const Text('Add'),
        ),
        Center(child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))),
      ],
    );
  }
}

// ---------------------------------------------------------------- Update progress

class ProgressResult {
  const ProgressResult(this.value, {this.finish = false});
  final int value;
  final bool finish;
}

/// "Update progress": type or step the number, drag the slider, +1 / +5, or Mark as finished.
Future<ProgressResult?> showProgressSheet(BuildContext context, Entry e) => _sheet<ProgressResult>(context, _ProgressSheet(entry: e));

class _ProgressSheet extends StatefulWidget {
  const _ProgressSheet({required this.entry});
  final Entry entry;
  @override
  State<_ProgressSheet> createState() => _ProgressSheetState();
}

class _ProgressSheetState extends State<_ProgressSheet> {
  late int _value = widget.entry.progress;
  late final TextEditingController _field = TextEditingController(text: '${widget.entry.progress}');

  int? get _total => widget.entry.total;

  void _set(int v) {
    var n = v < 0 ? 0 : v;
    if (_total != null && n > _total!) n = _total!;
    setState(() => _value = n);
    _field.value = TextEditingValue(text: '$n', selection: TextSelection.collapsed(offset: '$n'.length));
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final steps = e.format == MediaFormat.book ? const [10, 50] : const [1, 5];
    final total = _total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Update progress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton.outlined(tooltip: 'Less', onPressed: _value > 0 ? () => _set(_value - 1) : null, icon: const Icon(Icons.remove)),
          SizedBox(
            width: 96,
            child: TextField(
              controller: _field,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
              onChanged: (t) {
                final n = int.tryParse(t);
                if (n != null) {
                  var v = n < 0 ? 0 : n;
                  if (total != null && v > total) v = total;
                  setState(() => _value = v);
                }
              },
            ),
          ),
          IconButton.outlined(
            tooltip: 'More',
            onPressed: total == null || _value < total ? () => _set(_value + 1) : null,
            icon: const Icon(Icons.add),
          ),
        ]),
        Center(
          child: Text(
            total != null ? 'of $total ${e.format.unitPlural}' : e.format.unitPlural,
            style: TextStyle(color: context.cs.onSurfaceVariant),
          ),
        ),
        if (total != null && total > 0) ...[
          Slider(
            value: _value.clamp(0, total).toDouble(),
            min: 0,
            max: total.toDouble(),
            divisions: total <= 400 ? total : null,
            onChanged: (v) => _set(v.round()),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('0', style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
              Text('$total', style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
            ]),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          for (final s in steps) ActionChip(label: Text('+$s'), onPressed: () => _set(_value + s)),
          ActionChip(
            avatar: const Icon(Icons.check, size: 18),
            label: const Text('Mark as finished'),
            onPressed: () => Navigator.pop(context, ProgressResult(_value, finish: true)),
          ),
        ]),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => Navigator.pop(context, ProgressResult(_value)), child: const Text('Save')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      ],
    );
  }
}

// ---------------------------------------------------------------- How was it?

class RateResult {
  const RateResult(this.rating, this.review, this.isPrivate);
  final int rating;
  final String review;
  final bool isPrivate;
}

/// "How was it?": stars, optional review. Done saves, Skip closes (returns null).
Future<RateResult?> showRateSheet(BuildContext context, Entry e, {bool expanded = false}) =>
    _sheet<RateResult>(context, _RateSheet(entry: e, expanded: expanded));

class _RateSheet extends StatefulWidget {
  const _RateSheet({required this.entry, required this.expanded});
  final Entry entry;
  final bool expanded;
  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  late int _rating = widget.entry.rating;
  late final TextEditingController _text = TextEditingController(text: widget.entry.review);
  late bool _private = widget.entry.reviewPrivate;
  late bool _open = widget.expanded || widget.entry.review.isNotEmpty;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('How was it?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Center(child: StarRating(value: _rating, size: 44, onChanged: (r) => setState(() => _rating = r))),
        const SizedBox(height: 4),
        Center(child: Text(_rating > 0 ? ratingLabels[_rating - 1] : 'Tap a star', style: TextStyle(color: context.cs.onSurfaceVariant))),
        const SizedBox(height: 12),
        if (!_open)
          OutlinedButton(
            onPressed: () => setState(() => _open = true),
            style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.all(14)),
            child: const Row(children: [Expanded(child: Text('Add a review (optional)')), Icon(Icons.chevron_right)]),
          )
        else ...[
          TextField(
            controller: _text,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'What did you think?', border: OutlineInputBorder()),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Private, only you can see it'),
            value: _private,
            onChanged: (v) => setState(() => _private = v),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(onPressed: () => Navigator.pop(context, RateResult(_rating, _text.text.trim(), _private)), child: const Text('Done')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Skip')),
      ],
    );
  }
}

// ---------------------------------------------------------------- Add to list

Future<void> editCollections(BuildContext context, Entry e) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _CollectionsSheet(entry: e),
    );

class _CollectionsSheet extends ConsumerWidget {
  const _CollectionsSheet({required this.entry});
  final Entry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(collectionsProvider).valueOrNull ?? const [];
    final uid = ref.watch(uidProvider);
    final repo = ref.read(repoProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(alignment: Alignment.centerLeft, child: Text('Add to collection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          ),
          if (lists.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Text('You have no collections yet. Create one in the Collections tab, under My collections.')),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final c in lists)
                CheckboxListTile(
                  value: c.entryIds.contains(entry.id),
                  title: Text(c.name),
                  onChanged: uid == null
                      ? null
                      : (on) async {
                          final ids = [...c.entryIds];
                          if (on == true) {
                            if (!ids.contains(entry.id)) ids.add(entry.id);
                          } else {
                            ids.remove(entry.id);
                          }
                          try {
                            await repo.setCollectionEntries(uid, c.id, ids);
                          } catch (_) {
                            if (context.mounted) showMessage(context, 'Could not update the collection.');
                          }
                        },
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
