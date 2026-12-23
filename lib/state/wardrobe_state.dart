import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/garment.dart';
import '../models/laundry_batch.dart';
import '../models/saved_fit.dart';
import '../services/samples.dart';
import '../services/image_store.dart';

/// What a garment looked like before "Wore it", so the action can be undone.
typedef WornSnapshot = ({GarmentStatus status, int wearCount, DateTime? lastWornAt});

/// One time a piece was worn.
typedef Wear = ({String id, DateTime at});

class WardrobeState extends ChangeNotifier {
  static const _keyGarments = 'saved_garments_v1';
  static const _keyBatches = 'saved_batches_v1';
  static const _keyBatchCounter = 'saved_batch_counter_v1';
  static const _keyLanguage = 'language_v1';
  static const _keyAppearance = 'appearance_v1';
  static const _keyRails = 'shuffle_rails_v1';
  static const _keyClosetView = 'closet_view_v1';
  static const _keyWelcomeDone = 'welcome_done_v1';
  static const _keyClosetSort = 'closet_sort_v1';
  static const _keyUserName = 'user_name_v1';
  static const _keySamples = 'sample_ids_v1';
  static const _keyWears = 'wear_log_v1';
  static const _keyWornTipDone = 'worn_tip_done_v1';
  static const _keyReminders = 'reminders_v1';
  static const _keyRemindersOffered = 'reminders_offered_v1';
  static const _keyPickUpDays = 'pick_up_days_v1';
  static const _keyLaundromats = 'laundromats_v1';
  static const _keyCameraExplained = 'camera_explained_v1';

  /// The extra rows Fit Shuffle shows besides tops and bottoms.
  static const extraRails = [
    GarmentCategory.hats,
    GarmentCategory.bags,
    GarmentCategory.accessories,
    GarmentCategory.watches,
    GarmentCategory.shoes,
  ];
  static const _keyFits = 'saved_fits_v1';

  static const backupFormat = 'findmyfit-backup';
  static const backupVersion = 1;

  final List<Garment> _garments = [];
  final List<LaundryBatch> _batches = [];
  final List<SavedFit> _fits = [];
  int _batchCounter = 1000;
  bool _isLoaded = false;
  String _language = 'system';
  String _appearance = 'system';
  final Set<GarmentCategory> _rails = {};
  String _closetView = 'grid';
  String _closetSort = 'mine';
  String _userName = '';
  bool _welcomeDone = false;
  bool _cameraExplained = false;
  final List<Wear> _wears = [];
  bool _wornTipDone = false;
  final Set<String> _reminders = {}; // 'pickUp', 'missing', 'hamper'
  bool _remindersOffered = false;
  int _pickUpDays = 2;
  final List<String> _laundromats = [];
  final Set<String> _sampleIds = {};

  /// How Closet shows your clothes: 'grid' or 'wardrobe'.
  String get closetView => _closetView;

  /// How the Closet grid is ordered: 'mine' (your own order, newest
  /// first until you move things), 'newest', 'oldest' or 'name'.
  String get closetSort => _closetSort;

  /// The first name you gave, for "Alex's Closet"; empty if none.
  String get userName => _userName;

  void setUserName(String name) {
    final first = name.trim().split(RegExp(r'\s+')).first;
    if (first == _userName) return;
    _userName = first;
    _changed();
  }

  void setClosetSort(String sort) {
    _closetSort = sort;
    _changed();
  }

  /// Puts [id] where [targetId] is, shifting the rest along: dragging in
  /// the Closet grid.
  void moveGarment(String id, String targetId) {
    final from = _garments.indexWhere((g) => g.id == id);
    final to = _garments.indexWhere((g) => g.id == targetId);
    if (from < 0 || to < 0 || from == to) return;
    _garments.insert(to, _garments.removeAt(from));
    _changed();
  }

  void setClosetView(String view) {
    _closetView = view;
    _changed();
  }

  /// Whether the welcome pages have been seen (or skipped).
  bool get welcomeDone => _welcomeDone;

  void finishWelcome() {
    _welcomeDone = true;
    _changed();
  }

  /// Whether we've said why the camera is needed. Said once, before the
  /// phone asks for permission.
  bool get cameraExplained => _cameraExplained;

  void setCameraExplained() {
    if (_cameraExplained) return;
    _cameraExplained = true;
    _changed();
  }

  /// Every time something was worn, oldest first.
  List<Wear> get wears => List.unmodifiable(_wears);

