import '../models/source.dart';

abstract interface class SourceRepository {
  List<Source> getActiveSources();
  Source? getById(String sourceId);
  Source createSource({
    required String title,
    String author = '',
    SourceType type = SourceType.book,
    int colorIndex = 0,
  });
  void updateSource(Source source);
  void deleteSource(String sourceId, PendingDeleteMode mode);
}
