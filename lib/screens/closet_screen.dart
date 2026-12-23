import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../models/garment.dart';
import '../services/samples.dart';
import '../state/app_scope.dart';
import '../state/wardrobe_state.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/closet_widgets.dart';
import '../widgets/dialogs.dart';
import '../widgets/empty_state.dart';
import '../widgets/garment_image.dart';
import '../widgets/pill.dart';
import '../widgets/pressable.dart';
import '../widgets/tags.dart';
import '../widgets/tip_card.dart';
import '../widgets/wardrobe_view.dart';
import 'category_screen.dart';
import 'garment_form_screen.dart';
import 'garment_sheet.dart';
import 'settings_screen.dart';

/// Marks a clean garment as worn, with haptic feedback and an Undo. Clothes
/// go to the hamper; shoes, hats, bags and accessories only count the wear.
void wearGarment(BuildContext context, Garment garment) {
  final state = AppScope.read(context);
  final s = S.of(context);
  final before = state.markWorn(garment.id);
  if (before == null) return;
  HapticFeedback.lightImpact();
  showMessage(
    context,
    garment.category.goesToHamper ? s.movedToHamper(garment.name) : s.woreCounted(garment.name),
    actionLabel: s.undo,
    onAction: () => state.undoMarkWorn(garment.id, before),
  );
}

class ClosetScreen extends StatefulWidget {
  const ClosetScreen({super.key});

  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

/// Filter chips: null = all, 'fav' = favorites, otherwise a category name.
class _ClosetScreenState extends State<ClosetScreen> {
  String? _filter;
  bool _searching = false;

