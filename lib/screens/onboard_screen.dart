import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../models/entry.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/identity_service.dart';
import '../widgets/app_theme.dart';

enum OnboardStep { start, create, created, join, joinRole }

class OnboardScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardScreen({super.key, required this.onDone});

  @override
  State<OnboardScreen> createState() => _OnboardScreenState();
}

class _OnboardScreenState extends State<OnboardScreen> {
  final _fs = FirestoreService();
  final _ids = IdentityService();
  final _auth = AuthService();

  OnboardStep _step = OnboardStep.start;
  bool _loading = false;
  String? _error;

  // Create
  final _spaceCtrl = TextEditingController();
  final _youCtrl = TextEditingController();
  final _themCtrl = TextEditingController();

  // Created
  String _createdCode = '';
  String _createdPartnerName = '';

  // Join
  final _codeCtrl = TextEditingController();
  SpaceConfig? _joinConfig;
  String _joinCode = '';

  Future<void> _createSpace() async {
    if (_youCtrl.text.trim().isEmpty || _themCtrl.text.trim().isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      final cfg = SpaceConfig(
        spaceName: _spaceCtrl.text.trim().isEmpty ? 'Two Truths' : _spaceCtrl.text.trim(),
        nameA: _youCtrl.text.trim(),
        nameB: _themCtrl.text.trim(),
      );
      final uid = _auth.currentUser!.uid;
      // Space codes are random; collisions should be exceedingly rare, but
      // retry with a fresh code rather than ever overwriting someone else's
      // space.
      var code = genSpaceCode();
      for (var attempt = 0; ; attempt++) {
        try {
          await _fs.createSpace(code, cfg, uid);
          break;
        } on SpaceCodeCollisionException {
          if (attempt >= 4) rethrow;
          code = genSpaceCode();
        }
      }
      await _ids.save(Identity(spaceCode: code, role: 'A', name: cfg.nameA));
      setState(() {
        _createdCode = code;
        _createdPartnerName = cfg.nameB;
        _step = OnboardStep.created;
      });
    } catch (e) {
      setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _findSpace() async {
    final raw = _codeCtrl.text.trim().toUpperCase();
    if (raw.isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      final cfg = await _fs.getConfig(raw);
      if (cfg == null) {
        setState(() => _error = "Can't find a space with that code. Double-check it.");
      } else {
        setState(() { _joinConfig = cfg; _joinCode = raw; _step = OnboardStep.joinRole; });
      }
    } catch (e) {
      setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickRole(String role) async {
    final cfg = _joinConfig!;
    final name = role == 'A' ? cfg.nameA : cfg.nameB;
    setState(() { _loading = true; _error = null; });
    try {
      final uid = _auth.currentUser!.uid;
      await _fs.claimRole(_joinCode, role, uid);
      await _ids.save(Identity(spaceCode: _joinCode, role: role, name: name));
      widget.onDone();
    } on RoleTakenException {
      setState(() {
        _error = '$name has already been claimed on another device. '
            'Pick the other name, or double-check the code with your partner.';
      });
    } catch (e) {
      setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
            child: _buildStep(),
          ),
        ),
      );

  Widget _buildStep() {
    switch (_step) {
      case OnboardStep.start:
        return _buildStart();
      case OnboardStep.create:
        return _buildCreate();
      case OnboardStep.created:
        return _buildCreated();
      case OnboardStep.join:
        return _buildJoin();
      case OnboardStep.joinRole:
        return _buildJoinRole();
    }
  }

  Widget _buildStart() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Two Truths.', style: GoogleFonts.fraunces(fontSize: 32, fontWeight: FontWeight.w600, color: kInk)),
          const SizedBox(height: 8),
          Text(
            'A quiet notebook for two. Log what bothered you or what you appreciated — only patterns show up, never the raw entries.',
            style: GoogleFonts.inter(fontSize: 14, color: kInkSoft, height: 1.55),
          ),
          const SizedBox(height: 32),
          _ChoiceCard(
            title: 'Start a space',
            subtitle: "You're the first one here. You'll get a private code to share with the other person.",
            onTap: () => setState(() => _step = OnboardStep.create),
          ),
          const SizedBox(height: 12),
          _ChoiceCard(
            title: 'Join a space',
            subtitle: 'Someone already started one and sent you a code.',
            onTap: () => setState(() => _step = OnboardStep.join),
          ),
        ],
      );

  Widget _buildCreate() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() { _step = OnboardStep.start; _error = null; }),
            child: Text('← Back', style: GoogleFonts.inter(fontSize: 12, color: kInkSoft, decoration: TextDecoration.underline)),
          ),
          const SizedBox(height: 20),
          Text('Start your space', style: GoogleFonts.fraunces(fontSize: 26, fontWeight: FontWeight.w600, color: kInk)),
          const SizedBox(height: 8),
          Text(
            "Just the two of you. We'll generate a private code so your partner can join.",
            style: GoogleFonts.inter(fontSize: 13.5, color: kInkSoft, height: 1.5),
          ),
          const SizedBox(height: 26),
          TextField(controller: _spaceCtrl, decoration: const InputDecoration(labelText: 'Space name (optional)', hintText: 'e.g. Our place')),
          const SizedBox(height: 14),
          TextField(controller: _youCtrl, decoration: const InputDecoration(labelText: 'Your name', hintText: 'e.g. Priya')),
          const SizedBox(height: 14),
          TextField(controller: _themCtrl, decoration: const InputDecoration(labelText: 'Their name', hintText: 'e.g. Arjun')),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: GoogleFonts.inter(fontSize: 12.5, color: kDanger)),
          ],
          const SizedBox(height: 24),
          PrimaryButton(label: 'Create our space', onTap: _createSpace, loading: _loading),
        ],
      );

  Widget _buildCreated() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("You're in.", style: GoogleFonts.fraunces(fontSize: 26, fontWeight: FontWeight.w600, color: kInk)),
          const SizedBox(height: 8),
          Text(
            "Send this code to $_createdPartnerName — it's the only way into this space.",
            style: GoogleFonts.inter(fontSize: 13.5, color: kInkSoft, height: 1.5),
          ),
          const SizedBox(height: 24),
          SpaceCodeBox(_createdCode),
          const SizedBox(height: 12),
          GhostButton(
            label: 'Copy code',
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: _createdCode));
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Code copied'), duration: Duration(seconds: 2)),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          PrimaryButton(label: 'Continue', onTap: widget.onDone),
        ],
      );

  Widget _buildJoin() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() { _step = OnboardStep.start; _error = null; }),
            child: Text('← Back', style: GoogleFonts.inter(fontSize: 12, color: kInkSoft, decoration: TextDecoration.underline)),
          ),
          const SizedBox(height: 20),
          Text('Join a space', style: GoogleFonts.fraunces(fontSize: 26, fontWeight: FontWeight.w600, color: kInk)),
          const SizedBox(height: 8),
          Text('Enter the code the other person sent you.', style: GoogleFonts.inter(fontSize: 13.5, color: kInkSoft)),
          const SizedBox(height: 24),
          TextField(
            controller: _codeCtrl,
            textCapitalization: TextCapitalization.characters,
            style: GoogleFonts.ibmPlexMono(fontSize: 20, letterSpacing: 0.08),
            decoration: const InputDecoration(labelText: 'Space code', hintText: 'e.g. 7K2-MQ9'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: GoogleFonts.inter(fontSize: 12.5, color: kDanger)),
          ],
          const SizedBox(height: 24),
          PrimaryButton(label: 'Find space', onTap: _findSpace, loading: _loading),
        ],
      );

  Widget _buildJoinRole() {
    final cfg = _joinConfig!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() { _step = OnboardStep.join; _error = null; }),
          child: Text('← Back', style: GoogleFonts.inter(fontSize: 12, color: kInkSoft, decoration: TextDecoration.underline)),
        ),
        const SizedBox(height: 20),
        Text(cfg.spaceName, style: GoogleFonts.fraunces(fontSize: 26, fontWeight: FontWeight.w600, color: kInk)),
        const SizedBox(height: 8),
        Text('Which one are you?', style: GoogleFonts.inter(fontSize: 14, color: kInkSoft)),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: _RoleCard(
            name: cfg.nameA,
            taken: _isTakenByOther(cfg.claimedByA),
            onTap: _loading ? null : () => _pickRole('A'),
          )),
          const SizedBox(width: 12),
          Expanded(child: _RoleCard(
            name: cfg.nameB,
            taken: _isTakenByOther(cfg.claimedByB),
            onTap: _loading ? null : () => _pickRole('B'),
          )),
        ]),
        const SizedBox(height: 16),
        if (_error != null) ...[
          Text(_error!, style: GoogleFonts.inter(fontSize: 12.5, color: kDanger, height: 1.4)),
          const SizedBox(height: 10),
        ],
        Text(
          'Not ${cfg.nameA} or ${cfg.nameB}? Double-check the code with whoever sent it.',
          style: GoogleFonts.inter(fontSize: 11.5, color: kInkSoft, height: 1.4),
        ),
      ],
    );
  }

  // A role is "taken" from this device's perspective if someone else's
  // account already claimed it — not if it's this account re-claiming its
  // own role (e.g. reinstalling and rejoining).
  bool _isTakenByOther(String? claimedBy) =>
      claimedBy != null && claimedBy != _auth.currentUser?.uid;
}

class _ChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ChoiceCard({required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: kPaper,
            border: Border.all(color: kLine),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.fraunces(fontSize: 17, color: kInk)),
            const SizedBox(height: 4),
            Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: kInkSoft, height: 1.4)),
          ]),
        ),
      );
}

class _RoleCard extends StatelessWidget {
  final String name;
  final bool taken;
  final VoidCallback? onTap;
  const _RoleCard({required this.name, required this.taken, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: taken ? null : onTap,
        child: Opacity(
          opacity: taken ? 0.45 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 22),
            decoration: BoxDecoration(
              border: Border.all(color: kLine, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(name, style: GoogleFonts.fraunces(fontSize: 18, color: kInk)),
                if (taken) ...[
                  const SizedBox(height: 4),
                  Text('Already claimed', style: GoogleFonts.inter(fontSize: 11, color: kInkSoft)),
                ],
              ]),
            ),
          ),
        ),
      );
}
