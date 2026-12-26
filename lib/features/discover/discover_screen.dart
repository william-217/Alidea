import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formats.dart';
import '../../core/theme.dart';
import '../../models/catalog_item.dart';
import '../../providers.dart';
import '../detail/detail_screen.dart';
import '../widgets/common.dart';
import 'request_screen.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});
  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Search while typing, after a short pause.
  void _typed(String text) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) _submit(text);
    });
  }

  void _submit(String text) {
    ref.read(discoverSubmittedProvider.notifier).state = text.trim();
  }

  @override
  Widget build(BuildContext context) {
    // A search started from the Library arrives here through this provider.
    ref.listen<String>(discoverQueryProvider, (_, next) {
      if (next.isEmpty) return;
      _controller.text = next;
      _submit(next);
      ref.read(discoverQueryProvider.notifier).state = '';
    });

    final results = ref.watch(discoverResultsProvider);
    final format = ref.watch(discoverFormatProvider);
    final submitted = ref.watch(discoverSubmittedProvider);
    final library = ref.watch(entriesProvider).valueOrNull ?? const [];
    final inLibrary = {for (final e in library) e.id};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (t) {
                    _debounce?.cancel();
                    _submit(t);
                  },
                  onChanged: _typed,
                  decoration: InputDecoration(
                    hintText: 'Search all titles',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _controller.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: 'Clear',
                            onPressed: () {
                              _controller.clear();
                              _submit('');
                              setState(() {});
                            },
                          ),
                    filled: true,
                    fillColor: context.cardFill,
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: context.cs.primary, width: 2)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              FormatUnderlineTabs(selected: format, onChanged: (f) => ref.read(discoverFormatProvider.notifier).state = f),
            ],
          ),
        ),
      ),
      body: results.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _Failure(onRetry: () => ref.invalidate(discoverResultsProvider)),
        data: (r) {
          final children = <Widget>[];
          if (r.notConfigured.isNotEmpty) {
            children.add(_Banner(
              icon: Icons.key_off_outlined,
              text: '${r.notConfigured.join(', ')}: API key missing. See the README.',
            ));
          }
          if (r.failed.isNotEmpty) {
            children.add(_Banner(
              icon: Icons.wifi_off,
              text: 'Could not load: ${r.failed.join(', ')}. The rest is shown below.',
            ));
          }
          if (r.items.isEmpty) {
            return Column(
              children: [
                ...children,
                Expanded(
                  child: submitted.isEmpty
                      ? const EmptyState(icon: Icons.explore_outlined, title: 'Nothing to show', message: 'Try searching for a title.')
                      : _NotFound(query: submitted),
                ),
              ],
            );
          }
          return ListView(
            children: [
              ...children,
              if (submitted.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('Popular right now', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              for (final item in r.items) _ResultTile(item: item, added: inLibrary.contains(item.key)),
              if (submitted.isNotEmpty) _RequestFooter(query: submitted),
            ],
          );
        },
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.cs.primaryContainer, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, size: 20, color: context.cs.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: context.cs.onSurface))),
        ]),
      );
}

class _Failure extends StatelessWidget {
  const _Failure({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.wifi_off,
        title: 'Could not load titles',
        message: 'Check your connection and try again.',
        action: FilledButton(onPressed: onRetry, child: const Text('Try again')),
      );
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.item, required this.added});
  final CatalogItem item;
  final bool added;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: SizedBox(width: 44, height: 64, child: CoverImage(url: item.coverUrl, format: item.format, radius: 6)),
      title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: added
          ? const Chip(label: Text('In library'), visualDensity: VisualDensity.compact)
          : const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => DetailScreen(item: item)),
      ),
    );
  }
}

/// Nothing found: one clear action, "Request this title" (usability test U8).
/// Add to library is only offered on titles that exist.
class _NotFound extends StatelessWidget {
  const _NotFound({required this.query});
  final String query;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('No results for $query', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => RequestScreen(initialTitle: query)),
                ),
                child: const Text('Request this title'),
              ),
            ),
          ],
        ),
      );
}

class _RequestFooter extends StatelessWidget {
  const _RequestFooter({required this.query});
  final String query;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => RequestScreen(initialTitle: query)),
            ),
            child: const Text("Can't find it? Request a title"),
          ),
        ),
      );
}
