import 'package:flutter/material.dart';
import '../models/artist_group.dart';
import '../models/song.dart';
import '../widgets/now_playing_bar.dart';
import '../widgets/song_tile.dart';

class GroupScreen extends StatefulWidget {
  final ArtistGroup group;
  final String? playingId;
  final Set<String> favoriteIds;
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;

  const GroupScreen({
    super.key,
    required this.group,
    required this.playingId,
    required this.favoriteIds,
    required this.onPlay,
    required this.onToggleFavorite,
  });

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  String? _playingId;
  late final Set<String> _favIds = {...widget.favoriteIds};

  @override
  void initState() {
    super.initState();
    _playingId = widget.playingId;
  }

  @override
  Widget build(BuildContext context) {
    // Terbaru di atas. TODO: urutan, pin, pilih, hapus dipasang di sini
    final songs = [...widget.group.songs]
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));

    return Scaffold(
      appBar: AppBar(title: Text(widget.group.name)),
      bottomNavigationBar: const NowPlayingBar(),
      body: ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, i) {
          final song = songs[i];
          return SongTile(
            song: song,
            isPlaying: song.id == _playingId,
            isFavorite: _favIds.contains(song.id),
            onTap: () {
              setState(() => _playingId = song.id);
              widget.onPlay(song, songs);
            },
            onFavorite: () {
              setState(() {
                if (!_favIds.remove(song.id)) _favIds.add(song.id);
              });
              widget.onToggleFavorite(song);
            },
          );
        },
      ),
    );
  }
}
