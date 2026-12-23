// Screens FindMyFit needs that aren't built yet, drawn as design mockups
// with the app's own theme, icons and pieces, so the exported set covers
// the whole app. Rendered by render_test.dart next to the real screens.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:smart_laundry_tracker/models/garment.dart';
import 'package:smart_laundry_tracker/theme/app_icons.dart';
import 'package:smart_laundry_tracker/theme/app_theme.dart';
import 'package:smart_laundry_tracker/widgets/fit_collage.dart';
import 'package:smart_laundry_tracker/widgets/garment_image.dart';
import 'package:smart_laundry_tracker/widgets/grouped_section.dart';
import 'package:smart_laundry_tracker/widgets/pill.dart';

/// One designed screen: after how many real screens it goes, its label,
/// whether the status bar is white on it, and how to draw it.
typedef Mockup = ({int after, String name, bool lightChrome, Widget Function(bool id) build});

Garment _piece(String asset, String name, GarmentCategory c) => Garment(
      id: asset,
      name: name,
      category: c,
      imageUrl: 'data:image/png;base64,${base64Encode(File('assets/samples/$asset.png').readAsBytesSync())}',
    );

String _t(bool id, String en, String idn) => id ? idn : en;

final List<Mockup> mockups = [
  (after: 0, name: 'Launch', lightChrome: false, build: (id) => _Launch(id)),
  (after: 7, name: 'Permission · Camera', lightChrome: false, build: (id) => _CameraPermission(id)),
  (after: 7, name: 'Permission · Notifications', lightChrome: false, build: (id) => _NotifyPermission(id)),
  (after: 8, name: 'Tip · Wore it', lightChrome: false, build: (id) => _Tip(id)),
  (after: 16, name: 'Add · Camera', lightChrome: true, build: (id) => _Camera(id)),
  (after: 16, name: 'Add · Lifting out', lightChrome: false, build: (id) => _Lifting(id, failed: false)),
  (after: 16, name: 'Add · No piece found', lightChrome: false, build: (id) => _Lifting(id, failed: true)),
  (after: 16, name: 'Add · Camera off', lightChrome: false, build: (id) => _CameraOff(id)),
  (after: 20, name: 'Share · Story picture', lightChrome: false, build: (id) => _Story(id)),
  (after: 25, name: 'Notification · Pick-up reminder', lightChrome: true, build: (id) => _LockScreen(id)),
  (after: 25, name: 'Insights', lightChrome: false, build: (id) => _Insights(id)),
  (after: 27, name: 'Settings · Help', lightChrome: false, build: (id) => _Help(id)),
  (after: 27, name: 'Settings · Send feedback', lightChrome: false, build: (id) => _Feedback(id)),
  (after: 27, name: 'Settings · Reminders', lightChrome: false, build: (id) => _Reminders(id)),
  (after: 27, name: 'Settings · Laundromats', lightChrome: false, build: (id) => _Laundromats(id)),
  (after: 27, name: 'Settings · Privacy Policy', lightChrome: false, build: (id) => _Legal(id, privacy: true)),
  (after: 27, name: 'Settings · Terms of Use', lightChrome: false, build: (id) => _Legal(id, privacy: false)),
  (after: 27, name: 'Error · Backup can’t be read', lightChrome: false, build: (id) => _BackupError(id)),
  (after: 27, name: 'Account · Sign in', lightChrome: false, build: (id) => _SignIn(id)),
  (after: 27, name: 'Account · Email', lightChrome: false, build: (id) => _Email(id)),
  (after: 27, name: 'Account · Check your email', lightChrome: false, build: (id) => _Code(id)),
  (after: 27, name: 'Account · Signed in', lightChrome: false, build: (id) => _SignedIn(id)),
  (after: 27, name: 'Account · Backup & sync', lightChrome: false, build: (id) => _Sync(id)),
  (after: 27, name: 'Account · Delete account', lightChrome: false, build: (id) => _DeleteAccount(id)),
  (after: 27, name: 'Premium · FindMyFit Plus', lightChrome: false, build: (id) => _Plus(id)),
  (after: 27, name: 'Premium · Welcome to Plus', lightChrome: false, build: (id) => _ThankYou(id)),
  (after: 27, name: 'Premium · Manage Plus', lightChrome: false, build: (id) => _ManagePlus(id)),
  (after: 27, name: 'Home Screen · Widgets', lightChrome: true, build: (id) => _HomeScreen(id)),
];

// ------------------------------------------------------------ helpers

Widget _logo(BuildContext context, double size) => Image.asset(
      Theme.of(context).brightness == Brightness.dark ? 'assets/brand/logo_mark_dark.png' : 'assets/brand/logo_mark.png',
      width: size,
      height: size,
    );

bool _isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

/// The app icon as the system shows it: the dark one in dark mode.
Widget _appIcon(BuildContext context, double size) => ClipRSuperellipse(
      borderRadius: BorderRadius.circular(size * 0.235),
      child: Image.asset(_isDark(context) ? 'assets/brand/app_icon_dark.png' : 'assets/brand/app_icon.png', width: size, height: size),
    );

/// The wallpaper behind the Lock Screen and Home Screen, by day or night.
BoxDecoration _wallpaper(BuildContext context) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: _isDark(context)
            ? const [Color(0xFF0B1220), Color(0xFF231C38), Color(0xFF3B2A33)]
            : const [Color(0xFF6F86A8), Color(0xFFB9A9C9), Color(0xFFE8C9B5)],
      ),
    );

/// A centred explainer: icon, title, body, then the buttons at the foot.
class _Explainer extends StatelessWidget {
  final Widget art;
  final String title;
  final String body;
  final String primary;
  final String? secondary;
  final Widget? extra;

