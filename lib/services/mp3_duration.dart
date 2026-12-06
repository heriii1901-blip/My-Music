import 'dart:io';
import 'dart:typed_data';

/// Hitung durasi MP3 sendiri (library metadata sempat menghasilkan angka x2).
/// Cukup baca bagian awal file + ukuran total file. Cuma buat MP3 layer 3.
class Mp3Duration {
  static const _br1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320
  ];
  static const _br2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160
  ];

  /// Posisi awal audio setelah tag ID3v2 (0 kalau tidak ada tag).
  /// Butuh minimal 10 byte pertama file.
  static int id3End(Uint8List h) {
    if (h.length >= 10 && h[0] == 0x49 && h[1] == 0x44 && h[2] == 0x33) {
      final size = (h[6] << 21) | (h[7] << 14) | (h[8] << 7) | h[9];
      return 10 + size + ((h[5] & 0x10) != 0 ? 10 : 0);
    }
    return 0;
  }

  /// Dari file lokal (dipakai pas upload). Return milidetik, atau null kalau gagal.
  static Future<int?> fromFile(File f) async {
    final raf = await f.open();
    try {
      final total = await raf.length();
      final head = await raf.read(10);
      final start = id3End(head);
      await raf.setPosition(start);
      final chunk = await raf.read(8192);
      return fromChunk(chunk, start, total);
    } finally {
      await raf.close();
    }
  }

  /// [c] = potongan file yang dimulai dari posisi [chunkOffset],
  /// [totalSize] = ukuran seluruh file. Return milidetik, atau null.
  static int? fromChunk(Uint8List c, int chunkOffset, int totalSize) {
    for (var i = 0; i + 4 <= c.length; i++) {
      if (c[i] != 0xFF || (c[i + 1] & 0xE0) != 0xE0) continue;

      final ver = (c[i + 1] >> 3) & 3; // 0 = v2.5, 2 = v2, 3 = v1
      final layer = (c[i + 1] >> 1) & 3; // 1 = layer III (mp3)
      final brIdx = c[i + 2] >> 4;
      final srIdx = (c[i + 2] >> 2) & 3;
      if (ver == 1 || layer != 1 || brIdx == 0 || brIdx == 15 || srIdx == 3) {
        continue;
      }

      final v1 = ver == 3;
      final kbps = (v1 ? _br1 : _br2)[brIdx];
      final rate = (v1
          ? const [44100, 48000, 32000]
          : ver == 2
              ? const [22050, 24000, 16000]
              : const [11025, 12000, 8000])[srIdx];
      final spf = v1 ? 1152 : 576;
      final mono = ((c[i + 3] >> 6) & 3) == 3;

      // Pastikan ini benar-benar header frame: frame berikutnya juga diawali sync
      final len = (v1 ? 144000 : 72000) * kbps ~/ rate + ((c[i + 2] >> 1) & 1);
      if (i + len + 2 <= c.length &&
          !(c[i + len] == 0xFF && (c[i + len + 1] & 0xE0) == 0xE0)) {
        continue;
      }

      // VBR: jumlah frame tersimpan di header Xing / Info / VBRI
      final side = v1 ? (mono ? 17 : 32) : (mono ? 9 : 17);
      final x = i + 4 + side + ((c[i + 1] & 1) == 0 ? 2 : 0);
      if (x + 12 <= c.length && _isXing(c, x) && (c[x + 7] & 1) != 0) {
        return _ms(_u32(c, x + 8), spf, rate);
      }
      final vb = i + 36;
      if (vb + 18 <= c.length &&
          c[vb] == 0x56 &&
          c[vb + 1] == 0x42 &&
          c[vb + 2] == 0x52 &&
          c[vb + 3] == 0x49) {
        return _ms(_u32(c, vb + 14), spf, rate);
      }

      // CBR: ukuran audio / bitrate
      return ((totalSize - (chunkOffset + i)) * 8 / kbps).round();
    }
    return null;
  }

  static bool _isXing(Uint8List c, int x) {
    final a = c[x], b = c[x + 1], d = c[x + 2], e = c[x + 3];
    return (a == 0x58 && b == 0x69 && d == 0x6E && e == 0x67) || // Xing
        (a == 0x49 && b == 0x6E && d == 0x66 && e == 0x6F); // Info
  }

  static int _u32(Uint8List c, int o) =>
      (c[o] << 24) | (c[o + 1] << 16) | (c[o + 2] << 8) | c[o + 3];

  static int _ms(int frames, int spf, int rate) =>
      (frames * spf * 1000 / rate).round();
}
