import 'package:flutter/material.dart';
import '../models/album.dart';
import '../models/song.dart';
import 'generated_cover.dart';

/// Cover album/artis ala playlist Spotify: kolase cover lagu-lagunya.
/// 1 lagu = cover lagu itu saja, 2+ lagu = kolase 2x2.
class AlbumCover extends StatelessWidget {
  final Album album;

  const AlbumCover({super.key, required this.album});

  Widget _one(Song s) => s.coverBytes != null
      ? Image.memory(s.coverBytes!, fit: BoxFit.cover, gaplessPlayback: true)
      : GeneratedCover(title: s.title);

  @override
  Widget build(BuildContext context) {
    final songs = album.songs;
    if (songs.isEmpty) return GeneratedCover(title: album.name);
    if (songs.length == 1) return _one(songs.first);

    // 2-3 lagu: urutan diulang biar kolase 2x2 tetap penuh
    final tiles = [for (var i = 0; i < 4; i++) songs[i % songs.length]];
    return Column(
      children: [
        for (var r = 0; r < 2; r++)
          Expanded(
            child: Row(
              children: [
                for (var c = 0; c < 2; c++)
                  Expanded(
                    child: SizedBox.expand(child: _one(tiles[r * 2 + c])),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