  const _Explainer({required this.art, required this.title, required this.body, required this.primary, this.secondary, this.extra});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
          child: Column(
            children: [
              const Spacer(flex: 3),
              art,
              const SizedBox(height: 32),
              Text(title, textAlign: TextAlign.center, style: context.text.headlineMedium),
              const SizedBox(height: 12),
              Text(body, textAlign: TextAlign.center, style: context.text.bodyLarge?.copyWith(color: context.palette.secondaryText)),
              if (extra != null) ...[const SizedBox(height: 28), extra!],
              const Spacer(flex: 4),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () {}, child: Text(primary))),
              if (secondary != null) ...[
                const SizedBox(height: 6),
                TextButton(onPressed: () {}, child: Text(secondary!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Widget _disc(BuildContext context, IconData icon, {Color? color}) => Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(color: context.palette.tile, shape: BoxShape.circle),
      child: Icon(icon, size: 42, color: color ?? context.ink),
    );

/// A notification as iOS draws it: app icon, name, time, title, line.
class _Note extends StatelessWidget {
  final String title;
  final String body;
  final String when;
  final bool frosted;

  const _Note({required this.title, required this.body, required this.when, this.frosted = false});

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final fg = dark ? Colors.white : const Color(0xFF1D1D1F);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: frosted ? (dark ? const Color(0xFF3A3A3E).withValues(alpha: 0.78) : Colors.white.withValues(alpha: 0.72)) : context.palette.tile,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The app's own icon, as notifications show it.
          _appIcon(context, 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(title, style: context.text.titleSmall?.copyWith(color: fg))),
                    Text(when, style: context.text.bodySmall?.copyWith(color: fg.withValues(alpha: 0.5))),
                  ],
                ),
                const SizedBox(height: 2),
                Text(body, style: context.text.bodyMedium?.copyWith(color: fg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A plain page with a bar title and a scrolling body.
Widget _page(BuildContext context, String title, List<Widget> children, {List<Widget>? actions, bool close = false}) => Scaffold(
      appBar: AppBar(
        leading: Icon(close ? AppIcons.close : AppIcons.back),
        title: Text(title),
        actions: actions,
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(0, 8, 0, 40), children: children),
    );

// ------------------------------------------------------------ screens

class _Launch extends StatelessWidget {
  final bool id;

  const _Launch(this.id);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _logo(context, 148),
              const SizedBox(height: 6),
              Text('FindMyFit', style: context.text.displaySmall?.copyWith(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1)),
              const SizedBox(height: 8),
              Text(
                _t(id, 'Every piece, accounted for.', 'Setiap pakaian, selalu terlacak.'),
                style: context.text.titleMedium?.copyWith(color: context.palette.secondaryText, fontWeight: FontWeight.w400),
              ),
              // Sits a little above the middle, where the eye rests.
              const SizedBox(height: 56),
            ],
          ),
        ),
      );
}

class _CameraPermission extends StatelessWidget {
  final bool id;

  const _CameraPermission(this.id);

  @override
  Widget build(BuildContext context) => _Explainer(
        art: _disc(context, AppIcons.camera),
        title: _t(id, 'Snap your clothes', 'Foto pakaianmu'),
        body: _t(id, 'FindMyFit uses the camera to photograph each piece and lift it off the background. Your photos stay on your phone.',
            'FindMyFit memakai kamera untuk memotret tiap pakaian dan memisahkan latarnya. Fotomu tetap di ponselmu.'),
        primary: _t(id, 'Allow camera', 'Izinkan kamera'),
        secondary: _t(id, 'Not now', 'Nanti saja'),
      );
}

class _NotifyPermission extends StatelessWidget {
  final bool id;

  const _NotifyPermission(this.id);

  @override
  Widget build(BuildContext context) => _Explainer(
        art: _disc(context, Icons.notifications_none_rounded),
        title: _t(id, 'Know when to\npick up', 'Tahu kapan\nmengambil'),
        body: _t(id, 'A gentle reminder when a load has been at the laundromat a while, so you check what came back.',
            'Pengingat saat cucian sudah lama di laundry, supaya kamu cek yang kembali.'),
        extra: _Note(
          title: _t(id, 'Ready to pick up?', 'Siap diambil?'),
          body: _t(id, 'Work shirts has been at Sparkle Laundry for 2 days.', 'Kemeja kerja sudah 2 hari di Laundry Kilat.'),
          when: _t(id, 'now', 'kini'),
        ),
        primary: _t(id, 'Turn on reminders', 'Nyalakan pengingat'),
        secondary: _t(id, 'Not now', 'Nanti saja'),
      );
}

class _Camera extends StatelessWidget {
  final bool id;

