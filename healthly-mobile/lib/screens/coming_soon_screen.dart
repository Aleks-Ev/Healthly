import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/strings.dart';
import '../theme.dart';

/// Заглушка для разделов, которые появятся в следующих версиях (документы, графики, чат).
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: AppColors.bgMint, shape: BoxShape.circle),
                child: Icon(icon, color: AppColors.accentGreen, size: 32),
              ),
              const SizedBox(height: 20),
              Text(s.comingSoon, style: AppTheme.serif(30)),
              const SizedBox(height: 10),
              Text(s.comingSoonText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}
