import 'media_title.dart';

/// One page of catalog titles. [page] is zero-based.
class TitlePage {
  const TitlePage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.totalItems,
  });

  final List<MediaTitle> items;
  final int page;
  final int totalPages;
  final int totalItems;

  bool get hasMore => page + 1 < totalPages;
}
