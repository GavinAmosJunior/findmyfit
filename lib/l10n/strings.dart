import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../models/garment.dart';
import '../models/laundry_batch.dart';

/// All user-facing text, in English and Bahasa Indonesia.
///
/// Usage: `S.of(context).closet`. The language follows the app setting,
/// which defaults to the phone's language.
class S {
  final bool _id;
  final String localeName;

  const S._(this._id, this.localeName);

  static const supported = [Locale('en'), Locale('id')];

  static S of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return code == 'id' ? const S._(true, 'id') : const S._(false, 'en');
  }

  /// For words shown outside the app, like reminders: [code] is the app's
  /// language setting, 'system' for the phone's.
  static S forLanguage(String code) {
    final lang = code == 'system' ? PlatformDispatcher.instance.locale.languageCode : code;
    return lang == 'id' ? const S._(true, 'id') : const S._(false, 'en');
  }

  String _t(String en, String id) => _id ? id : en;

  bool get isIndonesian => _id;

  // ------------------------------------------------------------- navigation
  String get closet => _t('Closet', 'Lemari');

  /// "Alex's Closet", or My Closet without a name.
  String closetOf(String name) => name.isEmpty
      ? _t('My Closet', 'Lemariku')
      : isIndonesian
      ? 'Lemari $name'
      : name.toLowerCase().endsWith('s')
      ? '$name’ Closet'
      : '$name’s Closet';
  String get nameTitle => _t('What should we\ncall you?', 'Mau dipanggil\napa?');
  String get firstNameHint => _t('First name', 'Nama depan');
  String get yourName => _t('Your name', 'Namamu');
  String get addYourName => _t('Add your name', 'Tambah namamu');
  String get editYourName => _t('Tap to change your name', 'Ketuk untuk ganti nama');
  String get hamper => _t('Hamper', 'Keranjang');
  String get laundry => _t('Laundry', 'Laundry');
  String get missing => _t('Missing', 'Hilang');
  String get fits => _t('Fits', 'Gaya');
  String get settings => _t('Settings', 'Pengaturan');

  // ---------------------------------------------------------------- general
  String get cancel => _t('Cancel', 'Batal');
  String get save => _t('Save', 'Simpan');
  String get done => _t('Done', 'Selesai');
  String get undo => _t('Undo', 'Urungkan');
  String get edit => _t('Edit', 'Ubah');
  String get delete => _t('Delete', 'Hapus');
  String get search => _t('Search', 'Cari');
  String get searchClothes => _t('Search clothes', 'Cari pakaian');
  String get all => _t('All', 'Semua');
  String get favorites => _t('Favorites', 'Favorit');
  String get optional => _t('Optional', 'Opsional');

  String items(int n) => _id ? '$n item' : (n == 1 ? '1 item' : '$n items');

  String date(DateTime d) => DateFormat.MMMd(localeName).format(d);

  // ----------------------------------------------------------------- status
  String statusLabel(GarmentStatus s) {
    switch (s) {
      case GarmentStatus.closet:
        return _t('Clean', 'Bersih');
      case GarmentStatus.dirtyHamper:
        return _t('In hamper', 'Di keranjang');
      case GarmentStatus.inLaundry:
        return _t('At laundry', 'Di laundry');
      case GarmentStatus.missing:
        return _t('Missing', 'Hilang');
      case GarmentStatus.lost:
        return _t('Lost', 'Hilang');
    }
  }

  String categoryLabel(GarmentCategory c) {
    switch (c) {
      case GarmentCategory.tops:
        return _t('Tops', 'Atasan');
      case GarmentCategory.bottoms:
        return _t('Bottoms', 'Bawahan');
      case GarmentCategory.outerwear:
        return _t('Outerwear', 'Luaran');
      case GarmentCategory.shoes:
        return _t('Shoes', 'Sepatu');
      case GarmentCategory.hats:
        return _t('Hats', 'Topi');
      case GarmentCategory.bags:
        return _t('Bags', 'Tas');
      case GarmentCategory.accessories:
        return _t('Accessories', 'Aksesori');
      case GarmentCategory.watches:
        return _t('Watches', 'Jam tangan');
    }
  }

  // ----------------------------------------------------------------- closet
  String closetSummary(int clean, int hamper, int laundry) => _id
      ? '$clean bersih · $hamper di keranjang · $laundry di laundry'
      : '$clean clean · $hamper in hamper · $laundry at laundry';
  String get woreIt => _t('Wore it', 'Sudah dipakai');
  String woreItHint(String name) => _t('Wore $name — move to hamper', 'Pakai $name — pindah ke keranjang');
  String movedToHamper(String name) => _t('$name is in the hamper', '$name masuk keranjang');
  String woreCounted(String name) => _t('Wore $name', 'Memakai $name');
  String get putInHamper => _t('Put in hamper', 'Masukkan ke keranjang');
  String get addClothes => _t('Add clothes', 'Tambah pakaian');
  String get emptyClosetTitle => _t('Start your closet', 'Mulai isi lemarimu');
  String get emptyClosetBody =>
      _t('Snap a photo of each piece you send to the laundry, so you can check it comes back.',
          'Foto setiap pakaian yang kamu kirim ke laundry, supaya bisa dicek saat kembali.');
  String get noMatches => _t('No clothes match', 'Tidak ada yang cocok');
  String get noMatchesBody => _t('Try another search or filter.', 'Coba kata kunci atau filter lain.');
  String get favorite => _t('Favorite', 'Favorit');
  String get unfavorite => _t('Remove from favorites', 'Hapus dari favorit');
  String get putBackClean => _t('Put back clean', 'Kembalikan ke lemari');
  String get moveToHamper => _t('Move to hamper', 'Pindah ke keranjang');
  String removed(String name) => _t('$name deleted', '$name dihapus');
  String timesWorn(int n) => _id ? 'Dipakai $n kali' : (n == 1 ? 'Worn once' : 'Worn $n times');
  String lastWorn(String date) => _t('Last worn $date', 'Terakhir dipakai $date');
  String get neverWorn => _t('Not worn yet', 'Belum pernah dipakai');
  String get brand => _t('Brand', 'Merek');
  String get notes => _t('Notes', 'Catatan');
  String get category => _t('Category', 'Kategori');
  String get name => _t('Name', 'Nama');

  // ------------------------------------------------------- leaving a form
  String get discardPieceTitle => _t('Discard this piece?', 'Buang pakaian ini?');
  String get discardPieceBody =>
      _t('The photo and details you entered will be lost.', 'Foto dan detail yang kamu isi akan hilang.');
  String get discardChangesTitle => _t('Discard your changes?', 'Buang perubahanmu?');
  String get discard => _t('Discard', 'Buang');
  String get keepEditing => _t('Keep editing', 'Lanjut mengisi');

  // ------------------------------------------------------------ fit shuffle
  String get fitShuffle => 'Fit Shuffle';
  String get shuffle => _t('Shuffle', 'Acak');
  String get saveFit => _t('Save fit', 'Simpan fit');
  String get unsaveFit => _t('Remove saved fit', 'Hapus fit tersimpan');
  String get savedFits => _t('Saved fits', 'Fit tersimpan');
  String lockRail(String rail) => _t('Lock $rail', 'Kunci $rail');
  String unlockRail(String rail) => _t('Unlock $rail', 'Buka kunci $rail');
  String get shuffleEmptyTitle => _t('Not enough clean clothes', 'Pakaian bersih belum cukup');
  String get shuffleEmptyBody => _t(
      'Fit Shuffle mixes your clean tops and bottoms. Have at least one of each in the closet.',
      'Fit Shuffle memadukan atasan dan bawahan yang bersih. Butuh minimal satu dari masing-masing di lemari.');
  String get fitNotReady =>
      _t('Some pieces in that fit aren’t clean right now', 'Ada pakaian di fit itu yang belum bersih');

  // ----------------------------------------------------------------- hamper
  String get emptyHamperTitle => _t('Hamper is empty', 'Keranjang kosong');
  String get emptyHamperBody =>
      _t('Tap “Wore it” on clothes in your closet and they land here.',
          'Ketuk “Sudah dipakai” di lemari, pakaiannya akan masuk ke sini.');
  String hamperSubtitle(int total, int selected) => _id
      ? '$total item kotor · $selected dipilih'
      : '$total dirty ${total == 1 ? 'item' : 'items'} · $selected selected';
  String get selectAll => _t('Select all', 'Pilih semua');
  String get selectNone => _t('Select none', 'Batal pilih');
  String dropOff(int n) => _id ? 'Antar $n item' : 'Drop off ${items(n)}';
  String get selectToSend => _t('Select clothes to drop off', 'Pilih pakaian untuk diantar');
  String dropOffTitle(int number) => _t('Drop off load $number', 'Antar cucian $number');
  String get laundromat => _t('Laundromat', 'Tempat laundry');
  String get laundromatOptional => _t('Laundromat (optional)', 'Tempat laundry (opsional)');
  String get laundromatHint => _t('Sparkle Clean', 'Laundry Bersih Jaya');
  String get loadNickname => _t('Name this load (optional)', 'Nama cucian (opsional)');
  String get loadNicknameHint => _t('Bedsheets, work shirts…', 'Sprei, kemeja kerja…');
  String atPlace(String place) => _t('at $place', 'di $place');
  String get change => _t('Change', 'Ubah');
  String droppedOff(String load, int n) => _id ? '$load diantar · $n item' : '$load dropped off · ${items(n)}';
  String get editLoad => _t('Edit load', 'Ubah cucian');

  /// "Load 3", or its nickname when it has one.
  String loadName(LaundryBatch b) => b.hasNickname ? b.nickname!.trim() : loadNo(b.number);
  String loadNo(int n) => _t('Load $n', 'Cucian $n');

  /// "at Sparkle Clean · Sent Nov 18", or just the date with no place.
  String loadLine(LaundryBatch b) => [
        if (b.laundromatName.isNotEmpty) atPlace(b.laundromatName),
        sentOn(date(b.createdAt)),
      ].join(' · ');
  String get swipePutBack => _t('Put back', 'Kembalikan');
  String putBackHint(String name) => _t('Put $name back in the closet', 'Kembalikan $name ke lemari');

  // ---------------------------------------------------------------- laundry
  String get emptyLaundryTitle => _t('Nothing at the laundry', 'Tidak ada di laundry');
  String get emptyLaundryBody =>
      _t('When you send clothes from the hamper, check them off here as they come back.',
          'Saat kamu kirim pakaian dari keranjang, centang di sini ketika kembali.');
  String get atLaundryNow => _t('At the laundry now', 'Sedang di laundry');
  String get history => _t('History', 'Riwayat');
  String sentOn(String date) => _t('Sent $date', 'Dikirim $date');
  String backCount(int back, int total) => _id ? '$back dari $total kembali' : '$back of $total back';
  String get checkReturn => _t('Check what came back', 'Cek yang sudah kembali');
  String get tickAsBack => _t('Tick each piece as it comes back', 'Centang tiap pakaian yang sudah kembali');
  String get allBack => _t('All back', 'Semua kembali');
  String stampMissing(int n) => _t('$n missing', '$n hilang');
  String ticketNo(String code) => _t('No. $code', 'No. $code');
  String get finishReturn => _t('Finish check', 'Selesai cek');
  String get finishAllBackTitle => _t('Everything came back', 'Semua sudah kembali');
  String finishMissingTitle(int n) =>
      _id ? '$n item belum kembali' : '$n ${n == 1 ? 'piece hasn’t' : 'pieces haven’t'} come back';
  String finishMissingBody(int n) => _id
      ? 'Pakaian itu akan dipindah ke Hilang supaya bisa kamu tanyakan ke laundry.'
      : '${n == 1 ? 'It’ll' : 'They’ll'} move to Missing so you can follow up with the laundromat.';
  String get finishAllBackBody => _t('All clothes go back to your closet.', 'Semua pakaian kembali ke lemari.');
  String get keepChecking => _t('Keep checking', 'Lanjut cek');
  String get moveToMissing => _t('Move to Missing', 'Pindah ke Hilang');
  String get cancelBatch => _t('Cancel this load', 'Batalkan cucian ini');
  String get cancelBatchTitle => _t('Cancel this load?', 'Batalkan cucian ini?');
  String get cancelBatchBody =>
      _t('The clothes go back to your hamper.', 'Pakaiannya kembali ke keranjang.');
  String get keepBatch => _t('Keep load', 'Simpan cucian');
  /// [stillMissing] counts pieces not found since, so history stays true
  /// after "Found it".
  String historySummary(int sent, int stillMissing) {
    final back = sent - stillMissing;
    if (_id) return '$sent dikirim · $back kembali${stillMissing > 0 ? ' · $stillMissing hilang' : ''}';
    return '$sent sent · $back back${stillMissing > 0 ? ' · $stillMissing missing' : ''}';
  }

  // ---------------------------------------------------------------- missing
  String get missingSubtitle => _t('Didn’t come back from the laundry', 'Belum kembali dari laundry');
  String get emptyMissingTitle => _t('Everything’s accounted for', 'Semua lengkap');
  String get emptyMissingBody =>
      _t('Clothes that don’t come back from the laundry show up here.',
          'Pakaian yang tidak kembali dari laundry akan muncul di sini.');
  String get foundIt => _t('Found it', 'Sudah ketemu');
  String get lostForGood => _t('Stop looking', 'Berhenti mencari');
  String lostTitle(String name) => _t('Stop looking for $name?', 'Berhenti mencari $name?');
  String get lostBody => _t('It moves to Lost, out of your closet. If it turns up, bring it back.',
      'Pindah ke Hilang, keluar dari lemari. Kalau ketemu, kembalikan kapan saja.');
  String get lostSection => _t('Lost', 'Hilang');
  String get bringBack => _t('It turned up', 'Ketemu lagi');
  String missingFrom(String place) => _t('Missing from $place', 'Hilang dari $place');
  String get askHint => _t('Tap to ask the laundromat', 'Ketuk untuk tanya ke laundry');
  String foundMessage(String name) => _t('$name is back in your closet', '$name kembali ke lemari');

  String get askLaundromat => _t('Ask the laundromat', 'Tanya ke laundry');
  /// [place] may be empty when the load has no laundromat set.
  String askMessage(String place, List<String> names) {
    final hi = place.isEmpty ? (_id ? 'Halo' : 'Hi') : (_id ? 'Halo $place' : 'Hi $place');
    return _askMessage(hi, names);
  }

  String _askMessage(String hi, List<String> names) => _id
      ? '$hi, pakaian berikut belum kembali dari laundry saya:\n${names.map((n) => '• $n').join('\n')}\nMohon dicek ya, terima kasih!'
      : names.length == 1
          ? '$hi, this item didn’t come back with my laundry:\n• ${names.single}\nCould you check for it? Thank you!'
          : '$hi, these items didn’t come back with my laundry:\n${names.map((n) => '• $n').join('\n')}\nCould you check for them? Thank you!';

  // -------------------------------------------------------------------- add
  String get takePhoto => _t('Take photo', 'Ambil foto');
  String get choosePhotos => _t('Choose photos', 'Pilih foto');
  String get addPhoto => _t('Add photo', 'Tambah foto');
  String get changePhoto => _t('Change photo', 'Ganti foto');
  String get close => _t('Close', 'Tutup');
  String get flash => _t('Flash', 'Lampu kilat');
  String get switchCamera => _t('Switch camera', 'Ganti kamera');
  String get cameraHint => _t('Lay one piece flat', 'Letakkan satu pakaian rata');
  String get nameHint => _t('Blue denim jacket', 'Jaket denim biru');
  String get nameRequired => _t('Give it a name', 'Beri nama dulu');
  String get alreadyDirty => _t('It’s dirty — put in hamper', 'Kotor — masukkan ke keranjang');
  String get add => _t('Add', 'Tambah');
  String get addAndNext => _t('Add and next', 'Tambah lalu lanjut');
  String addedCount(int n) => _id ? '$n ditambahkan' : '$n added';
  String added(String name) => _t('$name added', '$name ditambahkan');
  String queueProgress(int current, int total) => _id ? 'Foto $current dari $total' : 'Photo $current of $total';
  String get liftingOut => _t('Lifting out…', 'Memisahkan…');
  String get cameraWhy => _t(
      'FindMyFit uses the camera to photograph each piece and lift it off the background. Your photos stay on your phone.',
      'FindMyFit memakai kamera untuk memotret tiap pakaian dan memisahkan latarnya. Fotomu tetap di ponselmu.');
  String get cameraOffTitle => _t('Camera is off', 'Kamera mati');
  String get cameraOffBody => _t(
      'Allow camera access in Settings to snap your clothes. You can still pick photos from your library.',
      'Izinkan akses kamera di Pengaturan untuk memotret pakaian. Kamu tetap bisa memilih foto dari galeri.');
  String get openSettings => _t('Open Settings', 'Buka Pengaturan');
  String get noPieceTitle => _t('No piece found', 'Pakaian tidak ditemukan');
  String get noPieceBody => _t('Try a plain background and good light, with one piece in the frame.',
      'Coba latar polos dan cahaya terang, dengan satu pakaian di foto.');
  String get useAsIs => _t('Use as is', 'Pakai apa adanya');
  String get rotate => _t('Rotate', 'Putar');
  String get library => _t('Library', 'Galeri');
  String get cutoutLabel => _t('Cutout', 'Potong');
  String get showOriginal => _t('Show original photo', 'Tampilkan foto asli');
  String get showCutout => _t('Remove background', 'Hapus latar');
  String get cutoutFailed => _t('Background removal didn’t work on this phone. The photo is kept as is.',
      'Penghapus latar tidak berjalan di ponsel ini. Foto tetap dipakai apa adanya.');
  String get cutoutNotReady => _t('Background removal is still getting ready on this phone. Try again in a minute.',
      'Penghapus latar belum siap di ponsel ini. Coba lagi sebentar lagi.');
  String get noCutout => _t('Couldn’t find the clothes in this photo. Try a plain surface.',
      'Pakaian tidak terdeteksi di foto ini. Coba alas polos.');
  // --------------------------------------------------------------- wardrobe
  String get viewGrid => _t('Grid', 'Grid');
  String get viewWardrobe => _t('Wardrobe', 'Lemari');
  String get awayHint => _t('Dashed hanger: not in the wardrobe now', 'Gantungan putus-putus: sedang tidak di lemari');
  String inWardrobe(int home, int total) => _id ? '$home dari $total di lemari' : '$home of $total in the wardrobe';
  String get nothingHere => _t('Nothing here yet', 'Belum ada di sini');
  String get nothingHereBody =>
      _t('Add a piece and pick this category, and it shows up here.', 'Tambah pakaian dengan kategori ini, nanti muncul di sini.');

  // ------------------------------------------------------------ fit rails
  String get railsTitle => _t('Rails', 'Rak');
  String get railsHint => _t('Tops and bottoms are always on. Turn on more to build a full outfit.',
      'Atasan dan bawahan selalu tampil. Nyalakan yang lain untuk satu tampilan lengkap.');
  String get extras => _t('Extras', 'Pelengkap');
  String get none => _t('None', 'Tidak ada');
  String noneOf(String what) => _t('No ${what.toLowerCase()}', 'Tanpa ${what.toLowerCase()}');
  String get customizeRails => _t('Choose rails', 'Pilih rak');
  String get savedFit => _t('Saved fit', 'Fit tersimpan');
  String get myFit => _t('My fit', 'Gayaku');
  String get savedFitsEmpty => _t('Tap the heart under the rails to keep a fit you like.',
      'Ketuk ikon hati di bawah rak untuk menyimpan fit yang kamu suka.');
  String get keepWhenShuffling => _t('Keep when shuffling', 'Tetap saat diacak');
  String choose(String what) => _t('Choose ${what.toLowerCase()}', 'Pilih ${what.toLowerCase()}');
  String get share => _t('Share', 'Bagikan');
  String get shareFit => _t('Share fit', 'Bagikan gaya');
  String get saveToPhotos => _t('Save to Photos', 'Simpan ke Foto');
  String get savedToPhotos => _t('Saved to Photos', 'Tersimpan di Foto');
  String get saveToPhotosFailed => _t('Couldn’t save the picture. Check that FindMyFit may add to Photos.',
      'Gagal menyimpan gambar. Cek izin FindMyFit untuk menambah ke Foto.');
  String get showOnRails => _t('Show on rails', 'Tampilkan di rak');
  String get removeFit => _t('Remove fit', 'Hapus fit');
  String get shareFailed => _t('Couldn’t share the picture. Try again.', 'Gagal membagikan gambar. Coba lagi.');

  String get addFromGallery => _t('Add from gallery', 'Tambah dari galeri');
  String get editGarment => _t('Edit clothes', 'Ubah pakaian');

  // ---------------------------------------------------------------- widgets
  String get todaysFit => _t('Today’s fit', 'Gaya hari ini');
  String get anotherFit => _t('Show another fit', 'Tampilkan gaya lain');
  String get atTheLaundry => _t('At the laundry', 'Di laundry');
  String moreLoads(int n) => _t('+$n more', '+$n lagi');

  // --------------------------------------------------------- all cutouts
  String get photos => _t('Photos', 'Foto');
  String get removeBackgrounds => _t('Remove backgrounds', 'Hapus latar foto');
  String cutoutAllCount(int n) => _id
      ? '$n foto bisa dibuat rapi'
      : (n == 1 ? '1 photo can get the clean look' : '$n photos can get the clean look');
  String get cutoutAllNone => _t('Every photo has the clean look', 'Semua foto sudah rapi');
  String cutoutAllProgress(int i, int n) => _id ? 'Memproses $i dari $n…' : 'Working on $i of $n…';
  String cutoutAllTitle(int n) =>
      _id ? 'Hapus latar dari $n foto?' : (n == 1 ? 'Remove the background from 1 photo?' : 'Remove backgrounds from $n photos?');
  String get cutoutAllBody => _t(
      'Each piece is lifted onto a clean backdrop, like a product photo. The original photos are replaced.',
      'Setiap pakaian dipindah ke latar bersih, seperti foto produk. Foto asli akan diganti.');
  String cutoutAllDone(int done, int skipped) {
    if (_id) return skipped == 0 ? '$done foto diperbarui' : '$done foto diperbarui · $skipped tidak terdeteksi';
    final updated = done == 1 ? '1 photo updated' : '$done photos updated';
    return skipped == 0 ? updated : '$updated · $skipped had no clear piece';
  }

  String get photosFooter => _t('The first time needs internet, to download Google’s background remover.',
      'Pertama kali butuh internet, untuk mengunduh penghapus latar dari Google.');
  String get photoError => _t('Couldn’t open the camera or photos. Check app permissions.',
      'Tidak bisa membuka kamera atau galeri. Cek izin aplikasi.');

  // --------------------------------------------------------------- insights
  String get insights => _t('Insights', 'Wawasan');
  String statWorn(int n) => _id ? 'kali dipakai' : (n == 1 ? 'time worn' : 'times worn');
  String statLoads(int n) => _id ? 'cucian' : (n == 1 ? 'load' : 'loads');
  String get statMissing => _t('missing', 'hilang');
  String get mostWorn => _t('Most worn', 'Paling sering dipakai');
  String notWornIn(int days) => _t('Not worn in $days days', 'Belum dipakai $days hari');
  String get wornByKind => _t('Worn by kind', 'Dipakai per jenis');
  String get insightsEmptyTitle => _t('Nothing to show yet', 'Belum ada apa-apa');
  String get insightsEmptyBody => _t('Tap the hamper on what you wear, and this month shows up here.',
      'Ketuk keranjang di pakaian yang kamu pakai, lalu bulan ini muncul di sini.');
  String get wornTipTitle => _t('Wore it?', 'Sudah dipakai?');
  String get wornTipBody => _t('Tap the hamper and it waits there until laundry day.',
      'Ketuk keranjang, lalu ia menunggu di sana sampai hari laundry.');

  // -------------------------------------------------------------- reminders
  String pieces(int n) => _id ? '$n pakaian' : (n == 1 ? '1 piece' : '$n pieces');
  String days(int n) => _id ? '$n hari' : (n == 1 ? '1 day' : '$n days');
  String get reminders => _t('Reminders', 'Pengingat');
  String get pickUpReminders => _t('Pick-up reminders', 'Pengingat ambil cucian');
  String get pickUpRemindersFooter => _t('A nudge when a load has been at the laundromat this long.',
      'Pengingat saat cucian sudah selama ini di laundry.');
  String get remindAfter => _t('Remind me after', 'Ingatkan setelah');
  String get missingReminders => _t('Missing pieces', 'Pakaian hilang');
  String get missingRemindersHint => _t('The day after a check, if something’s still missing',
      'Sehari setelah cek, kalau masih ada yang hilang');
  String get hamperReminders => _t('Full hamper', 'Keranjang penuh');
  String hamperRemindersHint(int n) =>
      _t('In the evening, when $n or more pieces are waiting', 'Sore hari, saat $n pakaian atau lebih menunggu');
  String get notificationsOff => _t('Notifications are off for FindMyFit', 'Notifikasi FindMyFit mati');
  String get knowWhenTitle => _t('Know when to\npick up', 'Tahu kapan\nmengambil');
  String get knowWhenBody => _t(
      'A gentle reminder when a load has been at the laundromat a while, so you check what came back.',
      'Pengingat saat cucian sudah lama di laundry, supaya kamu cek yang kembali.');
  String get pickUpTitle => _t('Ready to pick up?', 'Siap diambil?');
  String pickUpBody(String load, String place, int n) => _id
      ? '$load sudah ${days(n)} di ${place.isEmpty ? 'laundry' : place}. Cek yang kembali.'
      : '$load has been at ${place.isEmpty ? 'the laundry' : place} for ${days(n)}. Check what comes back.';
  String missingReminderTitle(int n) => _t('${pieces(n)} missing', '${pieces(n)} hilang');
  String missingReminderBody(String what, String load) => _t(
      '$what didn’t come back from $load. Ask the laundromat?', '$what belum kembali dari $load. Tanya ke laundry?');
  String get hamperReminderTitle => _t('Laundry day?', 'Waktunya laundry?');
  String hamperReminderBody(int n) => _t('$n pieces are waiting in the hamper.', '$n pakaian menunggu di keranjang.');

  // ------------------------------------------------------------ laundromats
  String get laundromats => _t('Laundromats', 'Tempat laundry');
  String get laundromatsFooter => _t('Pick one when you drop off a load. Missing pieces are counted per place.',
      'Pilih saat mengantar cucian. Pakaian hilang dihitung per tempat.');
  String get addLaundromat => _t('Add laundromat', 'Tambah tempat laundry');
  String get noLoadsYet => _t('No loads yet', 'Belum ada cucian');
  String placeSummary(int loads, int missing) => _id
      ? '$loads cucian · ${missing == 0 ? 'tidak ada yang hilang' : '$missing hilang'}'
      : '$loads ${loads == 1 ? 'load' : 'loads'} · ${missing == 0 ? 'nothing missing' : '$missing missing'}';

  // --------------------------------------------------------------- settings
  String get appearance => _t('Appearance', 'Tampilan');
  String get light => _t('Light', 'Terang');
  String get dark => _t('Dark', 'Gelap');
  String get language => _t('Language', 'Bahasa');
  String get systemLanguage => _t('Same as phone', 'Sama dengan ponsel');
  String get backup => _t('Backup', 'Cadangan');
  String get backupFooter =>
      _t('Your clothes and photos are saved only on this phone. Export a backup file to keep them safe.',
          'Pakaian dan foto hanya tersimpan di ponsel ini. Ekspor file cadangan agar tetap aman.');
  String get exportBackup => _t('Export backup', 'Ekspor cadangan');
  String get importBackup => _t('Import backup', 'Impor cadangan');
  String get importTitle => _t('Replace everything with this backup?', 'Ganti semua data dengan cadangan ini?');
  String importBody(int n) => _id
      ? 'Cadangan berisi $n pakaian. Data di ponsel ini akan diganti dan tidak bisa dikembalikan.'
      : 'The backup has ${items(n)}. Everything on this phone will be replaced, and this can’t be undone.';
  String get replace => _t('Replace', 'Ganti');
  String get importDone => _t('Backup restored', 'Cadangan dipulihkan');
  String get importFailedTitle => _t('Can’t read this backup', 'Cadangan tidak bisa dibaca');
  String get importFailedBody => _t(
      'The file is damaged or isn’t a FindMyFit backup. Nothing in your closet was changed.',
      'File rusak atau bukan cadangan FindMyFit. Tidak ada yang berubah di lemarimu.');
  String get ok => 'OK';
  String get exportFailed => _t('Couldn’t export the backup. Try again.', 'Gagal mengekspor cadangan. Coba lagi.');
  String get about => _t('About', 'Tentang');
  String get aboutBody =>
      _t('FindMyFit helps you check that everything you send to the laundry comes back.',
          'FindMyFit membantu memastikan semua pakaian yang kamu kirim ke laundry kembali.');

  // ------------------------------------------------------------------- help
  String get help => _t('Help', 'Bantuan');
  String get searchHelp => _t('Search help', 'Cari bantuan');
  String get commonQuestions => _t('Common questions', 'Pertanyaan umum');
  String get stillStuck => _t('Still stuck?', 'Masih bingung?');
  String get helpNoMatch => _t('Nothing about that yet. Try another word, or send us a note.',
      'Belum ada tentang itu. Coba kata lain, atau kirim masukan.');
  List<(String, String)> get helpTopics => _id
      ? const [
          ('Kenapa latar fotoku tidak hilang?',
              'Pakai lantai atau kasur polos dengan cahaya terang, satu pakaian per foto. Latar bermotif membuatnya lebih sulit. Di iPhone, fitur ini butuh iOS 17 atau lebih baru.'),
          ('Bagaimana cara memindahkan ke ponsel baru?',
              'Di Pengaturan, ketuk Ekspor cadangan dan simpan filenya. Di ponsel baru, pasang FindMyFit lalu ketuk Impor cadangan dan pilih file itu. Fotomu ikut pindah.'),
          ('Apa arti “Hilang”?',
              'Pakaian yang tidak dicentang saat kamu cek cucian. Pakaian itu tetap di Hilang sampai kamu ketuk Sudah ketemu, atau Berhenti mencari.'),
          ('Bagaimana cara menghapus pakaian contoh?',
              'Di Pengaturan, di bagian Memulai, ketuk Hapus pakaian contoh. Pakaianmu sendiri tetap ada.'),
          ('Apakah fotoku diunggah?',
              'Tidak. Pakaian dan fotomu tersimpan di ponsel ini saja. Semuanya baru keluar kalau kamu sendiri membagikan foto atau cadangan.'),
        ]
      : const [
          ('Why didn’t the background lift away?',
              'Use a plain floor or bed in good light, with one piece in the photo. Busy patterns behind it make it harder. On iPhone it needs iOS 17 or later.'),
          ('How do I move to a new phone?',
              'In Settings, tap Export backup and save the file. On the new phone, install FindMyFit, tap Import backup and pick that file. Your photos come along.'),
          ('What does “Missing” mean?',
              'A piece you didn’t tick when you checked a load. It stays in Missing until you tap Found it, or Stop looking.'),
          ('How do I remove the sample clothes?',
              'In Settings, under Getting started, tap Remove sample clothes. Your own clothes stay.'),
          ('Are my photos uploaded?',
              'No. Your clothes and photos are kept on this phone only. They leave it only when you share a picture or a backup yourself.'),
        ];

  // --------------------------------------------------------------- feedback
  String get sendFeedback => _t('Send feedback', 'Kirim masukan');
  String get send => _t('Send', 'Kirim');
  List<String> get feedbackKinds => _id ? const ['Ide', 'Masalah', 'Lainnya'] : const ['Idea', 'Problem', 'Other'];
  String get feedbackHint => _t('What’s on your mind?', 'Apa yang ingin kamu sampaikan?');
  String get addScreenshot => _t('Add a screenshot (optional)', 'Tambah tangkapan layar (opsional)');
  String get feedbackFooter => _t(
      'Send opens your phone’s share menu, so you choose how it goes. Only this note and the screenshot are included, never your closet or photos.',
      'Kirim membuka menu bagikan di ponselmu, jadi kamu yang memilih caranya. Hanya catatan ini dan tangkapan layarnya yang ikut, bukan lemari atau fotomu.');
  String get feedbackThanks => _t('Thanks for the note', 'Terima kasih atas masukannya');
  String get feedbackFailed => _t('Couldn’t open the share menu. Try again.', 'Gagal membuka menu bagikan. Coba lagi.');
  String get discardFeedbackTitle => _t('Discard this note?', 'Buang catatan ini?');

  // ------------------------------------------------------- privacy and terms
  String get privacyPolicy => _t('Privacy Policy', 'Kebijakan Privasi');
  String get termsOfUse => _t('Terms of Use', 'Ketentuan Penggunaan');
  String get legalUpdated => _t('Updated 23 December 2026', 'Diperbarui 23 Desember 2026');
  List<(String, String)> get privacySections => _id
      ? const [
          ('Data tetap di ponselmu',
              'Pakaian, foto, cucian, dan gaya tersimpan di ponselmu. FindMyFit tidak punya akun dan tidak punya server. Tidak ada iklan dan tidak ada pelacakan.'),
          ('Kamera dan foto',
              'Kamera dan galeri dipakai hanya untuk foto pakaianmu. Pemisahan latar dilakukan di ponselmu. Di Android, Google Play mengunduh alatnya saat pertama kali.'),
          ('Yang kamu bagikan',
              'Gambar gaya, pesan ke laundry, masukan, dan file cadangan hanya keluar saat kamu membagikannya, ke tempat yang kamu pilih. File cadangan berisi foto pakaianmu.'),
          ('Pengingat', 'Pengingat dibuat oleh ponselmu sendiri. Tidak ada yang dikirim ke mana pun.'),
          ('Menghapus data', 'Hapus aplikasi dari ponselmu, dan data di dalamnya ikut terhapus.'),
          ('Pertanyaan', 'Hubungi kami lewat Kirim masukan di Pengaturan.'),
        ]
      : const [
          ('Your data stays on your phone',
              'Your clothes, photos, loads and saved fits are stored on your phone. FindMyFit has no accounts and no server. There are no ads and no tracking.'),
          ('Camera and photos',
              'The camera and library are used only for photos of your clothes. Lifting a piece off its background happens on your phone. On Android, Google Play downloads the tool for it the first time.'),
          ('What you share',
              'Pictures of a fit, notes to a laundromat, feedback and backup files leave your phone only when you share them, to the place you pick. A backup file includes the photos of your clothes.'),
          ('Reminders', 'Reminders are set by your phone itself. Nothing is sent anywhere.'),
          ('Deleting your data', 'Delete the app from your phone, and the data in it goes too.'),
          ('Questions', 'Reach us through Send feedback in Settings.'),
        ];
  List<(String, String)> get termsSections => _id
      ? const [
          ('Pakai FindMyFit', 'FindMyFit membantu mencatat pakaian dan cucianmu. Aplikasi ini disediakan apa adanya.'),
          ('Kontenmu', 'Foto dan nama yang kamu tambahkan tetap milikmu.'),
          ('Laundry',
              'FindMyFit tidak berafiliasi dengan laundry mana pun dan tidak bertanggung jawab atas pakaian yang hilang.'),
          ('Perubahan', 'Ketentuan ini bisa diperbarui. Kami akan memberi tahu di aplikasi.'),
        ]
      : const [
          ('Using FindMyFit', 'FindMyFit helps you keep track of your clothes and laundry. It is provided as is.'),
          ('Your content', 'The photos and names you add stay yours.'),
          ('Laundromats', 'FindMyFit isn’t tied to any laundromat and isn’t responsible for lost clothes.'),
          ('Changes', 'These terms may be updated. We’ll let you know in the app.'),
        ];

  // ----------------------------------------------------------------- launch
  String get tagline => _t('Every piece, accounted for.', 'Setiap pakaian, selalu terlacak.');

  // ---------------------------------------------------------------- welcome
  String get welcomeTitle => _t('Never lose clothes\nto the laundry again', 'Tak ada lagi baju\nhilang di laundry');
  String get welcomeBody => _t(
      'FindMyFit knows where every piece you own is: in your closet, in the hamper, or at the laundromat. And it tells you when something doesn’t come back.',
      'FindMyFit tahu di mana tiap pakaianmu: di lemari, di keranjang, atau di laundry. Dan memberi tahu saat ada yang tidak kembali.');
  String get continueLabel => _t('Continue', 'Lanjut');
  String get skip => _t('Skip', 'Lewati');
  String get stepAddTitle => _t('Snap your clothes', 'Foto pakaianmu');
  String get stepAddBody => _t('Your whole closet, on your phone.', 'Seluruh lemarimu, di ponselmu.');
  String get stepFitTitle => _t('Pick an outfit', 'Pilih gaya');
  String get stepFitBody => _t('Shuffle what’s clean.', 'Acak yang bersih.');
  String get stepWearTitle => _t('Wear it', 'Pakai');
  String get stepWearBody => _t('It waits in the hamper.', 'Ia menunggu di keranjang.');
  String get stepCheckTitle => _t('See what comes back', 'Cek yang kembali');
  String get stepCheckBody => _t('Missing pieces get flagged.', 'Yang hilang langsung ditandai.');
  String get tryTitle => _t('Try it with sample clothes', 'Coba dengan pakaian contoh');
  String get tryBody => _t(
      'We’ll fill your closet with a few pieces, some in the hamper and a load at the laundry, so you can try everything. Remove them anytime.',
      'Lemarimu akan diisi beberapa pakaian, ada yang di keranjang dan satu cucian di laundry, supaya kamu bisa mencoba semuanya. Hapus kapan saja.');
  String get useSamples => _t('Use sample clothes', 'Pakai pakaian contoh');
  String get startEmpty => _t('Start with an empty closet', 'Mulai dengan lemari kosong');
  String get sampleLaundromat => _t('Sparkle Laundry', 'Laundry Kilat');
  String get samplesAdded =>
      _t('Clear samples in Settings', 'Hapus contoh di Pengaturan');
  String get open => _t('Open', 'Buka');
  String get sortBy => _t('Sort', 'Urutkan');
  String get sortMine => _t('My order', 'Urutanku');
  String get sortNewest => _t('Newest', 'Terbaru');
  String get sortOldest => _t('Oldest', 'Terlama');
  String get sortName => _t('Name', 'Nama');
  String get dragHint => _t('Hold a piece, then drag it', 'Tahan, lalu geser');
  String get retake => _t('Retake', 'Foto ulang');
  String get allClear => _t('All clear', 'Sudah bersih');
  String get removeSamples => _t('Remove sample clothes', 'Hapus pakaian contoh');
  String get samplesRemoved => _t('Sample clothes removed', 'Pakaian contoh dihapus');
  String get gettingStarted => _t('Getting started', 'Memulai');
  String get showWelcome => _t('Show welcome again', 'Tampilkan sambutan lagi');
  String get showWelcomeHint => _t('Sample clothes are reset. Tip: hold the Settings button in Closet to do this in one step.',
      'Pakaian contoh diatur ulang. Tips: tahan tombol Pengaturan di Lemari untuk langsung melakukannya.');
}
