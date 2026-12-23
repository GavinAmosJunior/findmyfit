import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// A tip where it applies, the way Apple prefers to teach: in place, once,
/// and easy to close.
class TipCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String closeLabel;
  final VoidCallback onClose;

  const TipCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.closeLabel,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : context.colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                const SizedBox(height: 2),
                Text(body, style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText)),
              ],
            ),
          ),
          IconButton(
            tooltip: closeLabel,
            onPressed: onClose,
            icon: Icon(AppIcons.close, size: 18, color: context.palette.secondaryText),
          ),
        ],
      ),
    );
  }
}
