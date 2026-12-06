import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../config.dart';
import '../models/song.dart';
import 'mp3_duration.dart';
import 'r2_service.dart';

/// Durasi lagu yang sudah dibenerin: id -> milidetik.
/// Semua tampilan durasi (list lagu, bar pemutar) baca dari sini dulu
/// sebelum pakai angka dari R2, jadi langsung berubah tanpa buka ulang.
class DurationFixer {
  static final ValueNotifier<Map<String, int>> fixed = ValueNotifier({});

  static void set(String id, int ms) =>
      fixed.value = {...fixed.value, id: ms};

  static bool _running = false;

  /// Cek durasi lagu yang belum pernah dicek (cuma baca 64 KB awal tiap file).
  /// Kalau beda jauh dari angka di R2, benerin di R2. Tiap lagu dicek sekali.
  static Future<void> checkAll(List<Song> songs) async {
    if (_running) return;
    _running = true;
    try {
      final base = await getApplicationDocumentsDirectory();
      final store = File('${base.path}/duration_checked.txt');
      final checked = <String>{};
      if (await store.exists()) {
        checked.addAll(
          (await store.readAsString()).split('\n').where((e) => e.isNotEmpty),
        );
      }

      var sinceSave = 0;
      for (final s in List.of(songs)) {
        if (checked.contains(s.id)) continue;

        final ms = await _probe(s.id);
        if (ms == null) continue; // gagal konek -> coba lagi lain kali

        if (ms > 0 && (ms - s.durationMs).abs() > 2000) {
          final res = await http.patch(
            Uri.parse(R2Service.songUrl(s.id)),
            headers: {...Config.authHeaders, 'x-duration': '$ms'},
          );
          if (res.statusCode != 200) continue;
          set(s.id, ms);
        }

        checked.add(s.id);
        if (++sinceSave >= 20) {
          sinceSave = 0;
          await store.writeAsString(checked.join('\n'));
        }
      }
      await store.writeAsString(checked.join('\n'));
    } catch (_) {
      // diam aja, dicoba lagi pas app dibuka berikutnya
    } finally {
      _running = false;
    }
  }

  /// Return durasi (ms), -1 kalau filenya gak bisa dibaca, null kalau gagal konek.
  static Future<int?> _probe(String id) async {
    try {
      final url = Uri.parse(R2Service.songUrl(id));
      const wait = Duration(seconds: 15);

      final a = await http
          .get(url, headers: {...Config.authHeaders, 'Range': 'bytes=0-65535'})
          .timeout(wait);
      if (a.statusCode != 200 && a.statusCode != 206) return null;

      var total = a.bodyBytes.length;
      final cr = a.headers['content-range']; // "bytes 0-65535/5012345"
      if (cr != null && cr.contains('/')) {
        total = int.tryParse(cr.split('/').last) ?? total;
      }

      final start = Mp3Duration.id3End(a.bodyBytes);
      if (start >= total) return -1;

      Uint8List chunk;
      if (start + 8192 <= a.bodyBytes.length) {
        chunk = Uint8List.sublistView(a.bodyBytes, start, start + 8192);
      } else {
        // Tag ID3 besar (mis. ada gambar), ambil bagian audionya
        final b = await http
            .get(url, headers: {
              ...Config.authHeaders,
              'Range': 'bytes=$start-${start + 8191}',
            })
            .timeout(wait);
        if (b.statusCode != 200 && b.statusCode != 206) return null;
        chunk = b.statusCode == 206
            ? b.bodyBytes
            : Uint8List.sublistView(b.bodyBytes, start);
      }
      return Mp3Duration.fromChunk(chunk, start, total) ?? -1;
    } catch (_) {
      return null;
    }
  }
}
