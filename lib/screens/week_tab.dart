import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../models/entry.dart';
import '../services/firestore_service.dart';
import '../services/identity_service.dart';
import '../widgets/app_theme.dart';

class WeekTab extends StatelessWidget {
  final Identity identity;
  const WeekTab({super.key, required this.identity});

  @override
  Widget build(BuildContext context) {
    final weekId = getWeekId(DateTime.now());
    return StreamBuilder<List<Entry>>(
      stream: FirestoreService().weekEntriesStream(identity.spaceCode, weekId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final entries = snap.data ?? [];
        final patterns = aggregateWeek(entries);
        return _WeekContent(weekId: weekId, entries: entries, patterns: patterns);
      },
    );
  }
}

class _WeekContent extends StatelessWidget {
  final String weekId;
  final List<Entry> entries;
  final List<CatPattern> patterns;
  const _WeekContent({required this.weekId, required this.entries, required this.patterns});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('This week', style: GoogleFonts.fraunces(fontSize: 24, fontWeight: FontWeight.w500)),
              Text(formatWeekRange(weekId),
                  style: GoogleFonts.ibmPlexMono(fontSize: 11, color: kInkSoft)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Patterns only — a category needs at least 2 entries before it shows up here.',
            style: GoogleFonts.inter(fontSize: 12.5, color: kInkSoft, height: 1.5),
          ),
          const SizedBox(height: 20),

          if (patterns.isEmpty) ...[
            _EmptyWeek(totalLogged: entries.length),
          ] else ...[
            ...patterns.map((p) => _PatternRow(pattern: p)),
            const SizedBox(height: 24),
            _TalkSection(patterns: patterns),
          ],
        ]),
      );
}

class _EmptyWeek extends StatelessWidget {
  final int totalLogged;
  const _EmptyWeek({required this.totalLogged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          border: Border.all(color: kLine, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          totalLogged == 0
              ? "Nothing logged yet this week. Patterns need at least 2 entries in a category before they show up here."
              : "A few things logged, but no category has enough entries yet. Keep going — it takes at least 2 in the same area before anything surfaces.",
          style: GoogleFonts.inter(fontSize: 13.5, color: kInkSoft, height: 1.6),
          textAlign: TextAlign.center,
        ),
      );
}

class _PatternRow extends StatelessWidget {
  final CatPattern pattern;
  const _PatternRow({required this.pattern});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: kLine),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          weatherIcon(pattern.grievRatio, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(catLabel(pattern.catId), style: GoogleFonts.fraunces(fontSize: 15)),
            Text(pattern.mood, style: GoogleFonts.inter(fontSize: 11, color: kInkSoft)),
          ])),
          Text('${pattern.total}×',
              style: GoogleFonts.ibmPlexMono(fontSize: 12, color: kInkSoft)),
        ]),
      );
}

class _TalkSection extends StatelessWidget {
  final List<CatPattern> patterns;
  const _TalkSection({required this.patterns});

  @override
  Widget build(BuildContext context) {
    final grievCards = patterns.where((p) => p.grievRatio > 0.55).toList();
    final apprCards = patterns.where((p) => p.grievRatio < 0.3).toList();
    if (grievCards.isEmpty && apprCards.isEmpty) return const SizedBox();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionLabel('Patterns to bring up'),
      ...grievCards.map((p) => _TalkCard(
        label: 'Worth a conversation',
        text: kGrievTemplates[p.catId] ?? 'Something around ${catLabel(p.catId)} came up a few times.',
        warm: false,
      )),
      ...apprCards.map((p) => _TalkCard(
        label: 'Worth noticing',
        text: kApprTemplates[p.catId] ?? 'Something around ${catLabel(p.catId)} has felt good.',
        warm: true,
      )),
    ]);
  }
}

class _TalkCard extends StatelessWidget {
  final String label;
  final String text;
  final bool warm;
  const _TalkCard({required this.label, required this.text, required this.warm});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: warm ? const Color(0xFFFCF3E1) : const Color(0xFFEDF0F6),
          border: Border(left: BorderSide(color: warm ? kSun : kStorm, width: 3)),
          borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(),
              style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w600,
                  letterSpacing: 0.04, color: kInkSoft)),
          const SizedBox(height: 5),
          Text(text, style: GoogleFonts.inter(fontSize: 13.5, height: 1.5, color: kInk)),
        ]),
      );
}
