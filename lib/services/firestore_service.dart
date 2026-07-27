import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/entry.dart';
import 'encryption_service.dart';

// Thrown when a generated space code already belongs to another space —
// the caller should generate a new code and retry rather than overwrite it.
class SpaceCodeCollisionException implements Exception {}

// Thrown when trying to claim a role (A or B) that's already permanently
// bound to a different Firebase account.
class RoleTakenException implements Exception {}

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ── Space config ─────────────────────────────────────────────────────────

  Future<SpaceConfig?> getConfig(String spaceCode) async {
    final doc = await _db.collection('spaces').doc(spaceCode).get();
    if (!doc.exists || doc.data() == null) return null;
    // Config fields (names) are encrypted with the space code as key
    final enc = EncryptionService(spaceCode);
    final d = doc.data()!;
    return SpaceConfig(
      spaceName: enc.decryptField(d['spaceName'] ?? ''),
      nameA: enc.decryptField(d['nameA'] ?? ''),
      nameB: enc.decryptField(d['nameB'] ?? ''),
      // Not encrypted — these are Firebase UIDs, not personal content, and
      // the security rules need to read them in plain text to enforce
      // one-time role claims.
      claimedByA: d['claimedByA'],
      claimedByB: d['claimedByB'],
    );
  }

  Future<void> createSpace(String spaceCode, SpaceConfig config, String creatorUid) async {
    final ref = _db.collection('spaces').doc(spaceCode);
    // Belt-and-suspenders check before writing — the Firestore rules also
    // reject this as an update once the doc exists, but checking here lets
    // the caller retry with a fresh code instead of surfacing a raw
    // permission-denied error.
    final existing = await ref.get();
    if (existing.exists) throw SpaceCodeCollisionException();

    final enc = EncryptionService(spaceCode);
    await ref.set({
      'spaceName': enc.encryptField(config.spaceName),
      'nameA': enc.encryptField(config.nameA),
      'nameB': enc.encryptField(config.nameB),
      'createdAt': FieldValue.serverTimestamp(),
      // The creator is bound to role A immediately, so nobody else can ever
      // claim it. Role B stays open until the partner joins.
      'claimedByA': creatorUid,
      'claimedByB': null,
    });
  }

  // Permanently binds [role] to [uid] on this space. A no-op if [uid]
  // already holds that role (safe to call again on re-launch); throws
  // RoleTakenException if the role is already bound to someone else.
  Future<void> claimRole(String spaceCode, String role, String uid) async {
    final ref = _db.collection('spaces').doc(spaceCode);
    final field = role == 'A' ? 'claimedByA' : 'claimedByB';
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Space not found');
      final current = snap.data()?[field];
      if (current == uid) return; // already yours
      if (current != null) throw RoleTakenException();
      tx.update(ref, {field: uid});
    });
  }

  // ── Entries ───────────────────────────────────────────────────────────────

  Future<void> addEntry(String spaceCode, Entry entry) async {
    final enc = EncryptionService(spaceCode);
    await _db
        .collection('spaces')
        .doc(spaceCode)
        .collection('entries')
        .add({
      // type and person are NOT encrypted — needed for Firestore queries
      // and they carry no personal information (just 'appr'/'griev' and 'A'/'B')
      'type': entry.type,
      'person': entry.person,
      'date': entry.date,
      'ts': Timestamp.fromDate(entry.ts),
      // cat and note ARE encrypted — these reveal what the entry is about
      'cat': enc.encryptField(entry.cat),
      'note': enc.encryptField(entry.note),
    });
  }

  // Decrypt entries coming back from Firestore
  Entry _decryptEntry(DocumentSnapshot doc, EncryptionService enc) {
    final d = doc.data() as Map<String, dynamic>;
    return Entry(
      id: doc.id,
      type: d['type'] ?? '',
      cat: enc.decryptField(d['cat'] ?? ''),
      note: enc.decryptField(d['note'] ?? ''),
      person: d['person'] ?? '',
      date: d['date'] ?? '',
      ts: (d['ts'] as Timestamp).toDate(),
    );
  }

  // Real-time count of one person's entries for a single day. Cheaper than
  // streaming the whole week just to count today's entries, and needs no
  // decryption since 'date'/'person' are stored in plain text.
  Stream<int> todayCountStream(String spaceCode, String date, String person) {
    return _db
        .collection('spaces')
        .doc(spaceCode)
        .collection('entries')
        .where('date', isEqualTo: date)
        .where('person', isEqualTo: person)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  // Real-time stream of this week's entries
  Stream<List<Entry>> weekEntriesStream(String spaceCode, String weekId) {
    final enc = EncryptionService(spaceCode);
    final parts = weekId.split('-W');
    final year = int.parse(parts[0]);
    final week = int.parse(parts[1]);
    final firstDayOfYear = DateTime.utc(year, 1, 1);
    final daysToAdd = (week - 1) * 7 - (firstDayOfYear.weekday - 1);
    final monday = firstDayOfYear.add(Duration(days: daysToAdd));
    final sunday = monday.add(const Duration(days: 6));

    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    return _db
        .collection('spaces')
        .doc(spaceCode)
        .collection('entries')
        .where('date', isGreaterThanOrEqualTo: fmt(monday))
        .where('date', isLessThanOrEqualTo: fmt(sunday))
        .orderBy('date')
        .snapshots()
        .map((snap) => snap.docs.map((doc) => _decryptEntry(doc, enc)).toList());
  }

  // Past weeks: fetch all entries, group by weekId
  Future<Map<String, List<Entry>>> allEntriesByWeek(String spaceCode) async {
    final enc = EncryptionService(spaceCode);
    final snap = await _db
        .collection('spaces')
        .doc(spaceCode)
        .collection('entries')
        .orderBy('ts', descending: true)
        .get();
    final all = snap.docs.map((doc) => _decryptEntry(doc, enc)).toList();
    final byWeek = <String, List<Entry>>{};
    for (final e in all) {
      final parts = e.date.split('-');
      final d = DateTime(
          int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      final wid = _getWeekId(d);
      byWeek[wid] ??= [];
      byWeek[wid]!.add(e);
    }
    return byWeek;
  }

  String _getWeekId(DateTime d) {
    final date = DateTime.utc(d.year, d.month, d.day);
    final firstDayOfYear = DateTime.utc(date.year, 1, 1);
    final weekNum =
        ((date.difference(firstDayOfYear).inDays + firstDayOfYear.weekday - 1) /
                7)
            .floor() +
            1;
    return '${date.year}-W${weekNum.toString().padLeft(2, '0')}';
  }
}
