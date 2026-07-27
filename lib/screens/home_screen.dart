import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../models/entry.dart';
import '../services/firestore_service.dart';
import '../services/identity_service.dart';
import 'today_tab.dart';
import 'week_tab.dart';
import 'history_tab.dart';

class HomeScreen extends StatefulWidget {
  final Identity identity;
  final VoidCallback onSwitchSpace;
  const HomeScreen({super.key, required this.identity, required this.onSwitchSpace});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  final _fs = FirestoreService();
  SpaceConfig? _config;

  @override
  void initState() {
    super.initState();
    _fs.getConfig(widget.identity.spaceCode).then((cfg) {
      if (mounted) setState(() => _config = cfg);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('Two Truths',
              style: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w600)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _showInvite,
                style: TextButton.styleFrom(
                  foregroundColor: kStorm,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: Text('Invite / code',
                    style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w500)),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(
                _config != null && _config!.spaceName.isNotEmpty ? 25 : 1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_config != null && _config!.spaceName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(_config!.spaceName,
                        style: GoogleFonts.fraunces(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          color: kInkSoft,
                        )),
                  ),
                const Divider(height: 1, color: kLine),
              ],
            ),
          ),
        ),
        body: IndexedStack(
          index: _tab,
          children: [
            TodayTab(identity: widget.identity),
            WeekTab(identity: widget.identity),
            HistoryTab(
              identity: widget.identity,
              onSwitchSpace: widget.onSwitchSpace,
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: kPaper,
          surfaceTintColor: Colors.transparent,
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.edit_note_rounded), label: 'Today'),
            NavigationDestination(icon: Icon(Icons.wb_cloudy_rounded), label: 'This week'),
            NavigationDestination(icon: Icon(Icons.history_rounded), label: 'Past weeks'),
          ],
        ),
      );

  void _showInvite() => showModalBottomSheet(
        context: context,
        backgroundColor: kPaper,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Invite your partner', style: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text(
              "Send them this code — it's the only way into this space.",
              style: GoogleFonts.inter(fontSize: 13, color: kInkSoft),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: kMistDim,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kLine),
              ),
              child: Text(
                widget.identity.spaceCode,
                textAlign: TextAlign.center,
                style: GoogleFonts.ibmPlexMono(fontSize: 28, fontWeight: FontWeight.w500, letterSpacing: 0.1),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await _copyCode(ctx);
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text('Copy code', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kInk,
                  foregroundColor: kPaper,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ]),
        ),
      );

  Future<void> _copyCode(BuildContext ctx) async {
    await Clipboard.setData(ClipboardData(text: widget.identity.spaceCode));
    if (!ctx.mounted) return;
    Navigator.pop(ctx);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Code copied'), behavior: SnackBarBehavior.floating),
    );
  }
}
