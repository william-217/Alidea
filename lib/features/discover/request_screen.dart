// ignore_for_file: deprecated_member_use
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import '../../providers.dart';
import '../../core/theme.dart';
import '../widgets/common.dart';

/// Ask for a title that is missing. One form, one button: the switch decides
/// if the title is also added to the library as a custom entry (usability test U8).
class RequestScreen extends ConsumerStatefulWidget {
  const RequestScreen({super.key, this.initialTitle = ''});
  final String initialTitle;
  @override
  ConsumerState<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends ConsumerState<RequestScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(text: widget.initialTitle);
  final _year = TextEditingController();
  final _link = TextEditingController();
  MediaFormat _format = MediaFormat.book;
  bool _addToLibrary = true;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    setState(() => _busy = true);
    final repo = ref.read(repoProvider);
    final title = _title.text.trim();
    final year = int.tryParse(_year.text.trim());
    final link = _link.text.trim();
    try {
      await repo.addRequest(uid, format: _format, title: title, year: year, sourceLink: link.isEmpty ? null : link);
      if (_addToLibrary) {
        final now = DateTime.now();
        final custom = CatalogItem(
          source: 'custom',
          externalId: '${now.microsecondsSinceEpoch}',
          format: _format,
          title: title,
          year: year,
          detailed: true,
        );
        await repo.saveEntry(uid, custom.toEntry(status: EntryStatus.planned, now: now));
      }
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(context, _addToLibrary ? 'Request sent and added to your library' : 'Request sent', success: true);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        showMessage(context, 'Could not send the request. Try again.');
      }
    }
  }

  Widget _labeled(String label, Widget field) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.cs.onSurfaceVariant)),
            const SizedBox(height: 6),
            field,
          ],
        ),
      );

  InputDecoration _decoration(String hint, {String? helper}) {
    final line = Theme.of(context).colorScheme.outlineVariant;
    return InputDecoration(
      hintText: hint,
      helperText: helper,
      filled: true,
      fillColor: context.cardFill,
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.cs.primary, width: 2)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request title')),
      body: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _labeled(
                    'Format',
                    DropdownButtonFormField<MediaFormat>(
                      value: _format,
                      decoration: _decoration('Choose a format'),
                      items: [for (final f in MediaFormat.values) DropdownMenuItem(value: f, child: Text(f.singular))],
                      onChanged: (f) => setState(() => _format = f ?? _format),
                    ),
                  ),
                  _labeled(
                    'Title',
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.words,
                      decoration: _decoration('Title'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the title' : null,
                    ),
                  ),
                  _labeled(
                    'Year (optional)',
                    TextFormField(
                      controller: _year,
                      keyboardType: TextInputType.number,
                      decoration: _decoration('Add a year'),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return null;
                        final y = int.tryParse(t);
                        return (y == null || y < 1000 || y > 2100) ? 'Enter a year like 2019' : null;
                      },
                    ),
                  ),
                  _labeled(
                    'Link (optional)',
                    TextFormField(
                      controller: _link,
                      keyboardType: TextInputType.url,
                      decoration: _decoration('Paste a link', helper: 'A page where we can find it, e.g. IMDb or a shop.'),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Also add it to my library now'),
                    subtitle: const Text('Saved as a custom entry, so you can start tracking it.'),
                    value: _addToLibrary,
                    onChanged: (v) => setState(() => _addToLibrary = v),
                  ),
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _send,
                    child: _busy
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Send request'),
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
