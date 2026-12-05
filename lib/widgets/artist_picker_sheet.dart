import 'package:flutter/material.dart';

/// Bottom sheet buat milih artis/grup tujuan. Ada kolom cari di atas daftar.
/// Ketik nama yang belum ada -> muncul pilihan "Tambah ...".
/// Return nama yang dipilih, atau null kalau dibatalkan.
Future<String?> showArtistPickerSheet(
  BuildContext context,
  List<String> artists, {
  String? exclude,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ArtistPickerSheet(artists: artists, exclude: exclude),
  );
}

class _ArtistPickerSheet extends StatefulWidget {
  final List<String> artists;
  final String? exclude;

  const _ArtistPickerSheet({required this.artists, this.exclude});

  @override
  State<_ArtistPickerSheet> createState() => _ArtistPickerSheetState();
}

class _ArtistPickerSheetState extends State<_ArtistPickerSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _ctrl.text.trim();
    final ql = q.toLowerCase();
    final ex = widget.exclude?.toLowerCase();
    final options = widget.artists
        .where((a) => a.toLowerCase() != ex && a.toLowerCase().contains(ql))
        .toList();
    final exists = widget.artists.any((a) => a.toLowerCase() == ql);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pilih artis/grup',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: TextField(
              controller: _ctrl,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.words,
              textAlignVertical: TextAlignVertical.center,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                prefixIcon: const Icon(Icons.search, size: 20),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 40, minHeight: 40),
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
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                if (q.isNotEmpty && !exists)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.add_circle_outline),
                    title: Text('Tambah "$q"'),
                    onTap: () => Navigator.pop(context, q),
                  ),
                for (final a in options)
                  ListTile(
                    dense: true,
                    title: Text(a),
                    onTap: () => Navigator.pop(context, a),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