  const _Camera(this.id);

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          SizedBox(height: pad.top),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                IconButton(onPressed: () {}, icon: const Icon(AppIcons.close, color: Colors.white)),
                const Spacer(),
                IconButton(onPressed: () {}, icon: const Icon(AppIcons.flashAuto, color: Colors.white)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // The piece lying on a bed, seen through the camera.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFE9E4DC), Color(0xFFD5CEC3)]),
                    ),
                  ),
                  Center(child: Image.asset('assets/samples/floral.png', width: 300)),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 18,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(20)),
                        child: Text(_t(id, 'Lay one piece flat', 'Letakkan satu pakaian rata'),
                            style: context.text.labelLarge?.copyWith(color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(32, 26, 32, 26 + pad.bottom),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(width: 48, height: 48, color: const Color(0xFF2C2C2E), child: Image.asset('assets/samples/shirt.png')),
                ),
                Container(
                  width: 78,
                  height: 78,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                  child: const DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white)),
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(color: Color(0xFF2C2C2E), shape: BoxShape.circle),
                  child: const Icon(AppIcons.switchCamera, color: Colors.white, size: 22),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Lifting extends StatelessWidget {
  final bool id;
  final bool failed;

  const _Lifting(this.id, {required this.failed});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const Icon(AppIcons.close), title: Text(_t(id, 'Add clothes', 'Tambah pakaian'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFE9E4DC), Color(0xFFD5CEC3)])),
                  ),
                  Center(child: Image.asset('assets/samples/floral.png', width: 260)),
                  if (!failed)
                    // The glow that turns round the edge while it works.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 3),
                        boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.6), blurRadius: 24, spreadRadius: -6)],
                      ),
                    ),
                  if (!failed)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 16,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox.square(dimension: 13, child: CircularProgressIndicator(strokeWidth: 1.8, value: 0.65, color: Colors.white)),
                              const SizedBox(width: 8),
                              Text(_t(id, 'Lifting out…', 'Memisahkan…'), style: context.text.labelMedium?.copyWith(color: Colors.white)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (failed)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: context.palette.tile, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(AppIcons.warning, color: context.palette.signal, size: 20),
                      const SizedBox(width: 8),
                      Text(_t(id, 'No piece found', 'Pakaian tidak ditemukan'), style: context.text.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _t(id, 'Try a plain background and good light, with one piece in the frame.',
                        'Coba latar polos dan cahaya terang, dengan satu pakaian di foto.'),
                    style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: FilledButton(onPressed: () {}, child: Text(_t(id, 'Retake', 'Foto ulang')))),
                      const SizedBox(width: 10),
                      Expanded(child: OutlinedButton(onPressed: () {}, child: Text(_t(id, 'Use as is', 'Pakai apa adanya')))),
                    ],
                  ),
                ],
              ),
            )
          else ...[
            TextField(decoration: InputDecoration(hintText: _t(id, 'Name', 'Nama'))),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Pill(label: _t(id, 'Tops', 'Atasan'), selected: true, onTap: () {}, icon: categoryIcon(GarmentCategory.tops)),
                Pill(label: _t(id, 'Bottoms', 'Bawahan'), selected: false, onTap: () {}, icon: categoryIcon(GarmentCategory.bottoms)),
                Pill(label: _t(id, 'Outerwear', 'Luaran'), selected: false, onTap: () {}, icon: categoryIcon(GarmentCategory.outerwear)),
                Pill(label: _t(id, 'Shoes', 'Sepatu'), selected: false, onTap: () {}, icon: categoryIcon(GarmentCategory.shoes)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CameraOff extends StatelessWidget {
  final bool id;

  const _CameraOff(this.id);

  @override
  Widget build(BuildContext context) => _Explainer(
        art: _disc(context, Icons.no_photography_outlined),
        title: _t(id, 'Camera is off', 'Kamera mati'),
        body: _t(id, 'Allow camera access in Settings to snap your clothes. You can still pick photos from your library.',
            'Izinkan akses kamera di Pengaturan untuk memotret pakaian. Kamu tetap bisa memilih foto dari galeri.'),
        primary: _t(id, 'Open Settings', 'Buka Pengaturan'),
        secondary: _t(id, 'Choose photos', 'Pilih foto'),
      );
}

class _Story extends StatelessWidget {
  final bool id;

  const _Story(this.id);

  @override
  Widget build(BuildContext context) {
    final pieces = [
      _piece('shirt', _t(id, 'Striped shirt', 'Kemeja garis'), GarmentCategory.tops),
      _piece('denims', _t(id, 'Blue jeans', 'Jeans biru'), GarmentCategory.bottoms),
      _piece('loafers', _t(id, 'Brown loafers', 'Loafer cokelat'), GarmentCategory.shoes),
      _piece('watch', _t(id, 'Silver watch', 'Jam perak'), GarmentCategory.watches),
    ];
    const ink = Color(0xFF1D1D1F), sub = Color(0xFF6E6E73);
    return Scaffold(
      appBar: AppBar(leading: const Icon(AppIcons.close), title: Text(_t(id, 'Share fit', 'Bagikan gaya'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Column(
            children: [
              // The picture that gets posted, in its story shape. It looks
              // the same for everyone, so it keeps its own colour at night.
              Expanded(
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: FittedBox(
                    child: Container(
                      width: 360,
                      height: 640,
                      padding: const EdgeInsets.fromLTRB(26, 40, 26, 34),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: FitCollage.tints[1]),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_t(id, 'My fit', 'Gayaku'), style: context.text.displaySmall?.copyWith(color: ink)),
                          const SizedBox(height: 4),
                          Text(_t(id, 'December 17', '17 Desember'), style: context.text.titleMedium?.copyWith(color: sub)),
                          const Spacer(),
                          FitCollage(pieces: pieces, plain: true),
                          const Spacer(),
                          Text(pieces.map((g) => g.name).join('  ·  '), style: context.text.bodyMedium?.copyWith(color: sub)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(onPressed: () {}, icon: const Icon(AppIcons.share, size: 20), label: Text(_t(id, 'Share', 'Bagikan'))),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: context.palette.tile, shape: BoxShape.circle),
                    child: Icon(AppIcons.download, color: context.ink),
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

class _LockScreen extends StatelessWidget {
  final bool id;

  const _LockScreen(this.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: _wallpaper(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
          child: Column(
            children: [
              const SizedBox(height: 92),
              Text(_t(id, 'Thursday, 17 December', 'Kamis, 17 Desember'),
                  style: context.text.titleMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
              Text('9:41', style: context.text.displayLarge?.copyWith(color: Colors.white, fontSize: 96, fontWeight: FontWeight.w600, height: 1.1)),
              const Spacer(),
              _Note(
                frosted: true,
                title: _t(id, 'Ready to pick up?', 'Siap diambil?'),
                body: _t(id, 'Work shirts has been at Sparkle Laundry for 2 days. Check what comes back.',
                    'Kemeja kerja sudah 2 hari di Laundry Kilat. Cek yang kembali.'),
                when: _t(id, 'now', 'kini'),
              ),
              const SizedBox(height: 8),
              _Note(
                frosted: true,
                title: _t(id, '1 piece missing', '1 pakaian hilang'),
                body: _t(id, 'Black jeans didn’t come back from Load 1. Ask the laundromat?', 'Jeans hitam belum kembali dari Cucian 1. Tanya ke laundry?'),
                when: _t(id, '2h', '2j'),
              ),
              const SizedBox(height: 110),
            ],
          ),
        ),
      ),
    );
  }
}

class _Insights extends StatelessWidget {
  final bool id;

  const _Insights(this.id);

  @override
  Widget build(BuildContext context) {
    Widget stat(String n, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: context.palette.tile, borderRadius: BorderRadius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n, style: context.text.headlineMedium),
                Text(label, style: context.text.bodySmall),
              ],
            ),
          ),
        );
    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
          child: Text(title, style: context.text.titleMedium),
        );
    final worn = [('shirt', _t(id, 'Striped shirt', 'Kemeja garis'), 9), ('denims', _t(id, 'Blue jeans', 'Jeans biru'), 7), ('loafers', _t(id, 'Brown loafers', 'Loafer cokelat'), 6)];
    final bars = [(_t(id, 'Tops', 'Atasan'), 0.9), (_t(id, 'Bottoms', 'Bawahan'), 0.7), (_t(id, 'Shoes', 'Sepatu'), 0.5), (_t(id, 'Watches', 'Jam tangan'), 0.25)];
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 10, 0, 40),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(_t(id, 'Insights', 'Wawasan'), style: context.text.displaySmall),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Text(_t(id, 'December', 'Desember'), style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                stat('22', _t(id, 'times worn', 'kali dipakai')),
                const SizedBox(width: 10),
                stat('3', _t(id, 'loads', 'cucian')),
                const SizedBox(width: 10),
                stat('1', _t(id, 'missing', 'hilang')),
              ],
            ),
          ),
          section(_t(id, 'Most worn', 'Paling sering dipakai')),
          for (final (asset, name, n) in worn)
            ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(width: 48, height: 48, color: context.palette.tile, padding: const EdgeInsets.all(4), child: Image.asset('assets/samples/$asset.png')),
              ),
              title: Text(name),
              trailing: Text(_t(id, '$n×', '$n×'), style: context.text.titleMedium),
            ),
          section(_t(id, 'Not worn in 30 days', 'Belum dipakai 30 hari')),
          SizedBox(
            height: 96,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final a in ['floral', 'jorts', 'glasses', 'blackjeans'])
                  Container(
                    width: 96,
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: context.palette.tile, borderRadius: BorderRadius.circular(18)),
                    child: Image.asset('assets/samples/$a.png'),
                  ),
              ],
            ),
          ),
          section(_t(id, 'Worn by kind', 'Dipakai per jenis')),
          for (final (label, v) in bars)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
              child: Row(
                children: [
                  SizedBox(width: 80, child: Text(label, style: context.text.bodyMedium)),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: v,
                        child: Container(height: 12, decoration: BoxDecoration(color: context.ink, borderRadius: BorderRadius.circular(6))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Help extends StatelessWidget {
  final bool id;

  const _Help(this.id);

  @override
  Widget build(BuildContext context) {
    final qs = id
        ? ['Kenapa latar fotoku tidak hilang?', 'Bagaimana cara memindahkan ke ponsel baru?', 'Apa arti “Hilang”?', 'Bagaimana cara menghapus pakaian contoh?', 'Apakah fotoku diunggah?']
        : ['Why didn’t the background lift away?', 'How do I move to a new phone?', 'What does “Missing” mean?', 'How do I remove the sample clothes?', 'Are my photos uploaded?'];
    return _page(context, _t(id, 'Help', 'Bantuan'), [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: TextField(decoration: InputDecoration(hintText: _t(id, 'Search help', 'Cari bantuan'), prefixIcon: const Icon(AppIcons.search))),
      ),
      GroupedSection(
        header: _t(id, 'Common questions', 'Pertanyaan umum'),
        children: [
          ListTile(
            title: Text(qs[0]),
            subtitle: Text(_t(id, 'Use a plain floor or bed in good light, with one piece in the photo. Busy patterns behind it make it harder.',
                'Pakai lantai atau kasur polos dengan cahaya terang, satu pakaian per foto. Latar bermotif membuatnya lebih sulit.')),
            trailing: Icon(Icons.expand_less_rounded, color: context.palette.tertiaryText),
          ),
          for (final q in qs.skip(1)) ListTile(title: Text(q), trailing: Icon(Icons.expand_more_rounded, color: context.palette.tertiaryText)),
        ],
      ),
      GroupedSection(
        header: _t(id, 'Still stuck?', 'Masih bingung?'),
        children: [
          ListTile(leading: const Icon(AppIcons.chat), title: Text(_t(id, 'Send feedback', 'Kirim masukan')), trailing: Icon(AppIcons.chevron, size: 14, color: context.palette.tertiaryText)),
        ],
      ),
    ]);
  }
}

class _Feedback extends StatelessWidget {
  final bool id;

  const _Feedback(this.id);

  @override
  Widget build(BuildContext context) {
    return _page(
      context,
      _t(id, 'Send feedback', 'Kirim masukan'),
      close: true,
      actions: [TextButton(onPressed: () {}, child: Text(_t(id, 'Send', 'Kirim')))],
      [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Wrap(
            spacing: 8,
            children: [
              Pill(label: _t(id, 'Idea', 'Ide'), selected: true, onTap: () {}),
              Pill(label: _t(id, 'Problem', 'Masalah'), selected: false, onTap: () {}),
              Pill(label: _t(id, 'Other', 'Lainnya'), selected: false, onTap: () {}),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            maxLines: 7,
            controller: TextEditingController(
              text: _t(id, 'It would be great to get a reminder the day my laundry is ready, and to see which laundromat loses the fewest clothes.',
                  'Akan bagus kalau ada pengingat saat cucian siap, dan bisa lihat laundry mana yang paling jarang menghilangkan pakaian.'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 96,
                decoration: BoxDecoration(color: context.palette.tile, borderRadius: BorderRadius.circular(12)),
                child: Icon(AppIcons.addPhoto, color: context.palette.secondaryText),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_t(id, 'Add a screenshot (optional)', 'Tambah tangkapan layar (opsional)'),
                    style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Text(
            _t(id, 'We read every message. Your closet and photos are never sent.', 'Kami membaca setiap pesan. Lemari dan fotomu tidak pernah dikirim.'),
            style: context.text.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _Legal extends StatelessWidget {
  final bool id;
  final bool privacy;

  const _Legal(this.id, {required this.privacy});

  @override
  Widget build(BuildContext context) {
    final sections = privacy
        ? (id
            ? [
                ('Data di ponselmu', 'Pakaian, foto, cucian, dan gaya tersimpan di ponselmu. Tidak ada yang keluar kecuali kamu masuk dan menyalakan cadangan.'),
                ('Kamera dan foto', 'Kamera dipakai hanya untuk memotret pakaian. Pemisahan latar dilakukan di ponselmu.'),
                ('Cadangan', 'Saat cadangan menyala, salinan disimpan di server kami dengan emailmu. Hapus akun di Pengaturan dan salinan dihapus dalam 30 hari.'),
                ('Pertanyaan', 'Hubungi kami lewat Kirim masukan di Pengaturan.'),
              ]
            : [
                ('Your data stays on your phone', 'Your clothes, photos, loads and saved fits are stored on your phone. Nothing leaves it unless you sign in and turn on backup.'),
                ('Camera and photos', 'The camera is used only to photograph your clothes. Lifting a piece off its background happens on your phone.'),
                ('Backups', 'With backup on, a copy is kept on our servers under your email. Delete your account in Settings and it’s erased within 30 days.'),
                ('Questions', 'Reach us through Send feedback in Settings.'),
              ])
        : (id
            ? [
                ('Pakai FindMyFit', 'FindMyFit membantu mencatat pakaian dan cucianmu. Aplikasi ini disediakan apa adanya.'),
                ('Kontenmu', 'Foto dan nama yang kamu tambahkan tetap milikmu.'),
                ('Laundry', 'FindMyFit tidak berafiliasi dengan laundry mana pun dan tidak bertanggung jawab atas pakaian yang hilang.'),
                ('Perubahan', 'Ketentuan ini bisa diperbarui. Kami akan memberi tahu di aplikasi.'),
              ]
            : [
                ('Using FindMyFit', 'FindMyFit helps you keep track of your clothes and laundry. It is provided as is.'),
                ('Your content', 'The photos and names you add stay yours.'),
                ('Laundromats', 'FindMyFit isn’t tied to any laundromat and isn’t responsible for lost clothes.'),
                ('Changes', 'These terms may be updated. We’ll let you know in the app.'),
              ]);
    return _page(context, privacy ? _t(id, 'Privacy Policy', 'Kebijakan Privasi') : _t(id, 'Terms of Use', 'Ketentuan Penggunaan'), [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Text(_t(id, 'Updated 17 December 2026', 'Diperbarui 17 Desember 2026'), style: context.text.bodySmall),
      ),
      for (final (h, p) in sections)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(h, style: context.text.titleMedium),
              const SizedBox(height: 6),
              Text(p, style: context.text.bodyLarge?.copyWith(color: context.palette.secondaryText, height: 1.4)),
            ],
          ),
        ),
    ]);
  }
}

class _BackupError extends StatelessWidget {
  final bool id;

  const _BackupError(this.id);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _page(context, _t(id, 'Settings', 'Pengaturan'), [
          GroupedSection(
            header: _t(id, 'Backup', 'Cadangan'),
            children: [
              ListTile(leading: const Icon(AppIcons.share), title: Text(_t(id, 'Export backup', 'Ekspor cadangan'))),
              ListTile(leading: const Icon(AppIcons.download), title: Text(_t(id, 'Import backup', 'Impor cadangan'))),
            ],
          ),
        ]),
        Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: 0.35))),
        Center(
          child: AlertDialog(
            title: Text(_t(id, 'Can’t read this backup', 'Cadangan tidak bisa dibaca')),
            content: Text(_t(id, 'The file is damaged or isn’t a FindMyFit backup. Nothing in your closet was changed.',
                'File rusak atau bukan cadangan FindMyFit. Tidak ada yang berubah di lemarimu.')),
            actions: [TextButton(onPressed: () {}, child: const Text('OK'))],
          ),
        ),
      ],
    );
  }
}

class _SignIn extends StatelessWidget {
  final bool id;

  const _SignIn(this.id);

  @override
  Widget build(BuildContext context) {
    Widget button(IconData? icon, String label, {bool filled = false}) => SizedBox(
          width: double.infinity,
          child: filled
              ? FilledButton.icon(onPressed: () {}, icon: Icon(icon, size: 22), label: Text(label))
              : OutlinedButton.icon(onPressed: () {}, icon: Icon(icon, size: 22), label: Text(label)),
        );
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
          child: Column(
            children: [
              Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: () {}, icon: const Icon(AppIcons.close))),
              const Spacer(flex: 2),
              _logo(context, 84),
              const SizedBox(height: 28),
              Text(_t(id, 'Keep your closet safe', 'Jaga lemarimu tetap aman'), textAlign: TextAlign.center, style: context.text.headlineMedium),
              const SizedBox(height: 12),
              Text(
                _t(id, 'Sign in to back up your clothes and see them on all your devices.', 'Masuk untuk mencadangkan pakaianmu dan melihatnya di semua perangkat.'),
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(color: context.palette.secondaryText),
              ),
              const Spacer(flex: 3),
              button(Icons.apple, _t(id, 'Continue with Apple', 'Lanjut dengan Apple'), filled: true),
              const SizedBox(height: 10),
              button(Icons.g_mobiledata_rounded, _t(id, 'Continue with Google', 'Lanjut dengan Google')),
              const SizedBox(height: 10),
              button(Icons.mail_outline_rounded, _t(id, 'Continue with email', 'Lanjut dengan email')),
              const SizedBox(height: 14),
              Text(
                _t(id, 'By continuing you agree to the Terms of Use and Privacy Policy.', 'Dengan lanjut, kamu setuju dengan Ketentuan Penggunaan dan Kebijakan Privasi.'),
                textAlign: TextAlign.center,
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sync extends StatelessWidget {
  final bool id;

  const _Sync(this.id);

  @override
  Widget build(BuildContext context) {
    return _page(context, _t(id, 'Backup & sync', 'Cadangan & sinkron'), [
      GroupedSection(
        children: [
          ListTile(
            leading: CircleAvatar(backgroundColor: context.ink, child: Icon(Icons.person_rounded, color: context.colors.surface)),
            title: const Text('name@example.com'),
            subtitle: Text(_t(id, 'Signed in with email', 'Masuk dengan email')),
          ),
        ],
      ),
      GroupedSection(
        header: _t(id, 'Backup', 'Cadangan'),
        footer: _t(id, 'Last backup: today, 09:12 · 8 pieces, 1 load, 2 fits', 'Cadangan terakhir: hari ini, 09.12 · 8 pakaian, 1 cucian, 2 gaya'),
        children: [
          SwitchListTile(value: true, onChanged: (_) {}, title: Text(_t(id, 'Back up automatically', 'Cadangkan otomatis'))),
          SwitchListTile(value: true, onChanged: (_) {}, title: Text(_t(id, 'Include photos', 'Sertakan foto'))),
          ListTile(leading: const Icon(Icons.cloud_upload_outlined), title: Text(_t(id, 'Back up now', 'Cadangkan sekarang'))),
        ],
      ),
      GroupedSection(
        header: _t(id, 'Devices', 'Perangkat'),
        children: [
          ListTile(leading: const Icon(Icons.phone_iphone_rounded), title: const Text('iPhone 16 Pro'), subtitle: Text(_t(id, 'This iPhone', 'iPhone ini'))),
          ListTile(leading: const Icon(Icons.tablet_mac_rounded), title: const Text('iPad Air'), subtitle: Text(_t(id, 'Synced 2 hours ago', 'Sinkron 2 jam lalu'))),
        ],
      ),
      GroupedSection(
        footer: _t(id, 'Your closet stays on this iPhone if you sign out.', 'Lemarimu tetap di iPhone ini kalau kamu keluar.'),
        children: [
          ListTile(title: Text(_t(id, 'Sign out', 'Keluar'))),
          ListTile(title: Text(_t(id, 'Delete account', 'Hapus akun'), style: TextStyle(color: context.palette.signal))),
        ],
      ),
    ]);
  }
}

class _Plus extends StatelessWidget {
  final bool id;

  const _Plus(this.id);

  @override
  Widget build(BuildContext context) {
    final perks = [
      (Icons.cloud_done_outlined, _t(id, 'Backup and sync', 'Cadangan dan sinkron'), _t(id, 'Your closet on every device.', 'Lemarimu di semua perangkat.')),
      (Icons.insights_outlined, _t(id, 'Insights', 'Wawasan'), _t(id, 'What you wear, and what you don’t.', 'Yang kamu pakai, dan yang tidak.')),
      (Icons.notifications_none_rounded, _t(id, 'Pick-up reminders', 'Pengingat ambil cucian'), _t(id, 'Never forget a load.', 'Tidak lupa satu cucian pun.')),
      (AppIcons.fits, _t(id, 'Unlimited saved fits', 'Simpan gaya tanpa batas'), _t(id, 'And every board color.', 'Dan semua warna papan.')),
    ];
    Widget plan(String name, String price, String note, {bool chosen = false, String? badge}) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.palette.tile,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: chosen ? context.ink : Colors.transparent, width: 2),
          ),
          child: Row(
            children: [
              Icon(chosen ? AppIcons.checked : AppIcons.unchecked, color: context.ink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(name, style: context.text.titleMedium),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: context.ink, borderRadius: BorderRadius.circular(10)),
                            child: Text(badge, style: context.text.labelSmall?.copyWith(color: context.colors.surface)),
                          ),
                        ],
                      ],
                    ),
                    Text(note, style: context.text.bodySmall),
                  ],
                ),
              ),
              Text(price, style: context.text.titleSmall),
            ],
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          children: [
            Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: () {}, icon: const Icon(AppIcons.close))),
            Center(child: _logo(context, 64)),
            const SizedBox(height: 14),
            Text('FindMyFit Plus', textAlign: TextAlign.center, style: context.text.headlineMedium),
            const SizedBox(height: 22),
            for (final (icon, title, line) in perks)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Icon(icon, size: 26, color: context.ink),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Text(title, style: context.text.titleSmall), Text(line, style: context.text.bodySmall)],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            plan(_t(id, 'Lifetime', 'Selamanya'), 'Rp100.000', _t(id, 'Pay once, keep it forever', 'Bayar sekali, milikmu selamanya'),
                chosen: true, badge: _t(id, 'Best value', 'Paling hemat')),
            const SizedBox(height: 10),
            plan(_t(id, 'Monthly', 'Bulanan'), 'Rp15.000', _t(id, 'Cancel anytime', 'Batal kapan saja')),
            const SizedBox(height: 20),
            FilledButton(onPressed: () {}, child: Text(_t(id, 'Get lifetime access', 'Dapatkan akses selamanya'))),
            const SizedBox(height: 10),
            Text(
              _t(id, 'One-time purchase through the App Store. Monthly renews until you cancel in Settings.',
                  'Pembelian sekali lewat App Store. Bulanan diperpanjang sampai kamu batalkan di Pengaturan.'),
              textAlign: TextAlign.center,
              style: context.text.bodySmall,
            ),
            const SizedBox(height: 6),
            Text(
              _t(id, 'Restore purchases  ·  Terms  ·  Privacy', 'Pulihkan pembelian  ·  Ketentuan  ·  Privasi'),
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(color: context.palette.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeScreen extends StatelessWidget {
  final bool id;

  const _HomeScreen(this.id);

  @override
  Widget build(BuildContext context) {
    final night = _isDark(context);
    final fg = night ? Colors.white : const Color(0xFF1D1D1F);
    final sub = night ? const Color(0xFF9A9AA0) : const Color(0xFF6E6E73);
    final style = context.text;
    Widget widgetCard({required double width, required Widget child}) => Container(
          width: width,
          height: 170,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: night ? const Color(0xFF1C1C1E) : Colors.white, borderRadius: BorderRadius.circular(24)),
          child: child,
        );
    Widget icon(Color c, String label, {Widget? child}) => SizedBox(
          width: 70,
          child: Column(
            children: [
              Container(width: 62, height: 62, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(15)), child: child),
              const SizedBox(height: 5),
              Text(label, style: style.labelSmall?.copyWith(color: Colors.white), maxLines: 1),
            ],
          ),
        );
    return Scaffold(
      body: DecoratedBox(
        decoration: _wallpaper(context),
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 18, 22, 0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  widgetCard(
                    width: 170,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [_logo(context, 24), const Spacer(), Text('2', style: style.headlineMedium?.copyWith(color: fg))]),
                        const Spacer(),
                        Text(_t(id, 'At the laundry', 'Di laundry'), style: style.titleSmall?.copyWith(color: fg)),
                        Text(_t(id, 'Load 2 · 3 pieces', 'Cucian 2 · 3 item'), style: style.bodySmall?.copyWith(color: sub)),
                        Text(_t(id, '1 missing', '1 hilang'), style: style.bodySmall?.copyWith(color: context.palette.signal)),
                      ],
                    ),
                  ),
                  widgetCard(
                    width: 170,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_t(id, 'Hamper', 'Keranjang'), style: style.titleSmall?.copyWith(color: fg)),
                        Text(_t(id, '3 to wash', '3 perlu dicuci'), style: style.bodySmall?.copyWith(color: sub)),
                        const Spacer(),
                        Row(
                          children: [
                            for (final a in ['floral', 'jorts', 'shirt'])
                              Expanded(child: Padding(padding: const EdgeInsets.all(2), child: Image.asset('assets/samples/$a.png', height: 52))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              widgetCard(
                width: double.infinity,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_t(id, 'Today’s fit', 'Gaya hari ini'), style: style.titleMedium?.copyWith(color: fg)),
                          Text(_t(id, 'Clean and ready', 'Bersih dan siap'), style: style.bodySmall?.copyWith(color: sub)),
                          const Spacer(),
                          Text(_t(id, 'Tap to shuffle', 'Ketuk untuk acak'), style: style.labelMedium?.copyWith(color: sub)),
                        ],
                      ),
                    ),
                    for (final a in ['shirt', 'blackjeans', 'loafers'])
                      Container(
                        width: 62,
                        height: 120,
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: night ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F4), borderRadius: BorderRadius.circular(14)),
                        child: Image.asset('assets/samples/$a.png'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  icon(Colors.transparent, 'FindMyFit', child: _appIcon(context, 62)),
                  icon(Colors.white.withValues(alpha: night ? 0.14 : 0.35), ''),
                  icon(Colors.white.withValues(alpha: night ? 0.14 : 0.35), ''),
                  icon(Colors.white.withValues(alpha: night ? 0.14 : 0.35), ''),
                ],
              ),
              const Spacer(),
              Container(
                margin: const EdgeInsets.only(bottom: 26),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: night ? 0.10 : 0.3), borderRadius: BorderRadius.circular(32)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (var i = 0; i < 4; i++) Container(width: 62, height: 62, decoration: BoxDecoration(color: Colors.white.withValues(alpha: night ? 0.14 : 0.4), borderRadius: BorderRadius.circular(15)))],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------- account flow

