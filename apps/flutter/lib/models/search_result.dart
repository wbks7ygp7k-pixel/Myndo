class SearchResult {
  const SearchResult({
    required this.memoryId,
    required this.title,
    required this.snippet,
    required this.type,
    required this.score,
    required this.matchedTerms,
    required this.matchedEntities,
    this.date,
    this.time,
  });

  final int memoryId;
  final String title;
  final String snippet;
  final String type;
  final double score;
  final List<String> matchedTerms;
  final List<String> matchedEntities;
  final String? date;
  final String? time;
}
