import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/app_theme.dart';

/// The Privacy Policy or the Terms of Use, in plain words.
class LegalScreen extends StatelessWidget {
  final bool privacy;

  const LegalScreen({super.key, required this.privacy});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(privacy ? s.privacyPolicy : s.termsOfUse)),
      body: SelectionArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + MediaQuery.paddingOf(context).bottom),
          children: [
            Text(s.legalUpdated, style: context.text.bodySmall),
            for (final (title, body) in privacy ? s.privacySections : s.termsSections) ...[
              const SizedBox(height: 20),
              Semantics(header: true, child: Text(title, style: context.text.titleMedium)),
              const SizedBox(height: 6),
              Text(body, style: context.text.bodyLarge?.copyWith(color: context.palette.secondaryText, height: 1.4)),
            ],
          ],
        ),
      ),
    );
  }
}