class _Email extends StatelessWidget {
  final bool id;

  const _Email(this.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const Icon(AppIcons.back)),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_t(id, 'What’s your email?', 'Apa emailmu?'), style: context.text.headlineMedium),
            const SizedBox(height: 10),
            Text(_t(id, 'We’ll send a code to sign you in. No password to remember.', 'Kami kirim kode untuk masuk. Tanpa kata sandi.'),
                style: context.text.bodyLarge?.copyWith(color: context.palette.secondaryText)),
            const SizedBox(height: 28),
            TextField(
              controller: TextEditingController(text: 'name@example.com'),
              decoration: InputDecoration(labelText: _t(id, 'Email', 'Email'), prefixIcon: const Icon(Icons.mail_outline_rounded)),
            ),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () {}, child: Text(_t(id, 'Send code', 'Kirim kode')))),
            const SizedBox(height: 14),
            Center(child: TextButton(onPressed: () {}, child: Text(_t(id, 'Use a passkey instead', 'Pakai passkey saja')))),
          ],
        ),
      ),
    );
  }
}

class _Code extends StatelessWidget {
  final bool id;

  const _Code(this.id);

  @override
  Widget build(BuildContext context) {
    const typed = ['4', '8', '2', '', '', ''];
    return Scaffold(
      appBar: AppBar(leading: const Icon(AppIcons.back)),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_t(id, 'Check your email', 'Cek emailmu'), style: context.text.headlineMedium),
            const SizedBox(height: 10),
            Text(_t(id, 'Enter the 6-digit code we sent to name@example.com.', 'Masukkan 6 angka yang kami kirim ke name@example.com.'),
                style: context.text.bodyLarge?.copyWith(color: context.palette.secondaryText)),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (i, d) in typed.indexed)
                  Container(
                    width: 48,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.palette.tile,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: i == 3 ? context.ink : Colors.transparent, width: 2),
                    ),
                    child: Text(d, style: context.text.headlineSmall),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Center(child: Text(_t(id, 'Resend code in 0:42', 'Kirim ulang dalam 0:42'), style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText))),
          ],
        ),
      ),
    );
  }
}

