import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthService();
  bool _loading = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() { _loading = true; _error = null; });
    try {
      await _auth.signInWithGoogle();
    } catch (e) {
      setState(() { _error = 'Sign-in failed. Please try again.'; });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Text(
                  'Two\nTruths.',
                  style: GoogleFonts.fraunces(
                    fontSize: 48,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'A quiet, private notebook for two people. Log a small grievance or something you appreciated each day. Only patterns surface — never the raw entries.',
                  style: GoogleFonts.inter(
                      fontSize: 15, color: kInkSoft, height: 1.55),
                ),
                const SizedBox(height: 12),
                // Encryption badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: kMistDim,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kLine),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lock_rounded, size: 14, color: kGood),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'End-to-end encrypted — even we can\'t read your entries',
                          style: GoogleFonts.inter(fontSize: 11.5, color: kInkSoft),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (_error != null) ...[
                  Text(_error!,
                      style: GoogleFonts.inter(fontSize: 12.5, color: kDanger)),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _signIn,
                    icon: _loading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: kPaper),
                          )
                        : const Icon(Icons.login_rounded, size: 20, color: kPaper),
                    label: Text(
                      _loading ? 'Signing in…' : 'Continue with Google',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kInk,
                      foregroundColor: kPaper,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your entries are encrypted on your device before being stored. We use Google only to identify you.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                      fontSize: 11.5, color: kInkSoft, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      );
}
