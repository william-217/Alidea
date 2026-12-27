import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/formats.dart';
import 'features/stats/stats_calc.dart';
import 'models/catalog_item.dart';
import 'models/entry.dart';
import 'models/misc.dart';
import 'services/auth_service.dart';
import 'services/catalog/catalog_service.dart';
import 'services/firestore_repo.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final repoProvider = Provider<FirestoreRepo>((ref) => FirestoreRepo(FirebaseFirestore.instance));
final catalogServiceProvider = Provider<CatalogService>((ref) => CatalogService());

/// Emits whenever the user signs in, signs out or links an account.
final authStateProvider = StreamProvider<User?>((ref) => FirebaseAuth.instance.userChanges());

/// The uid of the current user. Only read it below the sign-in gate.
final uidProvider = Provider<String?>((ref) => ref.watch(authStateProvider).valueOrNull?.uid);

final entriesProvider = StreamProvider<List<Entry>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream<List<Entry>>.empty();
  return ref.watch(repoProvider).entries(uid);
});

final collectionsProvider = StreamProvider<List<Collection>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream<List<Collection>>.empty();
  return ref.watch(repoProvider).collections(uid);
});

final requestsProvider = StreamProvider<List<TitleRequest>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream<List<TitleRequest>>.empty();
  return ref.watch(repoProvider).myRequests(uid);
});

final profileProvider = StreamProvider<UserProfile>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream<UserProfile>.empty();
  return ref.watch(repoProvider).profile(uid);
});

ThemeMode themeModeOf(UserProfile? p) => switch (p?.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

/// Looks one entry up by id (null if it is not in the library).
final entryByIdProvider = Provider.family<Entry?, String>((ref, id) {
  final list = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
  for (final e in list) {
    if (e.id == id) return e;
  }
  return null;
});

// ---- navigation between tabs ----
final homeTabProvider = StateProvider<int>((ref) => 0);

/// Text to put in the Discover search box when jumping there from Library.
final discoverQueryProvider = StateProvider<String>((ref) => '');

// ---- Library filters ----
enum LibrarySort { recent, title, rating }

extension LibrarySortX on LibrarySort {
  String get label => switch (this) {
        LibrarySort.recent => 'Recently updated',
        LibrarySort.title => 'Title A to Z',
        LibrarySort.rating => 'Your rating',
      };
}

final libraryFormatProvider = StateProvider<MediaFormat?>((ref) => null);

/// null = All.
final libraryStatusProvider = StateProvider<EntryStatus?>((ref) => null);
final librarySortProvider = StateProvider<LibrarySort>((ref) => LibrarySort.recent);
final librarySearchProvider = StateProvider<String>((ref) => '');

final libraryListProvider = Provider<List<Entry>>((ref) {
  final all = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
  final format = ref.watch(libraryFormatProvider);
  final status = ref.watch(libraryStatusProvider);
  final sort = ref.watch(librarySortProvider);
  final query = ref.watch(librarySearchProvider).trim().toLowerCase();
  final list = all.where((e) {
    if (format != null && e.format != format) return false;
    if (status != null && e.status != status) return false;
    if (query.isNotEmpty && !e.title.toLowerCase().contains(query)) return false;
    return true;
  }).toList();
  switch (sort) {
    case LibrarySort.recent:
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    case LibrarySort.title:
      list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    case LibrarySort.rating:
      list.sort((a, b) => b.rating.compareTo(a.rating));
  }
  return list;
});

// ---- Discover ----
final discoverFormatProvider = StateProvider<MediaFormat?>((ref) => null);

/// What is submitted in the search box (empty = show popular titles).
final discoverSubmittedProvider = StateProvider<String>((ref) => '');

final discoverResultsProvider = FutureProvider<CatalogResult>((ref) {
  final query = ref.watch(discoverSubmittedProvider).trim();
  final format = ref.watch(discoverFormatProvider);
  final service = ref.watch(catalogServiceProvider);
  return query.isEmpty ? service.popular(format) : service.search(query, format);
});

/// Fills in the details of one catalog item (episodes, runtime, description).
final catalogDetailsProvider = FutureProvider.family<CatalogItem, CatalogItem>((ref, item) {
  return ref.watch(catalogServiceProvider).details(item);
});

// ---- Stats ----
final statsKindProvider = StateProvider<PeriodKind>((ref) => PeriodKind.month);
final statsAnchorProvider = StateProvider<DateTime>((ref) => DateTime.now());
final statsCustomProvider = StateProvider<StatsPeriod?>((ref) => null);
final statsFormatProvider = StateProvider<MediaFormat?>((ref) => null);

final statsPeriodProvider = Provider<StatsPeriod>((ref) {
  final kind = ref.watch(statsKindProvider);
  final anchor = ref.watch(statsAnchorProvider);
  final entries = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
  if (kind == PeriodKind.custom) {
    return ref.watch(statsCustomProvider) ?? StatsPeriod.containing(PeriodKind.month, anchor);
  }
  DateTime? earliest;
  for (final e in entries) {
    final f = e.finishedAt;
    if (f != null && (earliest == null || f.isBefore(earliest))) earliest = f;
  }
  return StatsPeriod.containing(kind, anchor, earliest: earliest);
});

final statsProvider = Provider<StatsResult>((ref) {
  final entries = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
  return computeStats(entries, ref.watch(statsPeriodProvider), format: ref.watch(statsFormatProvider));
});
