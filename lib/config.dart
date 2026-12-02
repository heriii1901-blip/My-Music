class Config {
  static const workerUrl = 'https://musikku.my-music1901.workers.dev'; // tanpa "/" di akhir
  static const apiToken = 'ISI_TOKEN_NANTI';

  static Map<String, String> get authHeaders =>
      {'Authorization': 'Bearer $apiToken'};
}
