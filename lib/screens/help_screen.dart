import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/grouped_section.dart';
import 'feedback_screen.dart';

/// Common questions, with a search, and a way to reach us.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final q = _search.text.trim().toLowerCase();
    final found = [
      for (final (question, answer) in s.helpTopics)
        if ('$question $answer'.toLowerCase().contains(q)) (question, answer),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(s.help)),
      body: ListView(
        padding: EdgeInsets.only(top: 8, bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(hintText: s.searchHelp, prefixIcon: const Icon(AppIcons.search)),
            ),
          ),
          if (found.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(34, 0, 34, 28),
              child: Text(
                s.helpNoMatch,
                style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText),
              ),
            )
          else
            GroupedSection(
              header: s.commonQuestions,
              children: [
                for (final (question, answer) in found)
                  ExpansionTile(
                    key: ValueKey(question),
                    // The section already draws the lines between rows.
                    shape: const Border(),
                    collapsedShape: const Border(),
                    iconColor: context.palette.secondaryText,
                    collapsedIconColor: context.palette.secondaryText,
                    title: Text(question),
                    childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        answer,
                        style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText, height: 1.4),
                      ),
                    ],
                  ),
              ],
            ),
          GroupedSection(
            header: s.stillStuck,
            children: [
              ListTile(
                leading: const Icon(AppIcons.chat),
                title: Text(s.sendFeedback),
                trailing: Icon(AppIcons.chevron, size: 14, color: context.palette.tertiaryText),
                onTap: () => FeedbackScreen.open(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