class _SignedIn extends StatelessWidget {
  final bool id;

  const _SignedIn(this.id);

  @override
  Widget build(BuildContext context) => _Explainer(
        art: _disc(context, AppIcons.allFound),
        title: _t(id, 'You’re signed in', 'Kamu sudah masuk'),
        body: _t(id, '8 pieces, 1 load and 2 fits are backed up. They’ll show up on any device you sign in on.',
            '8 pakaian, 1 cucian dan 2 gaya sudah dicadangkan. Semuanya muncul di perangkat mana pun kamu masuk.'),
        primary: _t(id, 'Done', 'Selesai'),
      );
}

class _DeleteAccount extends StatelessWidget {
  final bool id;

  const _DeleteAccount(this.id);

  @override
  Widget build(BuildContext context) {
    final points = id
        ? [
            ('Cadanganmu dihapus', 'Pakaian, foto, cucian dan gaya di server kami dihapus dalam 30 hari. Kami kirim email saat selesai.'),
            ('Lemari di iPhone ini tetap ada', 'Semua yang tersimpan di ponsel ini tidak ikut terhapus.'),
            ('Langganan tetap berjalan', 'FindMyFit Plus ditagih oleh Apple. Batalkan di Pengaturan › Apple ID › Langganan agar tidak diperpanjang.'),
          ]
        : [
            ('Your backup is deleted', 'Clothes, photos, loads and fits on our servers are erased within 30 days. We’ll email you when it’s done.'),
            ('This iPhone keeps its closet', 'Everything saved on this phone stays where it is.'),
            ('Your subscription keeps running', 'FindMyFit Plus is billed by Apple. Cancel it in Settings › Apple ID › Subscriptions so it doesn’t renew.'),
          ];
    return Scaffold(
      appBar: AppBar(leading: const Icon(AppIcons.back), title: Text(_t(id, 'Delete account', 'Hapus akun'))),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (h, p) in points)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h, style: context.text.titleMedium),
                    const SizedBox(height: 4),
                    Text(p, style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText)),
                  ],
                ),
              ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: context.palette.signal, foregroundColor: Colors.white),
                onPressed: () {},
                child: Text(_t(id, 'Delete account', 'Hapus akun')),
              ),
            ),
            const SizedBox(height: 6),
            Center(child: TextButton(onPressed: () {}, child: Text(_t(id, 'Cancel', 'Batal')))),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ premium

