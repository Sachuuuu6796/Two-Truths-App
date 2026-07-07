import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/entry.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ── Space config ─────────────────────────────────────────────────────────

  Future<SpaceConfig?> getConfig(String spaceCode) async {
    final doc = await _db.collection('spaces').doc(spaceCode).get();
    if (!doc.exists || doc.data() == null) return null;
    return SpaceConfig.fromMap(doc.data()!);
  }

  Future<void> createSpace(String spaceCode, SpaceConfig config) async {
    await _db.collection('spaces').doc(spaceCode).set(config.toMap());
  }

  // ── Entries ───────────────────────────────────────────────────────────────

  Future<void> addEntry(String spaceCode, Entry entry) async {
    await _db
        .collection('spaces')
        .doc(spaceCode)
        .collection('entries')
        .add(entry.toMap());
  }

  // Real-time stream of this week's entries
  Stream<List<Entry>> weekEntriesStream(String spaceCode, String weekId) {
    // We filter by date range: Mon–Sun of weekId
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
        .map((snap) => snap.docs.map(Entry.fromFirestore).toList());
  }

  // Past weeks: fetch all entries, group by weekId
  Future<Map<String, List<Entry>>> allEntriesByWeek(String spaceCode) async {
    final snap = await _db
        .collection('spaces')
        .doc(spaceCode)
        .collection('entries')
        .orderBy('ts', descending: true)
        .get();
    final all = snap.docs.map(Entry.fromFirestore).toList();
    final byWeek = <String, List<Entry>>{};
    for (final e in all) {
      // Parse date string back to DateTime to get weekId
      final parts = e.date.split('-');
      final d = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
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
        ((date.difference(firstDayOfYear).inDays + firstDayOfYear.weekday - 1) / 7).floor() + 1;
    return '${date.year}-W${weekNum.toString().padLeft(2, '0')}';
  }
}
