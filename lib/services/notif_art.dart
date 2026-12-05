import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:path_provider/path_provider.dart';
import '../models/song.dart';

/// Cover buat notifikasi / lock screen: dipotong BULAT ala piringan
/// (ring putih, badan hitam, cover bulat, pojok transparan).
/// Hasilnya disimpan sebagai file PNG di cache app.
class NotifArt {
  static final Map<String, Uri> _cache = {};
  static bool _warming = false;

  /// Cuma ambil yang sudah jadi (tanpa bikin baru).
  static Uri? cached(String id) => _cache[id];

  static Future<Uri?> forSong(String id, Uint8List? coverBytes) async {
    final hit = _cache[id];
    if (hit != null) return hit;
    if (coverBytes == null) return null;
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/notif_$id.png');
      if (!await file.exists()) {
        await file.writeAsBytes(await _render(coverBytes), flush: true);
      }
      return _cache[id] = Uri.file(file.path);
    } catch (_) {
      return null;
    }
  }

  /// Siapin cover bulat semua lagu pelan-pelan di latar belakang.
  static Future<void> warmUp(List<Song> songs) async {
    if (_warming) return;
    _warming = true;
    try {
      for (final s in List.of(songs)) {
        await forSong(s.id, s.coverBytes);
        await Future.delayed(const Duration(milliseconds: 30));
      }
    } finally {
      _warming = false;
    }
  }

  static Future<Uint8List> _render(Uint8List bytes) async {
    const size = 400;
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: size,
      targetHeight: size,
    );
    final img = (await codec.getNextFrame()).image;

    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const c = ui.Offset(size / 2, size / 2);
    const r = size / 2;

    // Ring putih + badan piringan hitam
    canvas.drawCircle(c, r, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    canvas.drawCircle(c, r - 8, ui.Paint()..color = const ui.Color(0xFF111111));

    // Cover bulat di tengah
    final coverR = r - 30;
    final dst = ui.Rect.fromCircle(center: c, radius: coverR);
    canvas.save();
    canvas.clipPath(ui.Path()..addOval(dst));
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    canvas.restore();

    // Lubang tengah
    canvas.drawCircle(c, 14, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    canvas.drawCircle(c, 9, ui.Paint()..color = const ui.Color(0xFF111111));

    final out = await rec.endRecording().toImage(size, size);
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }
}