  /// Whether to point out the hamper button: until it's been used, or the
  /// tip was closed.
  bool get showWornTip => !_wornTipDone && _garments.every((g) => g.wearCount == 0);

  void closeWornTip() {
    _wornTipDone = true;
    _changed();
  }

  bool get pickUpReminders => _reminders.contains('pickUp');
  bool get missingReminders => _reminders.contains('missing');
  bool get hamperReminders => _reminders.contains('hamper');
  bool get anyReminders => _reminders.isNotEmpty;

  /// How many days a load may be out before a reminder.
  int get pickUpDays => _pickUpDays;

  void setReminders({bool? pickUp, bool? missing, bool? hamper, int? days}) {
    void set(String key, bool? on) => switch (on) {
      true => _reminders.add(key),
      false => _reminders.remove(key),
      null => null,
    };
    set('pickUp', pickUp);
    set('missing', missing);
    set('hamper', hamper);
    if (days != null) _pickUpDays = days;
    _changed();
  }

  /// Whether reminders were offered after a first drop-off; once is enough.
  bool get remindersOffered => _remindersOffered;

  void setRemindersOffered() {
    _remindersOffered = true;
    _changed();
  }

  /// Shows the welcome pages again, from Settings.
  void showWelcomeAgain() {
    _welcomeDone = false;
    _changed();
  }

  /// Whether any of the sample clothes from the welcome are still here.
  bool get hasSamples => _garments.any(_isSample);

  bool _isSample(Garment g) => _sampleIds.contains(g.id) || Samples.looksLike(g);

  bool isSample(String id) => _sampleIds.contains(id) || _garments.any((g) => g.id == id && Samples.looksLike(g));

  /// Remembers which pieces are samples, so they can be removed together.
  void markSamples(Iterable<String> ids) {
    _sampleIds.addAll(ids);
    _changed();
  }

  /// Removes the sample clothes, the loads made only of them, and outfits
  /// that use them.
  void removeSamples() {
    _sampleIds.addAll(_garments.where(_isSample).map((g) => g.id));
    _garments.removeWhere((g) => _sampleIds.contains(g.id));
    _batches.removeWhere((b) => b.itemIds.every(_sampleIds.contains));
    for (final b in _batches) {
      b.itemIds.removeWhere(_sampleIds.contains);
      b.verifiedItemIds.removeWhere(_sampleIds.contains);
    }
    _fits.removeWhere((f) => f.itemIds.any(_sampleIds.contains));
    _wears.removeWhere((w) => _sampleIds.contains(w.id));
    _sampleIds.clear();
    _changed();
  }

  WardrobeState({bool load = true}) {
    if (load) loadFromStorage();
  }

  bool get isLoaded => _isLoaded;
  List<Garment> get garments => List.unmodifiable(_garments);
  List<LaundryBatch> get batches => List.unmodifiable(_batches);

  /// Saved outfits, newest first, skipping any whose pieces were deleted
  /// or lost.
  List<SavedFit> get fits => _fits
      .where((f) => f.itemIds.every((id) => (garmentById(id)?.status ?? GarmentStatus.lost) != GarmentStatus.lost))
      .toList();

  /// 'system', 'en' or 'id'.
  String get language => _language;

  /// 'system', 'light' or 'dark'.
  String get appearance => _appearance;

  List<Garment> withStatus(GarmentStatus status) =>
      _garments.where((g) => g.status == status).toList();

  int countOf(GarmentStatus status) => _garments.where((g) => g.status == status).length;

  List<LaundryBatch> get activeBatches => _batches.where((b) => !b.isCompleted).toList();
  List<LaundryBatch> get completedBatches => _batches.where((b) => b.isCompleted).toList();

  Garment? garmentById(String id) {
    for (final g in _garments) {
      if (g.id == id) return g;
    }
    return null;
  }

