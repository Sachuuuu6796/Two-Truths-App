import 'package:cloud_firestore/cloud_firestore.dart';

class Entry {
  final String id;
  final String type;   // 'appr' | 'griev'
  final String cat;
  final String note;
  final String person; // 'A' | 'B'
  final String date;   // 'YYYY-MM-DD'
  final DateTime ts;

  Entry({
    required this.id,
    required this.type,
    required this.cat,
    required this.note,
    required this.person,
    required this.date,
    required this.ts,
  });

  factory Entry.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Entry(
      id: doc.id,
      type: d['type'] ?? '',
      cat: d['cat'] ?? '',
      note: d['note'] ?? '',
      person: d['person'] ?? '',
      date: d['date'] ?? '',
      ts: (d['ts'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'type': type,
    'cat': cat,
    'note': note,
    'person': person,
    'date': date,
    'ts': Timestamp.fromDate(ts),
  };
}

class SpaceConfig {
  final String spaceName;
  final String nameA;
  final String nameB;
  // Firebase UID of whoever claimed each role — null until claimed.
  // Bound permanently on first claim so the two roles can never collide
  // or be reassigned to someone else.
  final String? claimedByA;
  final String? claimedByB;

  SpaceConfig({
    required this.spaceName,
    required this.nameA,
    required this.nameB,
    this.claimedByA,
    this.claimedByB,
  });

  factory SpaceConfig.fromMap(Map<String, dynamic> d) => SpaceConfig(
    spaceName: d['spaceName'] ?? 'Two Truths',
    nameA: d['nameA'] ?? 'Person A',
    nameB: d['nameB'] ?? 'Person B',
    claimedByA: d['claimedByA'],
    claimedByB: d['claimedByB'],
  );

  Map<String, dynamic> toMap() => {
    'spaceName': spaceName,
    'nameA': nameA,
    'nameB': nameB,
    'createdAt': FieldValue.serverTimestamp(),
  };
}

// Aggregated pattern per category for the weekly view
class CatPattern {
  final String catId;
  final int appr;
  final int griev;

  CatPattern({required this.catId, required this.appr, required this.griev});

  int get total => appr + griev;
  double get grievRatio => total == 0 ? 0 : griev / total;

  bool get isMostlyAppr => grievRatio < 0.3;
  bool get isMostlyGriev => grievRatio > 0.7;
  String get mood => isMostlyAppr
      ? 'Mostly appreciated'
      : isMostlyGriev
          ? 'Recurring grievance'
          : 'Mixed week';
}

List<CatPattern> aggregateWeek(List<Entry> entries) {
  final byCat = <String, Map<String, int>>{};
  for (final e in entries) {
    byCat[e.cat] ??= {'appr': 0, 'griev': 0};
    byCat[e.cat]![e.type == 'appr' ? 'appr' : 'griev'] =
        (byCat[e.cat]![e.type == 'appr' ? 'appr' : 'griev'] ?? 0) + 1;
  }
  return byCat.entries
      .where((e) => (e.value['appr']! + e.value['griev']!) >= 2)
      .map((e) => CatPattern(
            catId: e.key,
            appr: e.value['appr']!,
            griev: e.value['griev']!,
          ))
      .toList();
}
