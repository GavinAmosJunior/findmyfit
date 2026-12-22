import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../models/garment.dart';
import '../state/wardrobe_state.dart';
import 'image_store.dart';

/// One sample piece: a real cutout in assets/samples.
typedef _Sample = ({String asset, String en, String id, GarmentCategory category});

/// The clothes the welcome can fill the closet with, so every part of the
/// app has something to show: a few clean pieces to shuffle into outfits,
/// two in the hamper, and a load at the laundry waiting to be checked.
abstract final class Samples {
  /// Where the art is stored. Swappable so tests run without a disk.
  @visibleForTesting
  static Future<String> Function(Uint8List bytes) store = (bytes) => ImageStore.saveBytes(bytes, prefix: 'sample');

  /// Whether [g] is a sample, even if the list of sample ids was lost:
  /// by its photo's file name, or by a sample's name.
  static bool looksLike(Garment g) =>
      (g.imageUrl?.contains('/sample_') ?? false) ||
      [..._closet, ..._hamper, ..._laundry].any((p) => p.en == g.name || p.id == g.name);

  // Plain pieces only: nothing with a brand or a logo on it.
  static const List<_Sample> _closet = [
    (asset: 'shirt', en: 'Striped shirt', id: 'Kemeja garis', category: GarmentCategory.tops),
    (asset: 'floral', en: 'Floral shirt', id: 'Kemeja bunga', category: GarmentCategory.tops),
    (asset: 'denims', en: 'Blue jeans', id: 'Jeans biru', category: GarmentCategory.bottoms),
    (asset: 'loafers', en: 'Brown loafers', id: 'Loafer cokelat', category: GarmentCategory.shoes),
    (asset: 'glasses', en: 'Glasses', id: 'Kacamata', category: GarmentCategory.accessories),
    (asset: 'watch', en: 'Silver watch', id: 'Jam perak', category: GarmentCategory.watches),
  ];

  static const List<_Sample> _hamper = [
    (asset: 'jorts', en: 'Jorts', id: 'Celana jeans pendek', category: GarmentCategory.bottoms),
  ];

  static const List<_Sample> _laundry = [
    (asset: 'blackjeans', en: 'Black jeans', id: 'Jeans hitam', category: GarmentCategory.bottoms),
  ];

  /// Every sample's asset path, for preloading the welcome.
  static List<String> get assets =>
      [for (final p in [..._closet, ..._hamper, ..._laundry]) 'assets/samples/${p.asset}.png'];

  /// The pieces shown on the welcome's last page.
  static List<String> get preview =>
      [for (final a in ['shirt', 'floral', 'denims', 'loafers', 'glasses', 'watch']) 'assets/samples/$a.png'];

  /// A sample's name in the app's language, by its art's name.
  static String name(String asset, S s) {
    final p = [..._closet, ..._hamper, ..._laundry].firstWhere((p) => p.asset == asset);
    return s.isIndonesian ? p.id : p.en;
  }

  /// Fills the closet with the samples, named in the app's language.
  static Future<void> add(WardrobeState state, S s) async {
    final ids = <String>[];
    Future<String> put(_Sample p, GarmentStatus status) async {
      final bytes = await rootBundle.load('assets/samples/${p.asset}.png');
      final image = await store(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
      final g = state.addGarment(
        name: s.isIndonesian ? p.id : p.en,
        category: p.category,
        status: status,
        imageUrl: image,
      );
      ids.add(g.id);
      return g.id;
    }

    // Added last-first, since the newest piece shows first.
    final load = [for (final p in _laundry.reversed) await put(p, GarmentStatus.closet)];
    for (final p in _hamper.reversed) {
      await put(p, GarmentStatus.dirtyHamper);
    }
    for (final p in _closet.reversed) {
      await put(p, GarmentStatus.closet);
    }
    state.sendToLaundry(garmentIds: load, laundromatName: s.sampleLaundromat);
    state.markSamples(ids);
  }

  /// Takes the samples out again, photos included.
  static void remove(WardrobeState state) {
    state.removeSamples();
    ImageStore.deleteUnused(state.garments.map((g) => g.imageUrl).whereType<String>().toSet());
  }

  /// Starts the welcome over with a clean slate of samples: for showing
  /// the app to one person after another. Your own clothes stay.
  static void replayWelcome(WardrobeState state) {
    if (state.hasSamples) remove(state);
    state.showWelcomeAgain();
  }
}
