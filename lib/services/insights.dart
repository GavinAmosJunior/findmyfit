import '../models/garment.dart';
import '../state/wardrobe_state.dart';

/// What a month of wearing looks like: worked out on the phone from what
/// you tapped, nothing else.
class Insights {
  final int wears;
  final int loads;
  final int missing;

  /// This month's most worn, with how many times.
  final List<(Garment, int)> mostWorn;

  /// At home, and not worn for [quietDays] or more.
  final List<Garment> quiet;

  /// Times worn this month by kind, most first.
  final List<(GarmentCategory, int)> byKind;

  static const quietDays = 30;

  const Insights._(this.wears, this.loads, this.missing, this.mostWorn, this.quiet, this.byKind);

  bool get isEmpty => wears == 0 && loads == 0 && quiet.isEmpty;

  factory Insights.of(WardrobeState state, DateTime now) {
    bool thisMonth(DateTime d) => d.year == now.year && d.month == now.month;
    final counts = <String, int>{};
    final kinds = <GarmentCategory, int>{};
    var total = 0;
    for (final w in state.wears.where((w) => thisMonth(w.at))) {
      final g = state.garmentById(w.id);
      if (g == null) continue; // deleted since
      total++;
      counts[g.id] = (counts[g.id] ?? 0) + 1;
      kinds[g.category] = (kinds[g.category] ?? 0) + 1;
    }
    final most = [for (final e in counts.entries) (state.garmentById(e.key)!, e.value)]
      ..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.name.compareTo(b.$1.name));
    final quiet = [
      for (final g in state.withStatus(GarmentStatus.closet))
        if (now.difference(g.lastWornAt ?? g.dateAdded).inDays >= quietDays) g,
    ]..sort((a, b) => (a.lastWornAt ?? a.dateAdded).compareTo(b.lastWornAt ?? b.dateAdded));
    return Insights._(
      total,
      state.batches.where((b) => thisMonth(b.createdAt)).length,
      state.countOf(GarmentStatus.missing),
      most.take(3).toList(),
      quiet,
      [for (final e in kinds.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2)),
    );
  }
}
