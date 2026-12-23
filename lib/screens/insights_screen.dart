import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/strings.dart';
import '../models/garment.dart';
import '../services/insights.dart';
import '../state/app_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/empty_state.dart';
import '../widgets/garment_image.dart';
import '../widgets/pressable.dart';
import 'garment_sheet.dart';

/// This month in your closet: what you wear, and what you don't.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final now = DateTime.now();
    final data = Insights.of(AppScope.of(context), now);

    return Scaffold(
      appBar: AppBar(title: BarTitle(s.insights, subtitle: DateFormat.yMMMM(s.localeName).format(now))),
      body: data.isEmpty
          ? EmptyState(icon: AppIcons.insights, title: s.insightsEmptyTitle, body: s.insightsEmptyBody)
          : ListView(
              padding: EdgeInsets.only(top: 12, bottom: 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Stat(data.wears, s.statWorn(data.wears)),
                        const SizedBox(width: 10),
                        _Stat(data.loads, s.statLoads(data.loads)),
                        const SizedBox(width: 10),
                        _Stat(data.missing, s.statMissing),
                      ],
                    ),
                  ),
                ),
                if (data.mostWorn.isNotEmpty) ...[
                  SectionTitle(s.mostWorn),
                  for (final (g, n) in data.mostWorn)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox.square(dimension: 48, child: GarmentImage(garment: g, iconSize: 20)),
                      ),
                      title: Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Text('$n×', semanticsLabel: s.timesWorn(n), style: context.text.titleMedium),
                      onTap: () => GarmentSheet.show(context, g.id),
                    ),
                ],
                if (data.quiet.isNotEmpty) ...[
                  SectionTitle(s.notWornIn(Insights.quietDays)),
                  SizedBox(
                    height: 96,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: data.quiet.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) => _QuietPiece(garment: data.quiet[i]),
                    ),
                  ),
                ],
                if (data.byKind.isNotEmpty) ...[
                  SectionTitle(s.wornByKind),
                  for (final (kind, n) in data.byKind) _Bar(s.categoryLabel(kind), n, data.byKind.first.$2),
                ],
              ],
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int value;
  final String label;

  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) => Expanded(
    child: MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: context.palette.tile, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value', style: context.text.headlineMedium),
            Text(label, style: context.text.bodySmall),
          ],
        ),
      ),
    ),
  );
}

class _QuietPiece extends StatelessWidget {
  final Garment garment;

  const _QuietPiece({required this.garment});

  @override
  Widget build(BuildContext context) => Pressable(
    label: garment.name,
    onTap: () => GarmentSheet.show(context, garment.id),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox.square(dimension: 96, child: GarmentImage(garment: garment, iconSize: 28)),
    ),
  );
}

/// One kind's share, as long as the most worn kind's is full.
class _Bar extends StatelessWidget {
  final String label;
  final int value;
  final int most;

  const _Bar(this.label, this.value, this.most);

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 5, 20, 7),
      child: Row(
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(84).clamp(84, 140),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodyMedium),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: value / most,
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(color: context.ink, borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('$value', style: context.text.bodySmall),
        ],
      ),
    ),
  );
}
