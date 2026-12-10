/// The requested title or season does not exist (HTTP 404). A typed error lets the UI show a
/// specific message and lets providers skip retrying, which a generic Exception cannot.
class CatalogNotFoundException implements Exception {
  const CatalogNotFoundException(this.message);

  final String message;

  @override
  String toString() => message;
}
