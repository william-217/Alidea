import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/dates.dart';
import '../../core/formats.dart';
import '../../core/theme.dart';
import '../../models/entry.dart';
import '../../models/misc.dart';
import '../../providers.dart';
import '../../services/auth_service.dart';
import '../auth/auth_screen.dart';
import 'appearance_screen.dart';
import '../collections/collections_screen.dart' show askName;
import '../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final profile = ref.watch(profileProvider).valueOrNull ?? const UserProfile();
    final uid = ref.watch(uidProvider);
    final entries = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
    final lists = ref.watch(collectionsProvider).valueOrNull ?? const <Collection>[];
    final requests = ref.watch(requestsProvider).valueOrNull ?? const <TitleRequest>[];
    final anonymous = user?.isAnonymous ?? true;
    final pending = requests.where((r) => r.status == 'pending').length;

    Future<void> update(Map<String, dynamic> data) async {
      if (uid == null) return;
      try {
        await ref.read(repoProvider).updateProfile(uid, data);
      } catch (_) {
        if (context.mounted) showMessage(context, 'Could not save the setting.');
      }
    }

    Future<void> editName() async {
      final name = await askName(context, title: 'Your name', initial: profile.displayName);
      if (name != null) await update({'displayName': name});
    }

    void soon() => showMessage(context, 'Coming soon');
    void open(Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

    return Scaffold(
      appBar: AppBar(title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w600))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppCard(
              child: anonymous
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Keep your library everywhere', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Your library is saved on this device. An account lets you open it on other devices.', style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 13)),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: FilledButton(onPressed: () => open(const AuthScreen(startOnLogin: true)), child: const Text('Log in'))),
                          const SizedBox(width: 8),
                          Expanded(child: OutlinedButton(onPressed: () => open(const AuthScreen()), child: const Text('Create account'))),
                        ]),
                      ],
                    )
                  : Column(children: [
                      Row(children: [
                        CircleAvatar(radius: 28, backgroundColor: context.cs.primaryContainer, child: Icon(Icons.person, color: context.cs.primary, size: 30)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(profile.displayName.isEmpty ? 'Your profile' : profile.displayName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                            Text(user?.email ?? '', style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 13)),
                          ]),
                        ),
                        OutlinedButton(onPressed: editName, child: const Text('Edit profile')),
                      ]),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                        _Count('${entries.length}', 'titles'),
                        _Count('${entries.where((e) => e.rating > 0).length}', 'rated'),
                        _Count('${lists.length}', 'collections'),
                      ]),
                    ]),
            ),
          ),

          if (!anonymous) ...[
            const _Header('Account'),
            _Tile(icon: Icons.person_outline, title: 'Profile', onTap: editName),
            _Tile(
              icon: Icons.logout,
              title: 'Log out',
              color: Theme.of(context).colorScheme.error,
              showChevron: false,
              onTap: () => ref.read(authServiceProvider).signOut(),
            ),
          ],

          const _Header('Privacy'),
          SwitchListTile(
            secondary: const Icon(Icons.visibility_outlined),
            title: const Text('Who can see my ratings'),
            subtitle: Text(profile.ratingsVisible ? 'Visible on my profile' : 'Only me'),
            value: profile.ratingsVisible,
            onChanged: (v) => update({'ratingsVisible': v}),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.lock_outline),
            title: const Text('Reviews are private by default'),
            value: profile.privateReviewsDefault,
            onChanged: (v) => update({'privateReviewsDefault': v}),
          ),

          const _Header('Import and sync'),
          _Tile(icon: Icons.file_download_outlined, title: 'Import from another app', subtitle: 'Coming soon', onTap: soon),
          _Tile(icon: Icons.link, title: 'Connect streaming and gaming platforms', subtitle: 'Coming soon', onTap: soon),

          const _Header('Requests'),
          _Tile(
            icon: Icons.outbox_outlined,
            title: 'My title requests',
            badge: pending > 0 ? '$pending pending' : null,
            onTap: () => open(const _RequestsScreen()),
          ),

          const _Header('Community'),
          _Tile(icon: Icons.forum_outlined, title: 'Community and discussions', subtitle: 'Coming soon', onTap: soon),

          const _Header('App'),
          _Tile(icon: Icons.notifications_none, title: 'Notifications', subtitle: 'Coming soon', onTap: soon),
          _Tile(
            icon: Icons.palette_outlined,
            title: 'Appearance',
            subtitle: '${switch (profile.themeMode) { 'light' => 'Light', 'dark' => 'Dark', _ => 'System' }} · ${paletteById(profile.palette).name}${profile.pureBlack ? ' · Pure black' : ''}',
            onTap: () => open(const AppearanceScreen()),
          ),
          _Tile(icon: Icons.language, title: 'Language', subtitle: 'English', onTap: soon),

          const _Header('Your data'),
          _Tile(icon: Icons.download_outlined, title: 'Export my data', subtitle: 'Everything the app stores about you, as JSON', onTap: () => _export(context, ref)),
          _Tile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy policy',
            onTap: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Privacy policy'),
                content: const SingleChildScrollView(child: Text(_policy)),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
              ),
            ),
          ),
          _Tile(
            icon: Icons.delete_forever_outlined,
            title: 'Delete my account and data',
            color: Theme.of(context).colorScheme.error,
            showChevron: false,
            onTap: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    try {
      final json = await ref.read(repoProvider).exportJson(uid);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Your data'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: SelectableText(json, style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: json));
                if (ctx.mounted) showMessage(ctx, 'Copied to the clipboard', success: true);
              },
              child: const Text('Copy'),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      );
    } catch (_) {
      if (context.mounted) showMessage(context, 'Could not export your data.');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete everything?'),
        content: const Text('Your library, collections, reviews and account are deleted for good. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final auth = ref.read(authServiceProvider);
    try {
      // E-mail accounts confirm the password first, so the final step cannot fail halfway.
      if (!auth.isAnonymous) {
        if (!context.mounted) return;
        final password = await _askPassword(context);
        if (password == null) return;
        await auth.reauthenticate(password);
      }
      // Data first: after the account is gone, the security rules would refuse it.
      await ref.read(repoProvider).deleteAllUserData(uid);
      await auth.deleteUser();
      await auth.ensureSignedIn();
      if (context.mounted) showMessage(context, 'Your account and data were deleted', success: true);
    } catch (e) {
      if (context.mounted) showMessage(context, AuthService.message(e));
    }
  }

  Future<String?> _askPassword(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm your password'),
        content: TextField(controller: controller, obscureText: true, autofocus: true, decoration: const InputDecoration(labelText: 'Password')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.isEmpty ? null : controller.text), child: const Text('Continue')),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        Text(label, style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
      ]);
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text.toUpperCase(), style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.onTap, this.subtitle, this.badge, this.color, this.showChevron = true});
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? badge;
  final Color? color;
  final bool showChevron;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: TextStyle(color: color)),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (badge != null) Chip(label: Text(badge!), visualDensity: VisualDensity.compact),
          if (showChevron) const Icon(Icons.chevron_right),
        ]),
        onTap: onTap,
      );
}

