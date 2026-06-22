import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/lock_model.dart';

class Move {
  final int gateId;
  final int direction; // 1 for Right (increases pos), -1 for Left (decreases pos)

  Move(this.gateId, this.direction);

  @override
  String toString() => 'Gate ${gateId + 1} ${direction > 0 ? "right" : "left"}';
}

class LockController {
  int gateCount = 7;
  List<Gate> gates = [];

  LockController() {
    _initializeGates();
  }

  void _initializeGates() {
    gates = List.generate(gateCount, (index) {
      return Gate(id: index);
    });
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
    // Convert current gate positions into a simple LockState for the solver
    return LockState(gates.map((g) => g.position).toList());
  }

  /// Core logic: moves a gate and applies its interactions based on gate configuration.
  /// Made static so it can be called safely inside a background isolate.
  static LockState applyMove(LockState state, Move move, List<Gate> gateConfigs) {
    var newPositions = List<int>.from(state.positions);
    
    // 1. Move the gate itself
    newPositions[move.gateId] += move.direction;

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

    // 'compute' runs the BFS search in a separate isolate to keep the UI smooth
    return await compute(_solveLock, _SolverTask(initialState, gates));
  }
}

class _SolverTask {
  final LockState initialState;
  final List<Gate> gateConfigs;
  _SolverTask(this.initialState, this.gateConfigs);
}

class _Node {
  final LockState state;
  final List<Move> path;
  _Node(this.state, this.path);
}


/// BFS solver function that runs in a background isolate.
List<Move>? _solveLock(_SolverTask task) {
  final queue = Queue<_Node>();
  final visited = <LockState>{};

  queue.add(_Node(task.initialState, []));
  visited.add(task.initialState);

  while (queue.isNotEmpty) {
    final node = queue.removeFirst();

    // Limit search depth to 20 moves to keep the solution practical
    if (node.path.length >= 200) continue;

    for (int i = 0; i < task.gateConfigs.length; i++) {
      for (int dir in [1, -1]) {
        final nextState = LockController.applyMove(node.state, Move(i, dir), task.gateConfigs);
        
        if (nextState.isBroken) continue;
        
        if (nextState.isSolved) {
          return [...node.path, Move(i, dir)];
        }
        
        if (!visited.contains(nextState)) {
          visited.add(nextState);
          queue.add(_Node(nextState, [...node.path, Move(i, dir)]));
        }
      }
    }
  }

  return null; // No solution found
}
