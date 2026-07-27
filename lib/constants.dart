import 'dart:math';
import 'package:flutter/material.dart';

// ── Colours ──────────────────────────────────────────────────────────────────
const kInk = Color(0xFF23291F);
const kInkSoft = Color(0xFF4B5142);
const kMist = Color(0xFFE4E7DE);
const kMistDim = Color(0xFFD7DBCC);
const kPaper = Color(0xFFF4F5EF);
const kSun = Color(0xFFE3A857);
const kSunSoft = Color(0xFFF3DCAE);
const kStorm = Color(0xFF48577A);
const kStormSoft = Color(0xFFC7CEDD);
const kLine = Color(0xFFC9CDBE);
const kGood = Color(0xFF6E8C6E);
const kDanger = Color(0xFFA6483C);

// ── Categories ────────────────────────────────────────────────────────────────
class Category {
  final String id;
  final String label;
  const Category(this.id, this.label);
}

const kCategories = [
  Category('comm', 'Communication'),
  Category('chores', 'Chores & tasks'),
  Category('time', 'Time together'),
  Category('money', 'Money'),
  Category('tone', 'Respect & tone'),
  Category('follow', 'Plans & follow-through'),
  Category('space', 'Space & boundaries'),
  Category('affection', 'Affection'),
];

String catLabel(String id) =>
    kCategories.firstWhere((c) => c.id == id, orElse: () => Category(id, id)).label;

// ── Talk templates ─────────────────────────────────────────────────────────
const kGrievTemplates = {
  'comm': "Communication came up a few times this week. Worth a quick check-in — is there a moment lately where something didn't get said, or landed wrong?",
  'chores': "Chores & tasks surfaced more than once. Could be worth revisiting who's doing what — not to assign blame, just to rebalance.",
  'time': "Time together came up. Worth asking: does the week feel like it has enough room for each other?",
  'money': "Money surfaced as a theme. A short, low-pressure conversation about expectations might help before it becomes a bigger thing.",
  'tone': "Respect & tone came up more than once — worth a gentle check on how things are being said in the harder moments.",
  'follow': "Plans & follow-through surfaced. Might help to talk through what following through looks like for each of you.",
  'space': "Space & boundaries came up. Worth checking in on whether everyone's getting the room they need.",
  'affection': "Affection came up this week. Worth naming what's been feeling good, and what's been missing.",
};

const kApprTemplates = {
  'comm': "Communication has been a bright spot — whatever's working there, keep it going.",
  'chores': "Chores & tasks have felt good lately. Worth saying thank you for that out loud.",
  'time': "Time together has felt good this week. Notice what made that happen, and try to repeat it.",
  'money': "Money matters have felt steady — a good moment to acknowledge that.",
  'tone': "Tone has felt good between you — a small thing worth naming.",
  'follow': "Follow-through has felt solid. That kind of reliability is easy to take for granted — don't.",
  'space': "Space & boundaries have felt respected. Good to know that's landing.",
  'affection': "Affection has been a bright spot this week. Worth saying so.",
};

// ── Week helpers ──────────────────────────────────────────────────────────────
// Week numbering is anchored the same way formatWeekRange() reconstructs a
// Monday from a week number below (firstDayOfYear.weekday offset baked into
// the count) — the two must stay consistent, or a week's entries get queried
// under the wrong date range.
String getWeekId(DateTime d) {
  final date = DateTime.utc(d.year, d.month, d.day);
  final firstDayOfYear = DateTime.utc(date.year, 1, 1);
  final weekNum =
      ((date.difference(firstDayOfYear).inDays + firstDayOfYear.weekday - 1) / 7)
          .floor() + 1;
  return '${date.year}-W${weekNum.toString().padLeft(2, '0')}';
}

String todayStr() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String formatWeekRange(String weekId) {
  final parts = weekId.split('-W');
  final year = int.parse(parts[0]);
  final week = int.parse(parts[1]);
  final firstDayOfYear = DateTime.utc(year, 1, 1);
  final daysToAdd = (week - 1) * 7 - (firstDayOfYear.weekday - 1);
  final monday = firstDayOfYear.add(Duration(days: daysToAdd));
  final sunday = monday.add(const Duration(days: 6));
  final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return '${months[monday.month - 1]} ${monday.day} – ${months[sunday.month - 1]} ${sunday.day}';
}

// ── Space code generator ───────────────────────────────────────────────────
// This code is the sole access credential for a space, so it must come from
// a cryptographically secure source — not a timestamp-derived value.
String genSpaceCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rand = Random.secure();
  final code =
      List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  return '${code.substring(0, 3)}-${code.substring(3)}';
}
