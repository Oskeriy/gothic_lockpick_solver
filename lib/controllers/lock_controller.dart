import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/lock_model.dart';

class Move {
  final int gateId;
  final int direction; // 1 for Right (increases pos), -1 for Left (decreases pos)

  Move(this.gateId, this.direction);

  @override
  String toString() =>
      'Gate ${gateId + 1} ${direction > 0 ? "RIGHT (→)" : "LEFT (←)"}';
}

class LockController {
  int gateCount = 7;
  List<Gate> gates = [];

  LockController() {
    _initializeGates();
  }

  void _initializeGates() {
    gates = List.generate(gateCount, (index) => Gate(id: index));
  }

  void setGateCount(int count) {
    gateCount = count;
    _initializeGates();
  }

  void resetPositions() {
    for (var gate in gates) {
      gate.position = 0;
    }
  }

  void updateGatePosition(int id, int position) {
    gates[id].position = position;
  }

  void updateInteraction(int sourceId, int targetId, InteractionType type) {
    if (sourceId == targetId) return;
    gates[sourceId].interactions[targetId] = type;
  }

  LockState getCurrentState() {
    return LockState(gates.map((g) => g.position).toList());
  }

  /// Moves a gate and applies its interactions.
  /// Checks the primary gate's bounds immediately (physical stop),
  /// then applies side-effects and returns the resulting state.
  static LockState applyMove(
      LockState state, Move move, List<Gate> gateConfigs) {
    var newPositions = List<int>.from(state.positions);

    // 1. Move the primary gate
    newPositions[move.gateId] += move.direction;

    // Physical stop: if the primary gate exceeds bounds, the move is illegal.
    // Return a broken state so the solver discards this path.
    if (newPositions[move.gateId] < -3 || newPositions[move.gateId] > 3) {
      return LockState(newPositions);
    }

    // 2. Apply side-effects (interactions)
    final sourceGateConfig = gateConfigs[move.gateId];
    sourceGateConfig.interactions.forEach((targetId, type) {
      if (type == InteractionType.same) {
        newPositions[targetId] += move.direction;
      } else if (type == InteractionType.opposite) {
        newPositions[targetId] -= move.direction;
      }
    });

    return LockState(newPositions);
  }

  Future<List<Move>?> solve() async {
    final initialState = getCurrentState();
    if (initialState.isSolved) return [];
    return await compute(_solveLock, _SolverTask(initialState, gates));
  }
}

// ---------------------------------------------------------------------------
// Solver internals
// ---------------------------------------------------------------------------

class _SolverTask {
  final LockState initialState;
  final List<Gate> gateConfigs;
  _SolverTask(this.initialState, this.gateConfigs);
}

class _Node {
  final LockState state;
  final List<Move> path;
  final int gatesUsed;
  final Set<int> touchedIds;

  _Node(this.state, this.path, this.gatesUsed, this.touchedIds);
}

/// Dijkstra-style BFS: primary cost = number of distinct gates touched,
/// tiebreaker = path length. This naturally minimises gate switches.
List<Move>? _solveLock(_SolverTask task) {
  final queue = SplayTreeSet<_Node>((a, b) {
    final cmp = a.gatesUsed.compareTo(b.gatesUsed);
    if (cmp != 0) return cmp;
    final cmp2 = a.path.length.compareTo(b.path.length);
    if (cmp2 != 0) return cmp2;
    return a.hashCode.compareTo(b.hashCode); // tiebreak for set uniqueness
  });

  final visited = <LockState>{};

  queue.add(_Node(task.initialState, [], 0, {}));
  visited.add(task.initialState);

  while (queue.isNotEmpty) {
    final node = queue.first;
    queue.remove(node);

    if (node.path.length >= 1000) continue;

    for (int i = 0; i < task.gateConfigs.length; i++) {
      for (int dir in [1, -1]) {
        final nextState = LockController.applyMove(
            node.state, Move(i, dir), task.gateConfigs);

        if (nextState.isBroken) continue;

        final newTouched = {...node.touchedIds, i};
        final newGatesUsed = newTouched.length;

        if (nextState.isSolved) {
          final rawPath = [...node.path, Move(i, dir)];
          // Post-process: cancel opposites first, then batch by gate
          final cancelled = _cancelOpposites(rawPath);
          return _optimizePath(cancelled, task.gateConfigs);
        }

        if (!visited.contains(nextState)) {
          visited.add(nextState);
          queue.add(_Node(
            nextState,
            [...node.path, Move(i, dir)],
            newGatesUsed,
            newTouched,
          ));
        }
      }
    }
  }

  return null;
}

// ---------------------------------------------------------------------------
// Path optimisation
// ---------------------------------------------------------------------------

/// Repeatedly removes adjacent opposite moves on the same gate until stable.
/// e.g. [G1←, G1→] → []
List<Move> _cancelOpposites(List<Move> path) {
  final result = <Move>[];
  for (final move in path) {
    if (result.isNotEmpty &&
        result.last.gateId == move.gateId &&
        result.last.direction == -move.direction) {
      result.removeLast();
    } else {
      result.add(move);
    }
  }
  // Recurse until no more cancellations are possible
  return result.length == path.length ? result : _cancelOpposites(result);
}

/// Reorders moves to batch same-gate moves together where safe,
/// minimising the number of gate switches in the final instruction list.
///
/// A move can be pulled forward past intervening moves only when none of
/// those intervening moves interact (directly or via the gate config) with
/// the gate being batched.
List<Move> _optimizePath(List<Move> path, List<Gate> gateConfigs) {
  if (path.isEmpty) return path;

  final result = <Move>[];
  final remaining = List<Move>.from(path);

  while (remaining.isNotEmpty) {
    final current = remaining.removeAt(0);
    result.add(current);

    // Try to pull forward any later moves on the same gate,
    // skipping over moves that are independent of it.
    int i = 0;
    while (i < remaining.length) {
      final candidate = remaining[i];
      if (candidate.gateId == current.gateId) {
        final between = remaining.sublist(0, i);
        if (_allIndependent(current.gateId, between, gateConfigs)) {
          result.add(candidate);
          remaining.removeAt(i);
          continue; // don't increment — next element slides into position i
        }
      }
      i++;
    }
  }

  return result;
}

/// Returns true if none of the [moves] have any interaction with [gateId].
/// Checks both directions: does the intervening gate affect gateId, and
/// does gateId affect the intervening gate?
bool _allIndependent(int gateId, List<Move> moves, List<Gate> gateConfigs) {
  for (final move in moves) {
    if (move.gateId == gateId) return false;

    final movingGate = gateConfigs[move.gateId];
    if (movingGate.interactions.containsKey(gateId)) return false;

    final ourGate = gateConfigs[gateId];
    if (ourGate.interactions.containsKey(move.gateId)) return false;
  }
  return true;
}