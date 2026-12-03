import 'artist_group.dart';
import 'song.dart';

class Album {
  final String name;
  final String artist;
  final List<Song> songs;

  const Album({required this.name, required this.artist, required this.songs});

  // Sementara: kelompokkan per artis (nama artis dipakai sebagai nama album).
  // TODO: ganti ke field `album` di Song kalau sudah ada
  static List<Album> groupByArtist(List<Song> songs) => [
        for (final g in ArtistGroup.from(songs))
          Album(name: g.name, artist: g.name, songs: g.songs),
      ];
}
