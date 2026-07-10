import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/entry.dart';
import 'encryption_service.dart';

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
    );
  }

  Future<void> createSpace(String spaceCode, SpaceConfig config) async {
    final enc = EncryptionService(spaceCode);
    await _db.collection('spaces').doc(spaceCode).set({
      'spaceName': enc.encryptField(config.spaceName),
      'nameA': enc.encryptField(config.nameA),
      'nameB': enc.encryptField(config.nameB),
      'createdAt': FieldValue.serverTimestamp(),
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
