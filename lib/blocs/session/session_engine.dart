import '../../models/models.dart';

/// Pure, stateless module for mutating a [Session]'s set logs.
///
/// All methods return a new [Session] — no side effects, no ID generation.
class SessionEngine {
  const SessionEngine();

  /// Marks the specified set as completed with the actual reps and weight.
  /// Also starts a new rest timer for the next set.
  Session completeSet(
    Session session,
    String exerciseLogId,
    int setNumber, {
    required int actualReps,
    required double actualWeight,
    required int restDurationSeconds,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    final restStart = session.restStartedAt;
    var didComplete = false;

    final updatedLogs = session.exerciseLogs.map((log) {
      if (log.id == exerciseLogId) {
        final updatedSets = log.setLogs.map((setLog) {
          if (setLog.setNumber == setNumber) {
            didComplete = true;
            final actualRest = restStart != null
                ? currentTime.difference(restStart).inSeconds
                : 0;
            return setLog.copyWith(
              actualReps: actualReps,
              actualWeight: actualWeight,
              completed: true,
              actualRestSeconds: actualRest,
            );
          }
          return setLog;
        }).toList();
        return log.copyWith(setLogs: updatedSets);
      }
      return log;
    }).toList();

    if (!didComplete) return session;

    return session.copyWith(
      exerciseLogs: updatedLogs,
      restStartedAt: currentTime,
      restDurationSeconds: restDurationSeconds,
    );
  }

  /// Reverts a completed set back to incomplete and clears the rest timer.
  Session undoCompleteSet(
    Session session,
    String exerciseLogId,
    int setNumber,
  ) {
    final updatedLogs = session.exerciseLogs.map((log) {
      if (log.id == exerciseLogId) {
        final updatedSets = log.setLogs.map((setLog) {
          if (setLog.setNumber == setNumber) {
            return setLog.copyWith(completed: false, actualRestSeconds: 0);
          }
          return setLog;
        }).toList();
        return log.copyWith(setLogs: updatedSets);
      }
      return log;
    }).toList();
    return Session(
      id: session.id,
      programId: session.programId,
      programName: session.programName,
      startedAt: session.startedAt,
      completedAt: session.completedAt,
      exerciseLogs: updatedLogs,
      restStartedAt: null,
      restDurationSeconds: null,
    );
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

  /// Clears the active rest timer without completing a set.
  Session skipRest(Session session) {
    return Session(
      id: session.id,
      programId: session.programId,
      programName: session.programName,
      startedAt: session.startedAt,
      completedAt: session.completedAt,
      exerciseLogs: session.exerciseLogs,
      restStartedAt: null,
      restDurationSeconds: null,
    );
  }

  /// Updates the target rest duration for the current or next rest period.
  Session adjustRestDuration(Session session, int seconds) {
    return session.copyWith(restDurationSeconds: seconds);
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
