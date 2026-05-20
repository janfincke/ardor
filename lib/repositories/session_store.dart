import '../models/models.dart';

/// Aggregate-level storage for [Session].
///
/// Callers work with whole sessions — the interface hides the underlying
/// schema (sessions → exercise_logs → set_logs).
abstract class SessionStore {
  Future<Session?> load(String id);
  Future<void> save(Session session);
  Future<void> delete(String id);
  Future<List<Session>> getCompleted();
  Future<Session?> getInProgress({Duration? maxAge});
}
