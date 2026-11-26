/// Domain-level contract: the UI and business logic depend on this interface,
/// never on the HTTP implementation. This is what makes fakes possible in tests.
abstract class HealthRepository {
  /// Returns the backend status string, e.g. "UP".
  Future<String> fetchStatus();
}