class _ThankYou extends StatelessWidget {
  final bool id;

  const _ThankYou(this.id);

  @override
  Widget build(BuildContext context) => _Explainer(
        art: _logo(context, 96),
        title: _t(id, 'Welcome to Plus', 'Selamat datang di Plus'),
        body: _t(id, 'Lifetime access is yours. Backup, insights and pick-up reminders are on.',
            'Akses selamanya milikmu. Cadangan, wawasan dan pengingat ambil cucian sudah aktif.'),
        primary: _t(id, 'Start using Plus', 'Mulai pakai Plus'),
      );
}

class _ManagePlus extends StatelessWidget {
  final bool id;

  const _ManagePlus(this.id);

  @override
  Widget build(BuildContext context) {
    final more = Icon(AppIcons.chevron, size: 14, color: context.palette.tertiaryText);
    return _page(context, 'FindMyFit Plus', [
      GroupedSection(
        header: _t(id, 'Your plan', 'Paketmu'),
        footer: _t(id, 'Renews on 21 January 2027 for Rp15.000. Billed through the App Store.', 'Diperpanjang 21 Januari 2027 seharga Rp15.000. Ditagih lewat App Store.'),
        children: [
          ListTile(title: Text(_t(id, 'Monthly', 'Bulanan')), trailing: Text('Rp15.000', style: context.text.bodyMedium)),
          ListTile(title: Text(_t(id, 'Switch to Lifetime', 'Ganti ke Selamanya')), subtitle: const Text('Rp100.000'), trailing: more),
        ],
      ),
      GroupedSection(
        children: [
          ListTile(title: Text(_t(id, 'Manage in App Store', 'Kelola di App Store')), trailing: more),
          ListTile(title: Text(_t(id, 'Restore purchases', 'Pulihkan pembelian'))),
          ListTile(title: Text(_t(id, 'Request a refund', 'Minta pengembalian dana')), trailing: more),
        ],
      ),
    ]);
  }
}

