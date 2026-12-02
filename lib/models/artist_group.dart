import 'song.dart';

// Satu grup = satu nama artis, isinya kumpulan lagu.
// Nama dicocokkan tanpa peduli huruf besar/kecil ("neck deep" = "Neck Deep").
class ArtistGroup {
  final String name;
  final List<Song> songs;

  const ArtistGroup(this.name, this.songs);

  // Cover grup = cover lagu pertama yang punya cover
  Song? get coverSong => songs.where((s) => s.coverBytes != null).firstOrNull;

  static List<ArtistGroup> from(List<Song> all) {
    final names = <String, String>{}; // kunci huruf kecil -> nama yang ditampilkan
    final map = <String, List<Song>>{};

    for (final s in all) {
      final raw = s.artist.trim();
      final name = raw.isEmpty ? 'Tidak diketahui' : raw;
      final key = name.toLowerCase();
      names.putIfAbsent(key, () => name);
      map.putIfAbsent(key, () => []).add(s);
    }

    final groups = [
      for (final e in map.entries) ArtistGroup(names[e.key]!, e.value),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return groups;
  }
}
