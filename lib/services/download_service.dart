import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../config.dart';
import '../models/song.dart';
import 'r2_service.dart';

/// Download lagu ke penyimpanan PRIVAT app (bukan folder Download/Music HP).
/// App di-uninstall (atau "Hapus data") = semua file ini ikut hilang.
/// Info lagu (judul, artis, cover) disimpan juga, jadi daftar Download tetap
/// muncul dan bisa diputar walau tanpa internet.
class DownloadService {
  DownloadService._();
  static final DownloadService instance = DownloadService._();

  /// Id lagu yang lagi di-download (buat nampilin loading di tombol).
  final ValueNotifier<Set<String>> busy = ValueNotifier({});

  Directory? _dir;
  final Map<String, Map<String, dynamic>> _index = {}; // id -> info lagu

  File get _indexFile => File('${_dir!.path}/index.json');
  String _mp3(String id) => '${_dir!.path}/$id.mp3';
  String _png(String id) => '${_dir!.path}/$id.png';

  Future<void> init() async {
    if (_dir != null) return;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/downloads');
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d;
    try {
      if (await _indexFile.exists()) {
        final list = jsonDecode(await _indexFile.readAsString()) as List;
        for (final e in list) {
          final m = Map<String, dynamic>.from(e as Map);
          final id = m['id'] as String;
          if (File(_mp3(id)).existsSync()) _index[id] = m;
        }
      }
    } catch (_) {}
  }

  Future<void> _saveIndex() =>
      _indexFile.writeAsString(jsonEncode(_index.values.toList()));

  bool has(String id) => _index.containsKey(id);
  String? pathOf(String id) => has(id) ? _mp3(id) : null;

  /// Tandai lagu dari R2 yang sudah pernah di-download.
  List<Song> attach(List<Song> songs) => [
        for (final s in songs)
          has(s.id) ? s.copyWith(localCachePath: _mp3(s.id)) : s,
      ];

  /// Semua lagu yang sudah di-download (dipakai pas offline).
  List<Song> savedSongs() {
    return [
      for (final m in _index.values)
        Song(
          id: m['id'] as String,
          title: m['title'] as String,
          artist: m['artist'] as String,
          durationMs: (m['durationMs'] as num).toInt(),
          r2Key: 'songs/${m['id']}.mp3',
          coverBytes: File(_png(m['id'] as String)).existsSync()
              ? File(_png(m['id'] as String)).readAsBytesSync()
              : null,
          addedAt: DateTime.fromMillisecondsSinceEpoch(
              (m['addedAt'] as num).toInt()),
          localCachePath: _mp3(m['id'] as String),
        ),
    ];
  }

  /// Download satu lagu. Return null kalau sukses, atau pesan error.
  Future<String?> download(Song s) async {
    await init();
    if (has(s.id) || busy.value.contains(s.id)) return null;
    busy.value = {...busy.value, s.id};
    final tmp = File('${_mp3(s.id)}.part');
    try {
      final client = http.Client();
      try {
        final req = http.Request('GET', Uri.parse(R2Service.songUrl(s.id)))
          ..headers.addAll(Config.authHeaders);
        final res = await client.send(req);
        if (res.statusCode != 200) {
          return 'Gagal download (${res.statusCode})';
        }
        await res.stream.pipe(tmp.openWrite());
      } finally {
        client.close();
      }
      await tmp.rename(_mp3(s.id));
      if (s.coverBytes != null) {
        await File(_png(s.id)).writeAsBytes(s.coverBytes!);
      }
      _index[s.id] = {
        'id': s.id,
        'title': s.title,
        'artist': s.artist,
        'durationMs': s.durationMs,
        'addedAt': s.addedAt.millisecondsSinceEpoch,
      };
      await _saveIndex();
      return null;
    } catch (e) {
      if (await tmp.exists()) await tmp.delete();
      return 'Gagal download: $e';
    } finally {
      busy.value = {...busy.value}..remove(s.id);
    }
  }

  /// Hapus file download (lagu tetap ada di R2).
  Future<void> remove(String id) async {
    await init();
    for (final p in [_mp3(id), _png(id)]) {
      final f = File(p);
      if (await f.exists()) await f.delete();
    }
    if (_index.remove(id) != null) await _saveIndex();
  }

  /// Samain judul/artis di daftar offline kalau lagu diedit/dipindah.
  Future<void> updateInfo(String id, {String? title, String? artist}) async {
    await init();
    final m = _index[id];
    if (m == null) return;
    if (title != null) m['title'] = title;
    if (artist != null) m['artist'] = artist;
    await _saveIndex();
  }
}