class _RequestsScreen extends ConsumerWidget {
  const _RequestsScreen();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(requestsProvider).valueOrNull ?? const <TitleRequest>[];
    return Scaffold(
      appBar: AppBar(title: const Text('My title requests')),
      body: list.isEmpty
          ? const EmptyState(icon: Icons.outbox_outlined, title: 'No requests yet', message: 'When you cannot find a title, you can request it from Discover.')
          : ListView(children: [
              for (final r in list)
                ListTile(
                  leading: Icon(r.format.icon),
                  title: Text(r.title),
                  subtitle: Text('${r.format.singular}${r.year != null ? ' · ${r.year}' : ''} · ${formatDate(r.createdAt)}'),
                  trailing: Chip(
                    label: Text(switch (r.status) { 'added' => 'Added', 'rejected' => 'Not added', _ => 'Pending' }),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ]),
    );
  }
}

const _policy = 'What we store: the titles in your library, your progress, ratings and reviews, your collections, '
    'your title requests and the settings on this screen. If you create an account we also store your e-mail address.\n\n'
    'Why: to show your library on all your devices and to calculate your statistics.\n\n'
    'Who can see it: only you. Reviews are private unless you choose to share them. Searches for titles are sent to '
    'OMDb, TVmaze, RAWG, Open Library and AniList (and TMDB if enabled), without your name or account.\n\n'
    'Your rights: you can export all your data and delete your account and data at any time from this screen.\n\n'
    'This is a course prototype. Replace this text with your real policy before publishing.';