  // Set when you switch to Wardrobe, so the doors open for you then (not
  // every time the app starts).
  bool _openDoors = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // Order stays fixed (newest first) so tiles don't jump when you tap
  // "Wore it"; each tile's label shows its status.
  List<Garment> _visible(List<Garment> all, String sort) {
    final q = _search.text.trim().toLowerCase();
    final list = all.where((g) {
      // Lost pieces live on the Missing screen, not in the closet.
      if (g.status == GarmentStatus.lost) return false;
      if (_filter == 'fav' && !g.isFavorite) return false;
      if (_filter != null && _filter != 'fav' && g.category.name != _filter) return false;
      if (q.isNotEmpty) {
        final hay = '${g.name} ${g.brand ?? ''} ${g.notes ?? ''}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
    switch (sort) {
      case 'newest':
        list.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
      case 'oldest':
        list.sort((a, b) => a.dateAdded.compareTo(b.dateAdded));
      case 'name':
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return list;
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = AppScope.of(context);
    final all = state.garments;
    final visible = _visible(all, state.closetSort);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          LargeTitle(
            title: s.closetOf(state.userName),
            actions: [
              // The camera is what + opens; the library is here.
              IconButton(
                tooltip: s.addFromGallery,
                onPressed: () => GarmentFormScreen.openAdd(context, fromGallery: true),
                icon: const Icon(AppIcons.library),
              ),
              IconButton(
                tooltip: s.search,
                onPressed: all.isEmpty ? null : _toggleSearch,
                icon: Icon(_searching ? AppIcons.close : AppIcons.search),
              ),
              // Holding Settings starts the welcome over: for showing the
              // app to one person after another, as at an exhibition.
              // (No tooltip: it would take the long press for itself.)
              Semantics(
                label: s.settings,
                child: IconButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  onLongPress: () {
                    HapticFeedback.heavyImpact();
                    Samples.replayWelcome(state);
                  },
                  icon: const Icon(AppIcons.settings),
                ),
              ),
            ],
          ),
          if (!state.isLoaded)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator.adaptive()))
          else if (all.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: AppIcons.addPhoto,
                title: s.emptyClosetTitle,
                body: s.emptyClosetBody,
                actionLabel: s.addClothes,
                onAction: () => GarmentFormScreen.openAdd(context),
              ),
            )
          else ...[
            ..._content(context, s, state, visible),
          ],
        ],
      ),
    );
  }

  static bool _canGoToHamper(Garment g) => g.status == GarmentStatus.closet && g.category.goesToHamper;

  List<Widget> _content(BuildContext context, S s, WardrobeState state, List<Garment> visible) {
    return [
          if (state.closetView == 'wardrobe' && !_searching) ...[
            SliverToBoxAdapter(child: _viewSwitch(context, s, state)),
            SliverToBoxAdapter(child: _wardrobe(context, s, state)),
          ] else ...[
            if (!_searching) SliverToBoxAdapter(child: _viewSwitch(context, s, state)),
            SliverToBoxAdapter(child: _header(context, s, state.countOf)),
            // How to say you wore something, until you have.
            if (!_searching && state.showWornTip && visible.any(_canGoToHamper))
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: TipCard(
                    icon: AppIcons.hamper,
                    title: s.wornTipTitle,
                    body: s.wornTipBody,
                    closeLabel: s.close,
                    onClose: state.closeWornTip,
                  ),
                ),
              ),
            if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(icon: AppIcons.noResults, title: s.noMatches, body: s.noMatchesBody),
              )
            else
              SliverPadding(
                // Room for the tab bar floating over the grid.
                padding: EdgeInsets.fromLTRB(16, 6, 16, 24 + MediaQuery.paddingOf(context).bottom),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final columns = (constraints.crossAxisExtent / 190).floor().clamp(2, 5);
                    // Name and status line grow with the phone's text size.
                    final labelArea = 14 + MediaQuery.textScalerOf(context).scale(40);
                    return SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 20,
                        crossAxisSpacing: 12,
                        mainAxisExtent: (constraints.crossAxisExtent - 12 * (columns - 1)) / columns + labelArea,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, i) => state.closetSort == 'mine' && !_searching
                          ? _Movable(garment: visible[i], child: GarmentTile(garment: visible[i]))
                          : GarmentTile(garment: visible[i]),
                    );
                  },
                ),
              ),
          ],
    ];
  }

  /// Grid or Wardrobe, as an iOS segmented control.
  Widget _viewSwitch(BuildContext context, S s, WardrobeState state) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final style = context.text.titleSmall?.copyWith(fontSize: 13);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<String>(
          groupValue: state.closetView,
          backgroundColor: context.palette.tile,
          thumbColor: dark ? const Color(0xFF3A3A3C) : Colors.white,
          padding: const EdgeInsets.all(3),
          children: {
            'grid': Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Text(s.viewGrid, style: style)),
            'wardrobe': Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Text(s.viewWardrobe, style: style)),
          },
          onValueChanged: (v) {
            if (v == null || v == state.closetView) return;
            HapticFeedback.selectionClick();
            setState(() => _openDoors = v == 'wardrobe');
            state.setClosetView(v);
          },
        ),
      ),
    );
  }

  /// The wardrobe on its own: the counts in each compartment and the
  /// Hamper tab already say what's out, so nothing sits under it.
  Widget _wardrobe(BuildContext context, S s, WardrobeState state) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
      child: WardrobeView(
        openDoors: _openDoors,
        onOpen: (category, rect) => CategoryScreen.open(context, category, rect),
      ),
    );
  }

  Widget _header(BuildContext context, S s, int Function(GarmentStatus) count) {
    final filters = <(String?, String)>[
      (null, s.all),
      ('fav', s.favorites),
      for (final c in GarmentCategory.values) (c.name, s.categoryLabel(c)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_searching)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _search,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(hintText: s.searchClothes, prefixIcon: const Icon(AppIcons.search)),
            ),
          ),
        // What's at the laundry, and an outfit for today.
        const ClosetWidgets(),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                child: Row(
                  children: [
                    for (final (i, (key, label)) in filters.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Pill(label: label, selected: _filter == key, onTap: () => setState(() => _filter = key)),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 6),
              child: _SortButton(s: s),
            ),
          ],
        ),
      ],
    );
  }
}

/// A piece in the Closet grid: its picture on a gray tile, its name, and
/// its category or where it is.
class GarmentTile extends StatelessWidget {
  final Garment garment;

