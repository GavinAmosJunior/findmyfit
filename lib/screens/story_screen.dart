import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/strings.dart';
import '../models/garment.dart';
import '../models/saved_fit.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/capture.dart';
import '../widgets/dialogs.dart';
import '../widgets/fit_collage.dart';

/// The picture of a fit before it goes out: what you see is what gets
/// posted. Share it, or keep it in Photos.
class StoryScreen extends StatefulWidget {
  final SavedFit fit;
  final List<Garment> pieces;

  const StoryScreen({super.key, required this.fit, required this.pieces});

  static Future<void> open(BuildContext context, SavedFit fit, List<Garment> pieces) => Navigator.of(context).push(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => StoryScreen(fit: fit, pieces: pieces)),
  );

  /// Puts a picture in Photos. Swappable, since tests have no Photos.
  @visibleForTesting
  static Future<void> Function(Uint8List png) saveToPhotos = (png) => Gal.putImageBytes(png, name: 'my-fit');

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  bool _busy = false;

  Widget _picture(BuildContext context) => StoryPicture(
    pieces: widget.pieces,
    tint: widget.fit.tint,
    date: DateFormat.MMMMd(Localizations.localeOf(context).toString()).format(widget.fit.createdAt),
  );

  Future<void> _run(String failed, Future<void> Function(Uint8List png) use) async {
    setState(() => _busy = true);
    HapticFeedback.lightImpact();
    try {
      await use(await captureOffscreen(context, _picture(context)));
    } catch (_) {
      if (mounted) showMessage(context, failed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() => _run(
    S.of(context).shareFailed,
    (png) => SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png', name: 'my-fit.png')],
        fileNameOverrides: ['my-fit.png'],
      ),
    ),
  );

  Future<void> _save() {
    final s = S.of(context);
    return _run(s.saveToPhotosFailed, (png) async {
      await StoryScreen.saveToPhotos(png);
      if (mounted) showMessage(context, s.savedToPhotos);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: s.close,
          icon: const Icon(AppIcons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(s.shareFit),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Column(
            children: [
              Expanded(
                child: FittedBox(
                  child: ClipRRect(borderRadius: BorderRadius.circular(30), child: _picture(context)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _share,
                      icon: _busy
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: context.palette.secondaryText),
                            )
                          : const Icon(AppIcons.share, size: 20),
                      label: Text(s.share),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: s.saveToPhotos,
                    onPressed: _busy ? null : _save,
                    style: IconButton.styleFrom(backgroundColor: context.palette.tile, fixedSize: const Size.square(54)),
                    icon: Icon(AppIcons.download, color: context.ink),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The fit on its color, a title and its pieces, in the 9:16 shape of a
/// story. Always light and at the usual text size, so it looks the same
/// wherever it's posted.
class StoryPicture extends StatelessWidget {
  final List<Garment> pieces;
  final int tint;
  final String date;

  const StoryPicture({super.key, required this.pieces, required this.tint, required this.date});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1D1D1F), quiet = Color(0xFF6E6E73);
    final s = S.of(context);
    return MediaQuery.withNoTextScaling(
      child: Theme(
        data: AppTheme.light,
        child: Builder(
          builder: (context) => Container(
            width: 360,
            height: 640,
            padding: const EdgeInsets.fromLTRB(28, 72, 28, 64),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: FitCollage.tints[tint % FitCollage.tints.length],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.myFit, style: context.text.displaySmall?.copyWith(color: ink)),
                const SizedBox(height: 4),
                Text(date, style: context.text.titleMedium?.copyWith(color: quiet)),
                const Spacer(),
                FitCollage(pieces: pieces, plain: true),
                const Spacer(),
                Text(
                  pieces.map((g) => g.name).join('  ·  '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium?.copyWith(color: quiet),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
