import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../models/entry.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/identity_service.dart';
import '../widgets/app_theme.dart';

class HistoryTab extends StatefulWidget {
  final Identity identity;
  final VoidCallback onSwitchSpace;
  const HistoryTab({super.key, required this.identity, required this.onSwitchSpace});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  final _fs = FirestoreService();
  final _auth = AuthService();
  final _ids = IdentityService();
  Map<String, List<Entry>>? _byWeek;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _fs.allEntriesByWeek(widget.identity.spaceCode);
    final currentWeek = getWeekId(DateTime.now());
    data.remove(currentWeek);
    if (mounted) setState(() { _byWeek = data; _loading = false; });
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Sign out?', style: GoogleFonts.fraunces()),
        content: Text(
          'You will need to sign in again with Google. Your space and data will still be there.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sign out',
                  style: TextStyle(color: kDanger))),
        ],
      ),
    );
    if (confirm == true) {
      await _ids.clear();
      await _auth.signOut();
    }
  }

  Future<void> _switchSpace() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Switch space?', style: GoogleFonts.fraunces()),
        content: Text(
          'You can rejoin this space later using the code below.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Switch')),
        ],
      ),
    );
    if (confirm == true) widget.onSwitchSpace();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Past weeks',
              style: GoogleFonts.fraunces(
                  fontSize: 24, fontWeight: FontWeight.w500)),
          const SizedBox(height: 20),

          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_byWeek == null || _byWeek!.isEmpty)
            Text(
              'No past weeks yet. Once a week wraps, its forecast will appear here — patterns only, never the raw entries.',
              style:
                  GoogleFonts.inter(fontSize: 13.5, color: kInkSoft, height: 1.6),
              textAlign: TextAlign.center,
            )
          else ...[
            ...(_byWeek!.entries.toList()
                  ..sort((a, b) => b.key.compareTo(a.key)))
                .map((entry) =>
                    _WeekCard(weekId: entry.key, entries: entry.value)),
          ],

          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 20),

          // Encryption notice
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kMistDim,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kLine),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lock_rounded, size: 16, color: kGood),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All entries are encrypted on your device before being stored. Category labels and notes are never readable in the database — only you and your partner can decrypt them.',
                    style: GoogleFonts.inter(
                        fontSize: 11.5, color: kInkSoft, height: 1.5),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Space code
          const SectionLabel('Your space code'),
          SpaceCodeBox(widget.identity.spaceCode),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Copy code to share',
            onTap: () async {
              await Clipboard.setData(
                  ClipboardData(text: widget.identity.spaceCode));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Code copied'),
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
          ),

          const SizedBox(height: 24),

          // Switch space
          TextButton(
            onPressed: _switchSpace,
            child: Text(
              'Switch to a different space',
              style: GoogleFonts.inter(
                  fontSize: 12,
                  color: kInkSoft,
                  decoration: TextDecoration.underline),
            ),
          ),

          // Sign out
          TextButton(
            onPressed: _signOut,
            child: Text(
              'Sign out',
              style: GoogleFonts.inter(
                  fontSize: 12,
                  color: kDanger,
                  decoration: TextDecoration.underline),
            ),
          ),

          const SizedBox(height: 20),
        ]),
      );
}

class _WeekCard extends StatelessWidget {
  final String weekId;
  final List<Entry> entries;
  const _WeekCard({required this.weekId, required this.entries});

  @override
  Widget build(BuildContext context) {
    final patterns = aggregateWeek(entries);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: kLine),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(formatWeekRange(weekId),
                style: GoogleFonts.fraunces(fontSize: 15)),
            Text(weekId,
                style:
                    GoogleFonts.ibmPlexMono(fontSize: 10, color: kInkSoft)),
          ],
        ),
        const SizedBox(height: 10),
        if (patterns.isEmpty)
          Text('No clear pattern that week',
              style: GoogleFonts.inter(fontSize: 12, color: kInkSoft))
        else
          Wrap(
            spacing: 8,
            children:
                patterns.map((p) => weatherIcon(p.grievRatio, size: 26)).toList(),
          ),
      ]),
    );
  }
}
