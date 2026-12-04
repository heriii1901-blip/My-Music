import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:http/http.dart' as http;

class CoverResult {
  final String song;
  final String artist;
  final String album;
  final String thumbUrl; // buat grid pilihan
  final String artUrl; // ukuran besar, yang disimpan

  CoverResult({
    required this.song,
    required this.artist,
    required this.album,
    required this.thumbUrl,
    required this.artUrl,
  });
}

/// Cari cover asli lewat iTunes Search API (gratis, tanpa API key).
class CoverSearch {
  static Future<List<CoverResult>> search(String title, String artist) async {
    final term = '$title $artist'.trim();
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': term,
      'entity': 'song',
      'limit': '12',
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Pencarian cover gagal (${res.statusCode})');
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final seen = <String>{};
    final out = <CoverResult>[];
    for (final e in (data['results'] as List)) {
      final m = e as Map<String, dynamic>;
      final url100 = m['artworkUrl100'] as String?;
      if (url100 == null) continue;
      final art = url100.replaceAll('100x100bb', '600x600bb');
      if (!seen.add(art)) continue; // cover yang sama (satu album) cukup sekali
      out.add(CoverResult(
        song: (m['trackName'] as String?) ?? '',
        artist: (m['artistName'] as String?) ?? '',
        album: (m['collectionName'] as String?) ?? '',
        thumbUrl: url100.replaceAll('100x100bb', '300x300bb'),
        artUrl: art,
      ));
    }
    return out;
  }

  /// Unduh gambar lalu ubah ke PNG (Worker menyimpan cover sebagai .png).
  static Future<Uint8List> downloadAsPng(String url) async {
    final res =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('Unduh cover gagal (${res.statusCode})');
    }
    final codec = await ui.instantiateImageCodec(res.bodyBytes);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }
}
