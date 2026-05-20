import '../../models/models.dart';

/// Pure, stateless module for mutating a [Session]'s set logs.
///
/// All methods return a new [Session] — no side effects, no ID generation.
class SessionEngine {
  const SessionEngine();

  /// Marks the specified set as completed with the actual reps and weight.
  Session completeSet(
    Session session,
    String exerciseLogId,
    int setNumber, {
    required int actualReps,
    required double actualWeight,
  }) {
    final updatedLogs = session.exerciseLogs.map((log) {
      if (log.id == exerciseLogId) {
        final updatedSets = log.setLogs.map((setLog) {
          if (setLog.setNumber == setNumber) {
            return setLog.copyWith(
              actualReps: actualReps,
              actualWeight: actualWeight,
              completed: true,
            );
          }
          return setLog;
        }).toList();
        return log.copyWith(setLogs: updatedSets);
      }
      return log;
    }).toList();
    return session.copyWith(exerciseLogs: updatedLogs);
  }

  /// Reverts a completed set back to incomplete.
  Session undoCompleteSet(
    Session session,
    String exerciseLogId,
    int setNumber,
  ) {
    final updatedLogs = session.exerciseLogs.map((log) {
      if (log.id == exerciseLogId) {
        final updatedSets = log.setLogs.map((setLog) {
          if (setLog.setNumber == setNumber) {
            return setLog.copyWith(completed: false);
          }
          return setLog;
        }).toList();
        return log.copyWith(setLogs: updatedSets);
      }
      return log;
    }).toList();
    return session.copyWith(exerciseLogs: updatedLogs);
  }

  /// Replaces a single [SetLog] (matched by [SetLog.setNumber]).
  Session updateSetLog(Session session, String exerciseLogId, SetLog setLog) {
    final updatedLogs = session.exerciseLogs.map((log) {
      if (log.id == exerciseLogId) {
        final updatedSets = log.setLogs.map((s) {
          if (s.setNumber == setLog.setNumber) {
            return setLog;
          }
          return s;
        }).toList();
        return log.copyWith(setLogs: updatedSets);
      }
      return log;
    }).toList();
    return session.copyWith(exerciseLogs: updatedLogs);
  }

  /// Appends [newSetLog] to the matching exercise log's set list.
  Session addSet(Session session, String exerciseLogId, SetLog newSetLog) {
    final updatedLogs = session.exerciseLogs.map((log) {
      if (log.id == exerciseLogId) {
        return log.copyWith(setLogs: [...log.setLogs, newSetLog]);
      }
      return log;
    }).toList();
    return session.copyWith(exerciseLogs: updatedLogs);
  }

  /// Removes the set with [setNumber] from the matching exercise log
  /// and renumbers the remaining sets starting at 1.
  Session removeSet(Session session, String exerciseLogId, int setNumber) {
    final updatedLogs = session.exerciseLogs.map((log) {
      if (log.id == exerciseLogId) {
        if (log.setLogs.length <= 1) return log;
        final updatedSetLogs = log.setLogs
            .where((s) => s.setNumber != setNumber)
            .toList();
        for (int i = 0; i < updatedSetLogs.length; i++) {
          updatedSetLogs[i] = updatedSetLogs[i].copyWith(setNumber: i + 1);
        }
        return log.copyWith(setLogs: updatedSetLogs);
      }
      return log;
    }).toList();
    return session.copyWith(exerciseLogs: updatedLogs);
  }
}
