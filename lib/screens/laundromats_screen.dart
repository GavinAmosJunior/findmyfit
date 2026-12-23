import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../state/app_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/grouped_section.dart';

/// The places you take your laundry, and how each has done: how many
/// loads, and how many pieces never came back.
class LaundromatsScreen extends StatelessWidget {
  const LaundromatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = AppScope.of(context);
    final places = state.laundromats;

    return Scaffold(
      appBar: AppBar(title: Text(s.laundromats)),
      body: ListView(
        padding: EdgeInsets.only(top: 8, bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          GroupedSection(
            footer: s.laundromatsFooter,
            children: [
              for (final p in places)
                ListTile(
                  leading: const Icon(AppIcons.laundry),
                  title: Text(p.name),
                  subtitle: Text(p.loads == 0 ? s.noLoadsYet : s.placeSummary(p.loads, p.missing)),
                  trailing: Icon(AppIcons.chevron, size: 14, color: context.palette.tertiaryText),
                  onTap: () => _edit(context, name: p.name, canRemove: p.loads == 0),
                ),
              ListTile(
                leading: const Icon(AppIcons.add),
                title: Text(s.addLaundromat),
                onTap: () => _edit(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Adds a place, or renames [name]. One without loads can be removed.
  Future<void> _edit(BuildContext context, {String? name, bool canRemove = false}) async {
    final state = AppScope.read(context);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _PlaceDialog(name: name, canRemove: canRemove),
    );
    if (result == null) return;
    if (name == null) {
      state.addLaundromat(result);
    } else if (result.isEmpty) {
      state.removeLaundromat(name);
    } else {
      state.renameLaundromat(name, result);
    }
  }
}

/// Pops the new name, or an empty one for Remove.
class _PlaceDialog extends StatefulWidget {
  final String? name;
  final bool canRemove;

  const _PlaceDialog({this.name, required this.canRemove});

  @override
  State<_PlaceDialog> createState() => _PlaceDialogState();
}

class _PlaceDialogState extends State<_PlaceDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(widget.name == null ? s.addLaundromat : s.laundromat),
      content: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: s.name, hintText: s.laundromatHint),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        if (widget.canRemove)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.palette.signal),
            onPressed: () => Navigator.of(context).pop(''),
            child: Text(s.delete),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        TextButton(onPressed: _save, child: Text(s.save)),
      ],
    );
  }
}
