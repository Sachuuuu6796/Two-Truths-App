import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';

ThemeData buildTheme() => ThemeData(
      scaffoldBackgroundColor: kPaper,
      colorScheme: const ColorScheme.light(
        primary: kInk,
        secondary: kStorm,
        surface: kPaper,
        onPrimary: kPaper,
        onSurface: kInk,
      ),
      textTheme: GoogleFonts.interTextTheme().copyWith(
        headlineLarge: GoogleFonts.fraunces(
          fontSize: 32,
          fontWeight: FontWeight.w600,
          color: kInk,
        ),
        headlineMedium: GoogleFonts.fraunces(
          fontSize: 22,
          fontWeight: FontWeight.w500,
          color: kInk,
        ),
        titleMedium: GoogleFonts.fraunces(
          fontSize: 17,
          color: kInk,
        ),
        bodyMedium: GoogleFonts.inter(fontSize: 14, color: kInk),
        bodySmall: GoogleFonts.inter(fontSize: 12, color: kInkSoft),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kPaper,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kStorm, width: 2),
        ),
        labelStyle: GoogleFonts.inter(fontSize: 12, color: kInkSoft),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: kPaper,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.fraunces(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: kInk,
        ),
        iconTheme: const IconThemeData(color: kInk),
      ),
      dividerColor: kLine,
      useMaterial3: true,
    );

// ── Reusable widgets ─────────────────────────────────────────────────────────

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  const PrimaryButton({super.key, required this.label, this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: loading ? null : onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: kInk,
            foregroundColor: kPaper,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: kPaper),
                )
              : Text(label,
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14.5)),
        ),
      );
}

class GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const GhostButton({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: kInk,
            side: const BorderSide(color: kLine),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(label,
              style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14.5)),
        ),
      );
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text.toUpperCase(),
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.06,
            color: kInkSoft,
          ),
        ),
      );
}

class SpaceCodeBox extends StatelessWidget {
  final String code;
  const SpaceCodeBox(this.code, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: kMistDim,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kLine, style: BorderStyle.solid),
        ),
        child: Text(
          code,
          textAlign: TextAlign.center,
          style: GoogleFonts.ibmPlexMono(
            fontSize: 26,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
            color: kInk,
          ),
        ),
      );
}

Widget weatherIcon(double grievRatio, {double size = 28}) {
  if (grievRatio < 0.3) {
    return Icon(Icons.wb_sunny_rounded, color: kSun, size: size);
  } else if (grievRatio > 0.7) {
    return Icon(Icons.thunderstorm_rounded, color: kStorm, size: size);
  } else {
    return Icon(Icons.cloud_rounded, color: kStormSoft, size: size);
  }
}
