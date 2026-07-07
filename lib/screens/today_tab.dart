import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../models/entry.dart';
import '../services/firestore_service.dart';
import '../services/identity_service.dart';
import '../widgets/app_theme.dart';

class TodayTab extends StatefulWidget {
  final Identity identity;
  const TodayTab({super.key, required this.identity});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  final _fs = FirestoreService();
  String? _type;
  String? _cat;
  final _noteCtrl = TextEditingController();
  bool _saving = false;
  int _todayCount = 0;

  @override
  void initState() {
    super.initState();
    _loadTodayCount();
  }

  Future<void> _loadTodayCount() async {
    final weekId = getWeekId(DateTime.now());
    _fs.weekEntriesStream(widget.identity.spaceCode, weekId).listen((entries) {
      if (mounted) {
        setState(() {
          _todayCount = entries
              .where((e) => e.date == todayStr() && e.person == widget.identity.role)
              .length;
        });
      }
    });
  }

  Future<void> _save() async {
    if (_type == null || _cat == null) return;
    setState(() => _saving = true);
    try {
      await _fs.addEntry(
        widget.identity.spaceCode,
        Entry(
          id: '',
          type: _type!,
          cat: _cat!,
          note: _noteCtrl.text.trim(),
          person: widget.identity.role,
          date: todayStr(),
          ts: DateTime.now(),
        ),
      );
      setState(() { _type = null; _cat = null; });
      _noteCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logged quietly.', style: GoogleFonts.inter()),
            behavior: SnackBarBehavior.floating,
            backgroundColor: kInk,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hi, ${widget.identity.name}.', style: GoogleFonts.fraunces(fontSize: 26, fontWeight: FontWeight.w500, color: kInk)),
          const SizedBox(height: 4),
          Text('A small thing from today.', style: GoogleFonts.inter(fontSize: 13.5, color: kInkSoft)),
          const SizedBox(height: 22),

          // Type pick
          Row(children: [
            Expanded(child: _TypeCard(
              label: 'Appreciated',
              sub: 'Something good',
              icon: Icons.wb_sunny_rounded,
              iconColor: kSun,
              selected: _type == 'appr',
              selectedBg: const Color(0xFFFCF3E1),
              selectedBorder: kSun,
              onTap: () => setState(() => _type = 'appr'),
            )),
            const SizedBox(width: 10),
            Expanded(child: _TypeCard(
              label: 'Grievance',
              sub: 'Something that bugged you',
              icon: Icons.cloud_rounded,
              iconColor: kStorm,
              selected: _type == 'griev',
              selectedBg: const Color(0xFFEDF0F6),
              selectedBorder: kStorm,
              onTap: () => setState(() => _type = 'griev'),
            )),
          ]),
          const SizedBox(height: 18),

          // Category grid
          const SectionLabel('What area?'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 3.2,
            children: kCategories.map((c) => _CatChip(
              label: c.label,
              selected: _cat == c.id,
              onTap: () => setState(() => _cat = c.id),
            )).toList(),
          ),
          const SizedBox(height: 18),

          // Note
          TextField(
            controller: _noteCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Optional note, just for you…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'This note is private — never shown to anyone, not even in the weekly summary.',
            style: GoogleFonts.inter(fontSize: 11.5, color: kInkSoft, height: 1.4),
          ),
          const SizedBox(height: 20),

          PrimaryButton(
            label: 'Log it quietly',
            onTap: (_type != null && _cat != null) ? _save : null,
            loading: _saving,
          ),
          const SizedBox(height: 20),

          // Today tally
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: kLine, style: BorderStyle.solid),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Logged today', style: GoogleFonts.inter(fontSize: 13, color: kInkSoft)),
                Text('$_todayCount',
                    style: GoogleFonts.ibmPlexMono(fontSize: 22, fontWeight: FontWeight.w500, color: kInk)),
              ],
            ),
          ),
        ]),
      );
}

class _TypeCard extends StatelessWidget {
  final String label;
  final String sub;
  final IconData icon;
  final Color iconColor;
  final bool selected;
  final Color selectedBg;
  final Color selectedBorder;
  final VoidCallback onTap;

  const _TypeCard({
    required this.label, required this.sub, required this.icon,
    required this.iconColor, required this.selected,
    required this.selectedBg, required this.selectedBorder, required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? selectedBg : kPaper,
            border: Border.all(color: selected ? selectedBorder : kLine, width: selected ? 1.5 : 1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: iconColor, size: 26),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.fraunces(fontSize: 15)),
            Text(sub, style: GoogleFonts.inter(fontSize: 11, color: kInkSoft)),
          ]),
        ),
      );
}

class _CatChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CatChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? kMistDim : kPaper,
            border: Border.all(color: selected ? kInk : kLine, width: selected ? 1.5 : 1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              color: kInk,
            ),
          ),
        ),
      );
}