  LaundryBatch? batchById(String? id) {
    for (final b in _batches) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Garments in a batch, in the order they were sent. Deleted garments are skipped.
  List<Garment> garmentsInBatch(LaundryBatch batch) =>
      batch.itemIds.map(garmentById).whereType<Garment>().toList();

  /// Pieces from [batch] that are still missing (not found since).
  int stillMissingFrom(LaundryBatch batch) =>
      _garments.where((g) => g.status == GarmentStatus.missing && g.currentBatchId == batch.id).length;

  /// Laundromat names used before, most recent first, then the ones added
  /// in Settings and not used yet.
  List<String> get recentLaundromats => {
        for (final b in _batches)
          if (b.laundromatName.isNotEmpty) b.laundromatName,
        ..._laundromats,
      }.toList();

  /// Every laundromat, with its loads and the pieces it never gave back.
  List<({String name, int loads, int missing})> get laundromats => [
        for (final name in recentLaundromats)
          () {
            final loads = {for (final b in _batches) if (b.laundromatName == name) b.id};
            final gone = _garments.where((g) =>
                (g.status == GarmentStatus.missing || g.status == GarmentStatus.lost) && loads.contains(g.currentBatchId));
            return (name: name, loads: loads.length, missing: gone.length);
          }(),
      ];

  void addLaundromat(String name) {
    final n = name.trim();
    if (n.isEmpty || recentLaundromats.any((r) => r.toLowerCase() == n.toLowerCase())) return;
    _laundromats.add(n);
    _changed();
  }

  /// Renames a place everywhere, past loads included.
  void renameLaundromat(String from, String to) {
    final n = to.trim();
    if (n.isEmpty || n == from) return;
    for (final b in _batches) {
      if (b.laundromatName == from) b.laundromatName = n;
    }
    final i = _laundromats.indexOf(from);
    if (i != -1) _laundromats[i] = n;
    _changed();
  }

  /// Forgets a place that was added but never used.
  void removeLaundromat(String name) {
    if (_laundromats.remove(name)) _changed();
  }

  /// The number the next load will get.
  int get nextLoadNumber => _batchCounter + 1 - 1000;

  // ---------------------------------------------------------------- storage

  Future<void> loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _readJson(
        garments: prefs.getString(_keyGarments),
        batches: prefs.getString(_keyBatches),
        fits: prefs.getString(_keyFits),
      );
      _batchCounter = prefs.getInt(_keyBatchCounter) ?? 1000;
      _language = prefs.getString(_keyLanguage) ?? 'system';
      _appearance = prefs.getString(_keyAppearance) ?? 'system';
      _closetView = prefs.getString(_keyClosetView) ?? 'grid';
      _closetSort = prefs.getString(_keyClosetSort) ?? 'mine';
      _userName = prefs.getString(_keyUserName) ?? '';
      // People who used the app before the welcome existed skip it.
      _welcomeDone = prefs.getBool(_keyWelcomeDone) ?? _garments.isNotEmpty;
      _sampleIds
        ..clear()
        ..addAll(prefs.getStringList(_keySamples) ?? const []);
      _reminders
        ..clear()
        ..addAll(prefs.getStringList(_keyReminders) ?? const []);
      _remindersOffered = prefs.getBool(_keyRemindersOffered) ?? false;
      _pickUpDays = prefs.getInt(_keyPickUpDays) ?? 2;
      _laundromats
        ..clear()
        ..addAll(prefs.getStringList(_keyLaundromats) ?? const []);
      final wears = prefs.getString(_keyWears);
      try {
        _setWears(wears == null ? null : jsonDecode(wears) as List);
      } catch (_) {
        _setWears(null); // Damaged: carry on with what each piece knows.
      }
      _wornTipDone = prefs.getBool(_keyWornTipDone) ?? false;
      // Anyone with photos of their own has met the camera already.
      _cameraExplained =
          prefs.getBool(_keyCameraExplained) ?? _garments.any((g) => g.imageUrl != null && !_isSample(g));
      _rails
        ..clear()
        ..addAll((prefs.getStringList(_keyRails) ?? []).map(GarmentCategory.fromString).where(extraRails.contains));
      // Only once everything is read: this saves, and would save over
      // whatever hasn't been.
      await _relinkPhotos();
      // Watches got their own category: move the ones filed under
      // accessories, once.
      if (prefs.getBool('watches_v1') != true) {
        final watch = RegExp(r'watch|casio|rolex|seiko|^jam\b|jam tangan', caseSensitive: false);
        for (var i = 0; i < _garments.length; i++) {
          final g = _garments[i];
          if (g.category == GarmentCategory.accessories && watch.hasMatch(g.name)) {
            _garments[i] = g.edited(name: g.name, category: GarmentCategory.watches, brand: g.brand, notes: g.notes, imageUrl: g.imageUrl);
          }
        }
        await prefs.setBool('watches_v1', true);
        await _save();
      }
    } catch (e) {
      debugPrint('Error loading wardrobe storage: $e');
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  /// After an app update on iPhone, points photos at their new folder.
  Future<void> _relinkPhotos() async {
    try {
      final before = [for (final g in _garments) g.imageUrl];
      final after = await ImageStore.relink(before);
      var changed = false;
      for (var i = 0; i < _garments.length; i++) {
        if (after[i] == before[i]) continue;
        final g = _garments[i];
        _garments[i] = g.edited(name: g.name, category: g.category, brand: g.brand, notes: g.notes, imageUrl: after[i]);
        changed = true;
      }
      if (changed) await _save();
    } catch (e) {
      debugPrint('Photo relink skipped: $e');
    }
  }

  /// Reads the wear log. From before there was one, all that's known is
  /// when each piece was last worn.
  void _setWears(List<dynamic>? json) {
    final wears = json == null
        ? [for (final g in _garments) if (g.lastWornAt != null) (id: g.id, at: g.lastWornAt!)]
        : [for (final e in json) (id: e['id'] as String, at: DateTime.parse(e['at'] as String))];
    wears.sort((a, b) => a.at.compareTo(b.at));
    _wears
      ..clear()
      ..addAll(wears);
  }

  List<Map<String, String>> _wearsJson() => [for (final w in _wears) {'id': w.id, 'at': w.at.toIso8601String()}];

  void _readJson({String? garments, String? batches, String? fits}) {
    if (garments != null && garments.isNotEmpty) {
      _garments
        ..clear()
        ..addAll((jsonDecode(garments) as List).map((e) => Garment.fromJson(e as Map<String, dynamic>)));
    }
    if (batches != null && batches.isNotEmpty) {
      _batches
        ..clear()
        ..addAll((jsonDecode(batches) as List).map((e) => LaundryBatch.fromJson(e as Map<String, dynamic>)));
    }
    if (fits != null && fits.isNotEmpty) {
      _fits
        ..clear()
        ..addAll((jsonDecode(fits) as List).map((e) => SavedFit.fromJson(e as Map<String, dynamic>)));
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyGarments, jsonEncode(_garments.map((g) => g.toJson()).toList()));
      await prefs.setString(_keyBatches, jsonEncode(_batches.map((b) => b.toJson()).toList()));
      await prefs.setString(_keyFits, jsonEncode(_fits.map((f) => f.toJson()).toList()));
      await prefs.setInt(_keyBatchCounter, _batchCounter);
      await prefs.setString(_keyLanguage, _language);
      await prefs.setString(_keyAppearance, _appearance);
      await prefs.setStringList(_keyRails, _rails.map((c) => c.name).toList());
      await prefs.setString(_keyClosetView, _closetView);
      await prefs.setString(_keyClosetSort, _closetSort);
      await prefs.setString(_keyUserName, _userName);
      await prefs.setBool(_keyWelcomeDone, _welcomeDone);
      await prefs.setStringList(_keySamples, _sampleIds.toList());
      await prefs.setString(_keyWears, jsonEncode(_wearsJson()));
      await prefs.setBool(_keyWornTipDone, _wornTipDone);
      await prefs.setStringList(_keyReminders, _reminders.toList());
      await prefs.setBool(_keyRemindersOffered, _remindersOffered);
      await prefs.setInt(_keyPickUpDays, _pickUpDays);
      await prefs.setStringList(_keyLaundromats, _laundromats);
      await prefs.setBool(_keyCameraExplained, _cameraExplained);
    } catch (e) {
      debugPrint('Error saving wardrobe storage: $e');
    }
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  void setLanguage(String code) {
    _language = code;
    _changed();
  }

  /// Whether Fit Shuffle shows a row for this extra category.
  bool railOn(GarmentCategory c) => _rails.contains(c);

  void setRail(GarmentCategory c, bool on) {
    if (!extraRails.contains(c)) return;
    on ? _rails.add(c) : _rails.remove(c);
    _changed();
  }

  void setAppearance(String mode) {
    _appearance = mode;
    _changed();
  }

  // --------------------------------------------------------------- garments

  Garment addGarment({
    required String name,
    required GarmentCategory category,
    GarmentStatus status = GarmentStatus.closet,
    String? brand,
    String? notes,
    String? imageUrl,
    int? fallbackColor,
  }) {
    String? clean(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
    final garment = Garment(
      id: 'g_${DateTime.now().microsecondsSinceEpoch}_${_garments.length}',
      name: clean(name) ?? 'Untitled',
      category: category,
      status: status,
      brand: clean(brand),
      notes: clean(notes),
      imageUrl: imageUrl,
      fallbackColor: fallbackColor,
    );
    _garments.insert(0, garment);
    _changed();
    return garment;
  }

  void updateGarment(Garment updated) {
    final i = _garments.indexWhere((g) => g.id == updated.id);
    if (i == -1) return;
    _garments[i] = updated;
    _changed();
  }

  /// Removes a garment and returns where it was, so it can be restored.
  int removeGarment(String id) {
    final i = _garments.indexWhere((g) => g.id == id);
    if (i == -1) return -1;
    _garments.removeAt(i);
    _changed();
    return i;
  }

  void restoreGarment(Garment garment, int index) {
    if (garmentById(garment.id) != null) return;
    _garments.insert(index.clamp(0, _garments.length), garment);
    _changed();
  }

  void toggleFavorite(String id) {
    final g = garmentById(id);
    if (g == null) return;
    g.isFavorite = !g.isFavorite;
    _changed();
  }

  // -------------------------------------------------------------- lifecycle

  /// Moves a clean garment to the hamper and counts the wear.
  WornSnapshot? markWorn(String id) {
    final g = garmentById(id);
    if (g == null) return null;
    final before = (status: g.status, wearCount: g.wearCount, lastWornAt: g.lastWornAt);
    g
      ..wearCount += 1
      ..lastWornAt = DateTime.now();
    _wears.add((id: id, at: g.lastWornAt!));
    // A bit over a year is plenty, and keeps saving quick.
    final old = g.lastWornAt!.subtract(const Duration(days: 400));
    _wears.removeWhere((w) => w.at.isBefore(old));
    // Shoes, hats, bags and accessories don't go in the wash.
    if (g.category.goesToHamper) {
      g
        ..status = GarmentStatus.dirtyHamper
        ..currentBatchId = null;
    }
    _changed();
    return before;
  }

  void undoMarkWorn(String id, WornSnapshot before) {
    final g = garmentById(id);
    if (g == null) return;
    g
      ..status = before.status
      ..wearCount = before.wearCount
      ..lastWornAt = before.lastWornAt;
    final i = _wears.lastIndexWhere((w) => w.id == id);
    if (i != -1) _wears.removeAt(i);
    _changed();
  }

  /// Puts a garment back in the closet (e.g. it wasn't dirty after all).
  void moveToCloset(String id) {
    final g = garmentById(id);
    if (g == null) return;
    g
      ..status = GarmentStatus.closet
      ..currentBatchId = null;
    _changed();
  }

  void moveToHamper(String id) {
    final g = garmentById(id);
    if (g == null) return;
    g
      ..status = GarmentStatus.dirtyHamper
      ..currentBatchId = null;
    _changed();
  }

  // ---------------------------------------------------------------- laundry

  /// Drops off a load. The laundromat and nickname are optional.
  LaundryBatch sendToLaundry({
    required List<String> garmentIds,
    String laundromatName = '',
    String? nickname,
  }) {
    _batchCounter++;
    final batch = LaundryBatch(
      id: 'batch_${DateTime.now().microsecondsSinceEpoch}_$_batchCounter',
      batchCode: '#L-$_batchCounter',
      laundromatName: laundromatName.trim(),
      nickname: _clean(nickname),
      itemIds: List.of(garmentIds),
    );
    for (final id in garmentIds) {
      final g = garmentById(id);
      if (g == null) continue;
      g
        ..status = GarmentStatus.inLaundry
        ..currentBatchId = batch.id;
    }
    _batches.insert(0, batch);
    _changed();
    return batch;
  }

  /// Renames a load or changes where it went.
  void editLoad(String batchId, {required String? nickname, required String laundromatName}) {
    final b = batchById(batchId);
    if (b == null) return;
    b
      ..nickname = _clean(nickname)
      ..laundromatName = laundromatName.trim();
    _changed();
  }

  static String? _clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  void toggleReceived(String batchId, String garmentId) {
    final b = batchById(batchId);
    if (b == null) return;
    if (!b.verifiedItemIds.remove(garmentId)) b.verifiedItemIds.add(garmentId);
    _changed();
  }

  void markAllReceived(String batchId) {
    final b = batchById(batchId);
    if (b == null) return;
    b.verifiedItemIds
      ..clear()
      ..addAll(garmentsInBatch(b).map((g) => g.id));
    _changed();
  }

  /// Ends a return check: ticked items go back to the closet, the rest
  /// become missing (they keep the batch id so we know where they went).
  void finishReturn(String batchId) {
    final b = batchById(batchId);
    if (b == null) return;
    for (final g in garmentsInBatch(b)) {
      if (b.isItemVerified(g.id)) {
        g
          ..status = GarmentStatus.closet
          ..currentBatchId = null;
      } else {
        g.status = GarmentStatus.missing;
      }
    }
    b
      ..isCompleted = true
      ..completedAt = DateTime.now();
    _changed();
  }

  /// Undoes sending a batch: its items go back to the hamper.
  void cancelBatch(String batchId) {
    final b = batchById(batchId);
    if (b == null) return;
    for (final g in garmentsInBatch(b)) {
      g
        ..status = GarmentStatus.dirtyHamper
        ..currentBatchId = null;
    }
    _batches.remove(b);
    _changed();
  }

  // ------------------------------------------------------------ fit shuffle

  /// Clean clothes for the upper rail: tops and jackets.
  List<Garment> get shuffleTops => withStatus(GarmentStatus.closet).where((g) => g.category.isUpper).toList();

  /// Clean clothes for the lower rail.
  List<Garment> get shuffleBottoms => shuffleOf(GarmentCategory.bottoms);

  /// Pieces of one category that are at home and ready to wear.
  List<Garment> shuffleOf(GarmentCategory c) =>
      withStatus(GarmentStatus.closet).where((g) => g.category == c).toList();

  bool isFitSaved(Iterable<String> ids) => _fits.any((f) => f.sameAs(ids));

  /// Saves a fit, or removes it if it's already saved. Returns whether it
  /// is saved now.
  bool toggleFit(List<String> ids) {
    final existing = _fits.indexWhere((f) => f.sameAs(ids));
    if (existing != -1) {
      _fits.removeAt(existing);
      _changed();
      return false;
    }
    _fits.insert(0, SavedFit(id: 'fit_${DateTime.now().microsecondsSinceEpoch}', itemIds: List.of(ids)));
    _changed();
    return true;
  }

  /// Gives a saved fit another board color.
  void setFitTint(String id, int tint) {
    final i = _fits.indexWhere((f) => f.id == id);
    if (i == -1) return;
    _fits[i] = _fits[i].withTint(tint);
    _changed();
  }

  // ---------------------------------------------------------------- missing

  void markFound(String id) => moveToCloset(id);

  /// Permanently removes a garment that is gone for good.
  /// Stops looking for a missing piece: it stays, out of the closet, and
  /// can be brought back if it turns up. Nothing is deleted.
  void markLost(String id) {
    final g = garmentById(id);
    if (g == null) return;
    g.status = GarmentStatus.lost;
    _changed();
  }

  // ----------------------------------------------------------------- backup

  /// Everything needed to restore the wardrobe. Images are added by the
  /// caller, because reading files is platform-specific.
  Map<String, dynamic> toBackup() => {
        'format': backupFormat,
        'version': backupVersion,
        'exportedAt': DateTime.now().toIso8601String(),
        'batchCounter': _batchCounter,
        'garments': _garments.map((g) => g.toJson()).toList(),
        'batches': _batches.map((b) => b.toJson()).toList(),
        'fits': _fits.map((f) => f.toJson()).toList(),
        'laundromats': _laundromats,
        'wears': _wearsJson(),
      };

  /// Replaces all data with a backup. Throws [FormatException] if the file
  /// isn't a FindMyFit backup, leaving the current data untouched.
  void restoreBackup(Map<String, dynamic> data) {
    if (data['format'] != backupFormat) {
      throw const FormatException('Not a FindMyFit backup');
    }
    final garments = (data['garments'] as List? ?? [])
        .map((e) => Garment.fromJson(e as Map<String, dynamic>))
        .toList();
    final batches = (data['batches'] as List? ?? [])
        .map((e) => LaundryBatch.fromJson(e as Map<String, dynamic>))
        .toList();
    // Backups from before Fit Shuffle have no fits.
    final fits = (data['fits'] as List? ?? [])
        .map((e) => SavedFit.fromJson(e as Map<String, dynamic>))
        .toList();
    final laundromats = [for (final e in data['laundromats'] as List? ?? []) e as String];
    _laundromats
      ..clear()
      ..addAll(laundromats);
    _garments
      ..clear()
      ..addAll(garments);
    _batches
      ..clear()
      ..addAll(batches);
    _fits
      ..clear()
      ..addAll(fits);
    _batchCounter = data['batchCounter'] as int? ?? _batchCounter;
    try {
      _setWears(data['wears'] as List?);
    } catch (_) {
      _setWears(null);
    }
    _changed();
  }
}
