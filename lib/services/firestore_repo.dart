import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/formats.dart';
import '../models/entry.dart';
import '../models/misc.dart';

/// All reads and writes to Firestore. Data lives under users/{uid}, except
/// the title requests, which are in the top-level `requests` collection.
class FirestoreRepo {
  FirestoreRepo(this._db);
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> _entries(String uid) => _user(uid).collection('entries');
  CollectionReference<Map<String, dynamic>> _collections(String uid) => _user(uid).collection('collections');
  CollectionReference<Map<String, dynamic>> get _requests => _db.collection('requests');

  // ---- profile ----
  Future<void> ensureProfile(String uid) async {
    final doc = _user(uid);
    final snap = await doc.get();
    if (!snap.exists) {
      await doc.set({
        'displayName': '',
        'ratingsVisible': true,
        'privateReviewsDefault': true,
        'themeMode': 'system',
        'createdAt': Timestamp.now(),
      });
    }
  }

  Stream<UserProfile> profile(String uid) => _user(uid).snapshots().map((s) => UserProfile.fromMap(s.data()));

  Future<void> updateProfile(String uid, Map<String, dynamic> data) =>
      _user(uid).set(data, SetOptions(merge: true));

  // ---- entries ----
  Stream<List<Entry>> entries(String uid) => _entries(uid)
      .snapshots()
      .map((s) => s.docs.map((d) => Entry.fromMap(d.id, d.data())).toList());

  Future<void> saveEntry(String uid, Entry e) => _entries(uid).doc(e.id).set(e.toMap());

  Future<void> saveEntries(String uid, List<Entry> list) async {
    for (var i = 0; i < list.length; i += 400) {
      final batch = _db.batch();
      for (final e in list.skip(i).take(400)) {
        batch.set(_entries(uid).doc(e.id), e.toMap());
      }
      await batch.commit();
    }
  }

  /// Removes the entry and takes it out of every collection that holds it.
  Future<void> deleteEntry(String uid, String id) async {
    final batch = _db.batch();
    batch.delete(_entries(uid).doc(id));
    final inCollections = await _collections(uid).where('entryIds', arrayContains: id).get();
    for (final d in inCollections.docs) {
      batch.update(d.reference, {'entryIds': FieldValue.arrayRemove([id])});
    }
    await batch.commit();
  }

  // ---- collections ----
  Stream<List<Collection>> collections(String uid) => _collections(uid)
      .snapshots()
      .map((s) => s.docs.map((d) => Collection.fromMap(d.id, d.data())).toList());

  Future<void> createCollection(String uid, String name) =>
      _collections(uid).add({'name': name, 'entryIds': <String>[], 'createdAt': Timestamp.now()});

  Future<void> renameCollection(String uid, String id, String name) =>
      _collections(uid).doc(id).update({'name': name});

  Future<void> setCollectionEntries(String uid, String id, List<String> entryIds) =>
      _collections(uid).doc(id).update({'entryIds': entryIds});

  Future<void> deleteCollection(String uid, String id) => _collections(uid).doc(id).delete();

  // ---- title requests ----
  Future<void> addRequest(
    String uid, {
    required MediaFormat format,
    required String title,
    int? year,
    String? sourceLink,
  }) =>
      _requests.add({
        'uid': uid,
        'format': format.id,
        'title': title,
        'year': year,
        'sourceLink': sourceLink,
        'status': 'pending',
        'createdAt': Timestamp.now(),
      });

  Stream<List<TitleRequest>> myRequests(String uid) => _requests
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map((s) {
        final list = s.docs.map((d) => TitleRequest.fromMap(d.id, d.data())).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  // ---- data rights ----
  /// Everything the app stores about the user, as JSON text.
  Future<String> exportJson(String uid) async {
    final profile = await _user(uid).get();
    final entries = await _entries(uid).get();
    final collections = await _collections(uid).get();
    final requests = await _requests.where('uid', isEqualTo: uid).get();
    final data = {
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': profile.data(),
      'entries': entries.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      'collections': collections.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      'requests': requests.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(_jsonSafe(data));
  }

  dynamic _jsonSafe(dynamic v) {
    if (v is Timestamp) return v.toDate().toIso8601String();
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), _jsonSafe(val)));
    if (v is Iterable) return v.map(_jsonSafe).toList();
    return v;
  }

  /// Deletes every document that belongs to the user (call before deleting the account).
  Future<void> deleteAllUserData(String uid) async {
    Future<void> wipe(Query<Map<String, dynamic>> q) async {
      while (true) {
        final snap = await q.limit(400).get();
        if (snap.docs.isEmpty) return;
        final batch = _db.batch();
        for (final d in snap.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }

    await wipe(_entries(uid));
    await wipe(_collections(uid));
    await wipe(_requests.where('uid', isEqualTo: uid));
    await _user(uid).delete();
  }
}
