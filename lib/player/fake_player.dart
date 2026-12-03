import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/song.dart';

/// Pemutar PURA-PURA buat ngerevisi tampilan (tanpa suara, tanpa R2).
/// Lagu "jalan" beneran: progres maju, habis lagu lanjut ke berikutnya, loop.
/// Nanti kalau player asli ([PlayerController]) sudah dipasang, file ini dibuang.
/// Satu pemutar buat seluruh app (dipakai HomeScreen dan semua halaman yang di-push)
final FakePlayer fakePlayer = FakePlayer();

class FakePlayer extends ChangeNotifier {
  static const _tick = Duration(milliseconds: 200);

  Song? _current;
  List<Song> _queue = [];
  bool _playing = false;
  double _posMs = 0;
  Timer? _timer;

  /// 0.0 - 1.0. Dipisah dari notifyListeners biar yang rebuild tiap tick
  /// cuma bar progres, bukan seluruh layar.
  final ValueNotifier<double> progress = ValueNotifier(0);

  Song? get current => _current;
  bool get playing => _playing;
  List<Song> get queue => _queue;

  double get _durationMs {
    final d = _current?.durationMs ?? 0;
    return d > 0 ? d.toDouble() : 1;
  }

  /// Klik lagu: lagu baru -> mulai dari awal. Lagu yang sama -> play/pause.
  void play(Song song, List<Song> queue) {
    if (_current?.id == song.id) {
      toggle();
      return;
    }
    _queue = List.of(queue);
    _start(song);
  }

  void toggle() {
    if (_current == null) return;
    _setPlaying(!_playing);
  }

  /// Lompat ke posisi [fraction] (0.0 - 1.0), dipanggil dari bar progres.
  void seek(double fraction) {
    if (_current == null) return;
    final f = fraction.clamp(0.0, 1.0);
    _posMs = f * _durationMs;
    progress.value = f;
  }

  void next() {
    if (_queue.isEmpty || _current == null) return;
    final i = _queue.indexWhere((s) => s.id == _current!.id);
    _start(_queue[(i + 1) % _queue.length]);
  }

  void previous() {
    if (_queue.isEmpty || _current == null) return;
    // Udah lewat 3 detik -> ulang dari awal (kayak Spotify)
    if (_posMs > 3000) {
      _posMs = 0;
      progress.value = 0;
      return;
    }
    final i = _queue.indexWhere((s) => s.id == _current!.id);
    _start(_queue[(i - 1 + _queue.length) % _queue.length]);
  }

  void _start(Song song) {
    _current = song;
    _posMs = 0;
    progress.value = 0;
    _setPlaying(true);
  }

  void _setPlaying(bool value) {
    _playing = value;
    _timer?.cancel();
    if (value) {
      _timer = Timer.periodic(_tick, (_) {
        _posMs += _tick.inMilliseconds;
        if (_posMs >= _durationMs) {
          next(); // habis -> lagu berikutnya, loop balik ke atas
        } else {
          progress.value = _posMs / _durationMs;
        }
      });
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    progress.dispose();
    super.dispose();
  }
}
