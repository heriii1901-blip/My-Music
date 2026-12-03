import '../models/album.dart';
import '../models/song.dart';

// true = pakai data contoh (tanpa token/R2) buat ngerevisi tampilan.
// Ganti ke false kalau mau pakai lagu asli dari R2.
const bool kDemoMode = false;

class DemoData {
  static const _data = <(String, String, List<(String, int)>)>[
    ('Midnight Static', 'Lumen Arcade', [
      ('Neon Rooftops', 214),
      ('Paper Satellites', 187),
      ('Static Hearts', 241),
      ('Glass Highway', 203),
      ('Afterglow Drive', 229),
    ]),
    ('Salt & Honey', 'Marlow Finch', [
      ('Honeycomb Mornings', 196),
      ('Salt on My Tongue', 221),
      ('Slow Burn Summer', 248),
      ('Porch Light Hymn', 175),
    ]),
    ('Paper Lanterns', 'Hana Vireo', [
      ('Lantern Season', 232),
      ('Quiet Rivers', 208),
      ('Cherry Rain', 191),
      ('Last Train to Sora', 255),
      ('Origami Hearts', 183),
    ]),
    ('Hollow Parade', 'The Gray Orchard', [
      ('Marching Ghosts', 217),
      ('Orchard Lights', 199),
      ('Rust & Ribbon', 236),
      ('Hollow Parade', 224),
    ]),
    ('Velvet Circuit', 'Nova Kestrel', [
      ('Chrome Lullaby', 205),
      ('Velvet Circuit', 243),
      ('Midnight Modem', 189),
      ('Pulse Garden', 212),
      ('Sleepwalk Protocol', 231),
    ]),
    ('Dust & Daylight', 'Ember Row', [
      ('Gravel Roads', 198),
      ('Dust & Daylight', 226),
      ('Borrowed Sunsets', 215),
      ('Wildfire Letters', 247),
    ]),
    ('Tidal Letters', 'Orla Brandt', [
      ('Tidal Letters', 209),
      ('Harbor Lights', 193),
      ('Seaglass', 238),
      ('Low Tide Lullaby', 181),
      ('Anchor Song', 222),
    ]),
    ('Concrete Garden', 'Kid Rowan', [
      ('Concrete Garden', 201),
      ('Bus Stop Poetry', 186),
      ('Rooftop Rain', 233),
      ('Graffiti Hearts', 219),
    ]),
    ('Cold Coffee Club', 'Juniper & Sage', [
      ('Cold Coffee', 177),
      ('Sunday Static', 204),
      ('Window Seat', 216),
      ('Late Night Diner', 239),
      ('Two Sugars', 168),
    ]),
  ];

  static List<Album> albums() {
    final result = <Album>[];
    for (var i = 0; i < _data.length; i++) {
      final (name, artist, tracks) = _data[i];
      final songs = <Song>[];
      for (var j = 0; j < tracks.length; j++) {
        final (title, seconds) = tracks[j];
        songs.add(Song(
          id: 'demo-$i-$j',
          title: title,
          artist: artist,
          durationMs: seconds * 1000,
          r2Key: 'demo/$i-$j.mp3',
          addedAt: DateTime(2026, 11, 1).add(Duration(days: i * 3 + j)),
          // Contoh lagu yang sudah di-download (muncul di folder Download)
          localCachePath: (i + j) % 3 == 0 ? '/demo/$i-$j.mp3' : null,
        ));
      }
      result.add(Album(name: name, artist: artist, songs: songs));
    }
    return result;
  }

  // Contoh lagu favorit (muncul di folder Favorit)
  static Set<String> favoriteIds(List<Album> albums) {
    final ids = <String>{};
    for (var i = 0; i < albums.length; i++) {
      for (var j = 0; j < albums[i].songs.length; j++) {
        if ((i * 2 + j) % 4 == 0) ids.add(albums[i].songs[j].id);
      }
    }
    return ids;
  }
}