// ----------------------------------------------------------- settings

class _Reminders extends StatelessWidget {
  final bool id;

  const _Reminders(this.id);

  @override
  Widget build(BuildContext context) {
    return _page(context, _t(id, 'Reminders', 'Pengingat'), [
      GroupedSection(
        footer: _t(id, 'A nudge when a load has been at the laundromat this long.', 'Pengingat saat cucian sudah selama ini di laundry.'),
        children: [
          SwitchListTile(value: true, onChanged: (_) {}, title: Text(_t(id, 'Pick-up reminders', 'Pengingat ambil cucian'))),
          ListTile(title: Text(_t(id, 'Remind me after', 'Ingatkan setelah')), trailing: Text(_t(id, '2 days', '2 hari'), style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText))),
        ],
      ),
      GroupedSection(
        children: [
          SwitchListTile(value: true, onChanged: (_) {}, title: Text(_t(id, 'Missing pieces', 'Pakaian hilang')), subtitle: Text(_t(id, 'When a check ends with something missing', 'Saat cek selesai dan ada yang hilang'))),
          SwitchListTile(value: false, onChanged: (_) {}, title: Text(_t(id, 'Full hamper', 'Keranjang penuh')), subtitle: Text(_t(id, 'When 10 or more pieces are waiting', 'Saat 10 pakaian atau lebih menunggu'))),
        ],
      ),
    ]);
  }
}

