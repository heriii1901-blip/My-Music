import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../config.dart';
import '../models/song.dart';
import '../services/notif_art.dart';
import '../services/r2_service.dart';

/// Satu pemutar buat seluruh app. Baru dibuat saat pertama dipakai,
/// jadi JustAudioBackground.init di main() sudah jalan duluan.
final PlayerController appPlayer = PlayerController();

class PlayerController extends ChangeNotifier {
  final AudioPlayer player = AudioPlayer();

  /// 0.0 - 1.0, dipisah dari notifyListeners biar yang rebuild cuma bar progres.
  final ValueNotifier<double> progress = ValueNotifier(0);

  List<Song> _playlist = [];
  Song? _current;

  // Dipanggil buat ngisi durasi asli lagu.
  void Function(String songId, int durationMs)? onDuration;

  Song? get current => _current;
  bool get playing => player.playing;
  List<Song> get queue => _playlist;

  PlayerController() {
    // Loop terus: habis lagu terakhir balik ke lagu pertama
    player.setLoopMode(LoopMode.all);

    // Lagu berubah (otomatis / next / prev / dari notifikasi)
    player.currentIndexStream.listen((i) {
      if (i != null && i >= 0 && i < _playlist.length) {
        _current = _playlist[i];
        progress.value = 0;
        notifyListeners();
      }
    });

    // Play / pause (termasuk dari notifikasi dan lock screen)
    player.playingStream.listen((_) => notifyListeners());

    player.durationStream.listen((d) {
      final i = player.currentIndex;
      if (d != null && i != null && i >= 0 && i < _playlist.length) {
        onDuration?.call(_playlist[i].id, d.inMilliseconds);
      }
    });

    player.positionStream.listen((pos) {
      final total =
          player.duration?.inMilliseconds ?? _current?.durationMs ?? 0;
      if (total > 0) {
        progress.value = (pos.inMilliseconds / total).clamp(0.0, 1.0);
      }
    });
  }

  // File lokal kalau ada, kalau nggak streaming dari R2 lewat Worker.
  AudioSource _sourceOf(Song s) {
    final tag = MediaItem(
      id: s.id,
      title: s.title,
      artist: s.artist,
      artUri: NotifArt.cached(s.id), // cover bulat buat notifikasi
    );
    final path = s.localCachePath;
    if (path != null && File(path).existsSync()) {
      return AudioSource.file(path, tag: tag);
    }
    return AudioSource.uri(
      Uri.parse(R2Service.songUrl(s.id)),
      headers: Config.authHeaders,
      tag: tag,
    );
  }

  /// Putar [song]. [queue] = urutan lagu yang lagi tampil di list.
  /// Return null kalau sukses, atau pesan error kalau gagal.
  Future<String?> play(Song song, List<Song> queue) async {
    final index = queue.indexWhere((s) => s.id == song.id);
    if (index == -1) return 'Lagu tidak ditemukan di daftar';

    try {
      _playlist = List.of(queue);
      _current = song;
      progress.value = 0;
      notifyListeners();
      // Pastikan cover bulat lagu yang diketuk sudah jadi sebelum diputar
      await NotifArt.forSong(song.id, song.coverBytes);
      await player.setAudioSource(
        ConcatenatingAudioSource(
          children: [for (final s in queue) _sourceOf(s)],
        ),
        initialIndex: index,
        initialPosition: Duration.zero,
      );
      player.play(); // tanpa await, future-nya baru selesai pas lagu habis
      return null;
    } catch (e) {
      return 'Gagal memutar lagu: $e';
    }
  }

  Future<void> toggle() => player.playing ? player.pause() : player.play();

  /// Kalau lagu [id] lagi diputar (mis. baru dihapus), hentikan pemutar.
  Future<void> stopIf(String id) async {
    if (_current?.id != id) return;
    await player.stop();
    _current = null;
    _playlist = [];
    progress.value = 0;
    notifyListeners();
  }

  /// [fraction] 0.0 - 1.0, dipanggil dari bar progres.
  Future<void> seek(double fraction) async {
    final total = player.duration?.inMilliseconds ?? _current?.durationMs ?? 0;
    if (total <= 0) return;
    final f = fraction.clamp(0.0, 1.0);
    await player.seek(Duration(milliseconds: (f * total).round()));
  }

  Future<void> next() => player.seekToNext();

  Future<void> previous() async {
    // Udah lewat 3 detik -> "prev" = ulang dari awal (kayak Spotify)
    if (player.position > const Duration(seconds: 3)) {
      await player.seek(Duration.zero);
    } else {
      await player.seekToPrevious();
    }
  }

  @override
  void dispose() {
    player.dispose();
    progress.dispose();
    super.dispose();
  }
}
