import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import '../models/song.dart';
import '../services/cover_search.dart';
import '../services/mp3_duration.dart';
import '../services/r2_service.dart';
import '../widgets/generated_cover.dart';

class UploadScreen extends StatefulWidget {
  // Nama artis yang sudah ada, buat pilihan cepat (masuk ke grup yang sama)
  final List<String> existingArtists;

  const UploadScreen({super.key, this.existingArtists = const []});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _titleCtrl = TextEditingController();
  final _artistCtrl = TextEditingController();
  final _artistSearchCtrl = TextEditingController();
  final _coverKey = GlobalKey();

  PlatformFile? _file;
  bool _artistOpen = false; // daftar artis lagi kebuka atau nggak
  int _variant = 0;
  bool _saving = false;
  bool _searching = false;
  Uint8List? _pickedCover; // cover asli hasil pilihan dari pencarian

  @override
  void dispose() {
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _artistSearchCtrl.dispose();
    super.dispose();
  }

  bool get _hasTitle => _titleCtrl.text.trim().isNotEmpty;
  bool get _canSave => _hasTitle && _file != null && !_saving;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3'],
    );
    if (result == null) return;
    final f = result.files.single;
    setState(() {
      _file = f;
      // Judul kosong -> isi otomatis dari nama file
      if (!_hasTitle) {
        _titleCtrl.text =
            f.name.replaceAll(RegExp(r'\.mp3$', caseSensitive: false), '');
      }
    });
  }

  void _generateCover() {
    setState(() {
      _pickedCover = null; // balik ke cover hasil generate
      _variant++;
    });
  }

  void _pickArtist(String name) {
    setState(() {
      _artistCtrl.text = name;
      _artistOpen = false;
      _artistSearchCtrl.clear();
    });
  }

  // Kotak "Pilih artis/grup": ketuk buat buka daftar + kolom cari
  Widget _buildArtistPicker(ColorScheme color) {
    final selected = _artistCtrl.text.trim();
    final q = _artistSearchCtrl.text.trim();
    final ql = q.toLowerCase();
    final matches = widget.existingArtists
        .where((a) => a.toLowerCase().contains(ql))
        .toList();
    final exists = widget.existingArtists.any((a) => a.toLowerCase() == ql);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: color.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _artistOpen = !_artistOpen),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selected.isEmpty ? 'Pilih artis/grup' : selected,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: selected.isEmpty
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: selected.isEmpty
                            ? color.onSurfaceVariant
                            : color.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    _artistOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: color.outline,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !_artistOpen
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 40,
                          child: TextField(
                            controller: _artistSearchCtrl,
                            onChanged: (_) => setState(() {}),
                            textCapitalization: TextCapitalization.words,
                            textAlignVertical: TextAlignVertical.center,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                              prefixIcon: const Icon(Icons.search, size: 20),
                              prefixIconConstraints: const BoxConstraints(
                                  minWidth: 40, minHeight: 40),
                              hintText: 'Cari atau tulis artis baru',
                              hintStyle: const TextStyle(fontSize: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 220),
                          child: ListView(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            children: [
                              if (q.isNotEmpty && !exists)
                                ListTile(
                                  dense: true,
                                  leading:
                                      const Icon(Icons.add_circle_outline),
                                  title: Text('Tambah "$q"'),
                                  onTap: () => _pickArtist(q),
                                ),
                              for (final a in matches)
                                ListTile(
                                  dense: true,
                                  title: Text(a),
                                  trailing: a.toLowerCase() ==
                                          selected.toLowerCase()
                                      ? const Icon(Icons.check, size: 18)
                                      : null,
                                  onTap: () => _pickArtist(a),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _searchRealCover() async {
    setState(() => _searching = true);
    try {
      final results = await CoverSearch.search(
        _titleCtrl.text.trim(),
        _artistCtrl.text.trim(),
      );
      if (!mounted) return;
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cover asli tidak ketemu, coba ubah judul / artis'),
          ),
        );
        return;
      }

      final picked = await showModalBottomSheet<CoverResult>(
        context: context,
        isScrollControlled: true,
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pilih cover',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: results.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemBuilder: (ctx, i) {
                      final r = results[i];
                      return InkWell(
                        onTap: () => Navigator.pop(ctx, r),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  r.thumbUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(r.album,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                            Text(r.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (picked == null) return;

      final bytes = await CoverSearch.downloadAsPng(picked.artUrl);
      if (!mounted) return;
      setState(() => _pickedCover = bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal ambil cover: $e')));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    Uint8List? coverBytes = _pickedCover;
      if (coverBytes == null) {
      final boundary =
          _coverKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        coverBytes = data?.buffer.asUint8List();
      }
    }

    if (!mounted) return;

    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final title = _titleCtrl.text.trim();
    final artist = _artistCtrl.text.trim().isEmpty
        ? 'Tidak diketahui'
        : _artistCtrl.text.trim();
    final addedAt = DateTime.now();

    try {
      // Baca durasi asli dari file mp3
      // Durasi dihitung sendiri (library metadata sempat salah x2)
      var durationMs = 0;
      try {
        durationMs = await Mp3Duration.fromFile(File(_file!.path!)) ?? 0;
      } catch (_) {}
      if (durationMs == 0) {
        try {
          final meta = readMetadata(File(_file!.path!), getImage: false);
          durationMs = meta.duration?.inMilliseconds ?? 0;
        } catch (_) {}
      }

      await R2Service().uploadSong(
        id: id,
        title: title,
        artist: artist,
        durationMs: durationMs,
        addedAt: addedAt,
        file: File(_file!.path!),
        cover: coverBytes,
      );

      if (!mounted) return;
      Navigator.pop(
        context,
        Song(
          id: id,
          title: title,
          artist: artist,
          durationMs: durationMs,
          r2Key: 'songs/$id.mp3',
          coverBytes: coverBytes,
          addedAt: addedAt,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Upload gagal: $e')));
    }
  }

  String _formatSize(int bytes) =>
      '${(bytes / 1048576).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Upload Lagu')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Judul
            TextField(
              controller: _titleCtrl,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                labelText: 'Judul lagu',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 1b. Artis / grup: ketuk buat buka daftar (ada kolom cari)
            _buildArtistPicker(color),
            const SizedBox(height: 16),

            // 2. Kotak upload MP3 (putus-putus, jadi garis penuh kalau sudah dipilih)
            InkWell(
              onTap: _pickFile,
              borderRadius: BorderRadius.circular(16),
              child: CustomPaint(
                painter: _BorderPainter(
                  color: _file == null ? color.outline : Colors.greenAccent,
                  dashed: _file == null,
                ),
                child: SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: _file == null
                          ? [
                              Icon(Icons.music_note_rounded,
                                  size: 52, color: color.outline),
                              const SizedBox(height: 8),
                              Text(
                                'Upload MP3',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: color.outline,
                                ),
                              ),
                            ]
                          : [
                              const Icon(Icons.check_circle,
                                  size: 52, color: Colors.greenAccent),
                              const SizedBox(height: 8),
                              Text(
                                _file!.name,
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_formatSize(_file!.size)} • ketuk buat ganti',
                                style: TextStyle(
                                    fontSize: 12, color: color.outline),
                              ),
                            ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 3. Cover
            const Text('Cover',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                      child: _pickedCover != null
                        ? Image.memory(_pickedCover!, fit: BoxFit.cover)
                        : RepaintBoundary(
                            key: _coverKey,
                            child: GeneratedCover(
                              // belum ada judul -> cover contoh dulu
                              title: _hasTitle
                                  ? _titleCtrl.text.trim()
                                  : 'Judul lagu',
                              variant: _variant,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: FilledButton.tonalIcon(
                onPressed: _generateCover,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Generate ulang'),
              ),
            ),
            const SizedBox(height: 32),

            Center(
              child: OutlinedButton.icon(
                onPressed: _hasTitle && !_searching ? _searchRealCover : null,
                icon: _searching
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.image_search),
                label: const Text('Cari cover asli'),
              ),
            ),
            const SizedBox(height: 16),

            // Simpan
            FilledButton(
              onPressed: _canSave ? _save : null,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Simpan',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gambar border kotak: putus-putus (dashed) atau garis penuh.
class _BorderPainter extends CustomPainter {
  final Color color;
  final bool dashed;

  _BorderPainter({required this.color, required this.dashed});

  @override
  void paint(Canvas canvas, Size size) {
    const sw = 2.0;
    const dash = 8.0;
    const gap = 6.0;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw;

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(sw / 2, sw / 2, size.width - sw, size.height - sw),
        const Radius.circular(16),
      ));

    if (!dashed) {
      canvas.drawPath(path, paint);
      return;
    }

    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, min(d + dash, metric.length)),
          paint,
        );
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      old.color != color || old.dashed != dashed;
}