class _Laundromats extends StatelessWidget {
  final bool id;

  const _Laundromats(this.id);

  @override
  Widget build(BuildContext context) {
    final more = Icon(AppIcons.chevron, size: 14, color: context.palette.tertiaryText);
    return _page(context, _t(id, 'Laundromats', 'Laundry'), [
      GroupedSection(
        footer: _t(id, 'Pick one when you drop off a load. Missing pieces are counted per place.', 'Pilih saat mengantar cucian. Pakaian hilang dihitung per tempat.'),
        children: [
          ListTile(leading: const Icon(AppIcons.laundry), title: const Text('Sparkle Laundry'), subtitle: Text(_t(id, '3 loads · 1 missing', '3 cucian · 1 hilang')), trailing: more),
          ListTile(leading: const Icon(AppIcons.laundry), title: const Text('Kilat Laundry'), subtitle: Text(_t(id, '1 load · nothing missing', '1 cucian · tidak ada yang hilang')), trailing: more),
          ListTile(leading: const Icon(AppIcons.add), title: Text(_t(id, 'Add laundromat', 'Tambah laundry'))),
        ],
      ),
    ]);
  }
}

// --------------------------------------------------------------- tips

/// A tip where it applies, the way Apple prefers to teach: in place,
/// once, and easy to close.
class _Tip extends StatelessWidget {
  final bool id;

  const _Tip(this.id);

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    Widget tile(String asset, String name, {bool button = false}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(color: context.palette.tile, borderRadius: BorderRadius.circular(22)),
                padding: const EdgeInsets.all(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/samples/$asset.png'),
                    if (button)
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: context.colors.surface, shape: BoxShape.circle),
                          child: Icon(AppIcons.hamper, size: 17, color: context.ink),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(name, style: context.text.titleSmall),
          ],
        );
    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, pad.top + 40, 16, 0),
            children: [
              Text(_t(id, 'My Closet', 'Lemariku'), style: context.text.displaySmall),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: tile('shirt', _t(id, 'Striped shirt', 'Kemeja garis'), button: true)),
                  const SizedBox(width: 12),
                  Expanded(child: tile('denims', _t(id, 'Blue jeans', 'Jeans biru'), button: true)),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: tile('floral', _t(id, 'Floral shirt', 'Kemeja bunga'), button: true)),
                  const SizedBox(width: 12),
                  Expanded(child: tile('loafers', _t(id, 'Brown loafers', 'Loafer cokelat'))),
                ],
              ),
            ],
          ),
          // The tip, pointing at the first hamper button.
          Positioned(
            left: 24,
            right: 24,
            top: pad.top + 286,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              decoration: BoxDecoration(
                color: _isDark(context) ? const Color(0xFF2C2C2E) : context.colors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 30, offset: const Offset(0, 10))],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.hamper, color: context.ink),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_t(id, 'Wore it?', 'Sudah dipakai?'), style: context.text.titleSmall),
                        const SizedBox(height: 2),
                        Text(_t(id, 'Tap the hamper and it waits there until laundry day.', 'Ketuk keranjang, lalu ia menunggu di sana sampai hari laundry.'),
                            style: context.text.bodyMedium?.copyWith(color: context.palette.secondaryText)),
                      ],
                    ),
                  ),
                  Icon(AppIcons.close, size: 18, color: context.palette.tertiaryText),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
