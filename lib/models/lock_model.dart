enum InteractionType { none, same, opposite }

/// Represents a physical gate's configuration and current position in the UI.
class Gate {
  final int id;
  int position; // -3 (leftmost) to +3 (rightmost)
  
  // Stores how OTHER gates react when THIS gate is moved.
  // We use a Map to quickly look up affected gates by their ID.
  final Map<int, InteractionType> interactions = {};

  Gate({required this.id, this.position = 0});
}

/// Represents a "snapshot" of all gate positions.
/// The solver uses this to track the state of the lock during search.
class LockState {
  final List<int> positions;

  LockState(this.positions);

  bool get isSolved => positions.every((p) => p == 0);
  bool get isBroken => positions.any((p) => p < -3 || p > 3);

  // We override equality and hashCode so the solver's 'visited' set can 
  // recognize when it has reached the same configuration of positions.
  // Without this, the solver would check the same states over and over.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LockState) return false;
    if (positions.length != other.positions.length) return false;
    for (int i = 0; i < positions.length; i++) {
      if (positions[i] != other.positions[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(positions);
}