  const GarmentTile({super.key, required this.garment});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final canWear = garment.status == GarmentStatus.closet;
    final statusColor = context.palette.statusColor(garment.status, context.palette.secondaryText);

    // The piece on its gray tile, then its name, and its category or,
    // when it isn't clean in the closet, where it is.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Pressable(
                label: garment.name,
                onTap: () => GarmentSheet.show(context, garment.id),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: GarmentImage(garment: garment),
                ),
              ),
              if (garment.isFavorite)
                Positioned(
                  top: 10,
                  left: 10,
                  child: IgnorePointer(
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: context.colors.surface.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(AppIcons.favorite, color: context.ink, size: 15),
                    ),
                  ),
                ),
              // Only clothes that get washed: it drops them in the hamper.
              // Shoes, hats and the like are worn from their sheet.
              if (canWear && garment.category.goesToHamper)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: _WoreItButton(
                    toHamper: garment.category.goesToHamper,
                    tooltip: garment.category.goesToHamper ? s.woreItHint(garment.name) : s.woreCounted(garment.name),
                    onPressed: () => wearGarment(context, garment),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(garment.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall),
              const SizedBox(height: 2),
              if (canWear)
                Text(s.categoryLabel(garment.category), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodySmall)
              else
                Row(
                  children: [
                    Icon(statusIcon(garment.status), size: 13, color: statusColor),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        s.statusLabel(garment.status),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(color: statusColor),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The one-tap "I wore this" button on a closet tile: a small round
/// button with a basket, in a 44pt touch target.
class _WoreItButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback onPressed;

  /// Whether wearing it sends it to the hamper (clothes) or only counts
  /// the wear (shoes and the like). Same shirt icon either way.
  final bool toHamper;

  const _WoreItButton({required this.tooltip, required this.onPressed, this.toHamper = true});

  @override
  Widget build(BuildContext context) {
    // A small frosted disc with the hamper on it: where the piece goes.
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            onPressed();
          },
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                width: 34,
                height: 34,
                color: context.colors.surface.withValues(alpha: 0.72),
                child: Icon(AppIcons.hamper, size: 17, color: context.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sort, as an iOS pull-down: a checkmark on the order in use.
class _SortButton extends StatelessWidget {
  final S s;

  const _SortButton({required this.s});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final options = {'mine': s.sortMine, 'newest': s.sortNewest, 'oldest': s.sortOldest, 'name': s.sortName};
    return PopupMenuButton<String>(
      tooltip: s.sortBy,
      icon: const Icon(AppIcons.sort),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (v) {
        HapticFeedback.selectionClick();
        state.setClosetSort(v);
        if (v == 'mine') showMessage(context, s.dragHint);
      },
      itemBuilder: (context) => [
        for (final MapEntry(key: k, value: label) in options.entries)
          PopupMenuItem(
            value: k,
            child: Row(
              children: [
                SizedBox(width: 24, child: state.closetSort == k ? const Icon(AppIcons.check, size: 16) : null),
                Text(label),
              ],
            ),
          ),
      ],
    );
  }
}

/// A tile you can hold and drag to a new place; the others make way as
/// it passes over them.
class _Movable extends StatelessWidget {
  final Garment garment;
  final Widget child;

  const _Movable({required this.garment, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => DragTarget<String>(
        onWillAcceptWithDetails: (d) {
          if (d.data != garment.id) {
            HapticFeedback.selectionClick();
            AppScope.read(context).moveGarment(d.data, garment.id);
          }
          return true;
        },
        builder: (context, _, _) => LongPressDraggable<String>(
          data: garment.id,
          onDragStarted: HapticFeedback.mediumImpact,
          feedback: SizedBox(
            width: c.maxWidth,
            height: c.maxWidth,
            child: Transform.scale(
              scale: 1.06,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 10))],
                ),
                child: ClipRRect(borderRadius: BorderRadius.circular(22), child: GarmentImage(garment: garment)),
              ),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: child),
          child: child,
        ),
      ),
    );
  }
}
