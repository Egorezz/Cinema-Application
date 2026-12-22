abstract interface class EpisodeNavigationRepository {
  Future<({int? previousId, int? nextId})> neighbours(int episodeId);
}
