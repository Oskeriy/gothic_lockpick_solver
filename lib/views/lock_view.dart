import 'package:flutter/material.dart';
import '../models/lock_model.dart';
import '../controllers/lock_controller.dart';

class LockView extends StatefulWidget {
  const LockView({super.key});

  @override
  State<LockView> createState() => _LockViewState();
}

class _LockViewState extends State<LockView> {
  final LockController _controller = LockController();
  final ScrollController _scrollController = ScrollController();
  List<Move>? _solution;
  bool _isSolving = false;
  bool _hasSearched = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _solve() async {
    setState(() {
      _isSolving = true;
      _solution = null;
      _hasSearched = false;
    });
    
    final result = await _controller.solve();
    
    if (mounted) {
      setState(() {
        _solution = result;
        _isSolving = false;
        _hasSearched = true;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutQuart,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('GOTHIC LOCKPICK SOLVER', style: theme.textTheme.titleLarge),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSetupSection(theme),
            const SizedBox(height: 16),
            _buildInteractionsSection(theme),
            const SizedBox(height: 24),
            Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: _isSolving ? null : _solve,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 8,
                      disabledBackgroundColor: theme.colorScheme.surface.withOpacity(0.5),
                    ),
                    child: _isSolving 
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.black, strokeWidth: 3),
                        )
                      : const Text('SOLVE LOCK', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 2.0)),
                  ),
                  if (_isSolving)
                    Padding(
                      padding: const EdgeInsets.only(top: 16.0),
                      child: Text(
                        'Searching for optimal path...',
                        style: TextStyle(color: theme.colorScheme.primary.withOpacity(0.7), fontStyle: FontStyle.italic),
                      ),
                    ),
                ],
              ),
            ),
            if (_solution != null) _buildSolution(theme),
            if (_solution == null && !_isSolving && _hasSearched) 
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(
                  child: Text(
                    'No solution found within 20 moves.\nCheck gate positions and connections.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFEF9A9A), fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('1. LOCK SETUP', style: theme.textTheme.titleMedium?.copyWith(fontSize: 14, color: theme.colorScheme.primary)),
            Row(
              children: [
                TextButton(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(40, 24), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  onPressed: () => setState(() => _controller.resetPositions()),
                  child: const Text('RESET POSITIONS', style: TextStyle(color: Color(0xFF90CAF9), fontSize: 10, fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(40, 24), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  onPressed: () => setState(() => _controller.setGateCount(_controller.gateCount)),
                  child: const Text('CLEAR EVERYTHING', style: TextStyle(color: Color(0xFFEF9A9A), fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('GATES:', style: theme.textTheme.bodyMedium?.copyWith(fontSize: 10, letterSpacing: 1.0, fontWeight: FontWeight.bold, color: theme.colorScheme.primary.withOpacity(0.8))),
            const SizedBox(width: 12),
            ...[4, 5, 6, 7].map((count) {
              bool selected = _controller.gateCount == count;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  visualDensity: VisualDensity.standard,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text('$count', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: selected ? Colors.black : theme.colorScheme.primary)),
                  selected: selected,
                  onSelected: (val) {
                    if (val) setState(() => _controller.setGateCount(count));
                  },
                  selectedColor: theme.colorScheme.primary,
                  backgroundColor: theme.colorScheme.surface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide(color: selected ? Colors.transparent : theme.colorScheme.primary.withOpacity(0.4))),
                  showCheckmark: false,
                ),
              );
            }).toList(),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(_controller.gateCount, (index) {
          int gateIdx = _controller.gateCount - 1 - index;
          return _buildGateRow(gateIdx, theme);
        }),
      ],
    );
  }

  Widget _buildGateRow(int gateIdx, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text('G${gateIdx + 1}',
                style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(1.0),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1B18),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: theme.colorScheme.primary.withOpacity(0.2)),
              ),
              child: Row(
                children: [-3, -2, -1, 0, 1, 2, 3].map((pos) {
                  bool selected = _controller.gates[gateIdx].position == pos;
                  bool isCenter = pos == 0;
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _controller.updateGatePosition(gateIdx, pos)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? theme.colorScheme.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(3.0),
                        ),
                        child: Text(
                          pos == 0 ? '•' : (pos > 0 ? '+$pos' : '$pos'),
                          style: TextStyle(
                            color: selected
                                ? Colors.black
                                : (isCenter
                                    ? theme.colorScheme.primary.withOpacity(0.8)
                                    : theme.textTheme.bodyMedium?.color),
                            fontSize: 10,
                            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractionsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('2. INTERACTIONS', style: theme.textTheme.titleMedium?.copyWith(fontSize: 14, color: theme.colorScheme.primary)),
        const SizedBox(height: 6),
        Text(
          'Define gate connections. Tap to cycle: — (None), Same, Opp (Opposite).',
          style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontSize: 10),
        ),
        const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.colorScheme.primary.withOpacity(0.25)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 55),
                      ...List.generate(
                          _controller.gateCount,
                          (i) => SizedBox(
                              width: 44,
                              child: Center(
                                  child: Text('G${i + 1}',
                                      style: TextStyle(
                                          color: theme.colorScheme.primary,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold))))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(_controller.gateCount, (i) {
                    int sourceIdx = _controller.gateCount - 1 - i;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3.0),
                      child: Row(
                        children: [
                          SizedBox(
                              width: 55,
                              child: Text('GATE ${sourceIdx + 1}',
                                  style: TextStyle(
                                      color: theme.colorScheme.primary.withOpacity(0.9),
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold))),
                          ...List.generate(_controller.gateCount, (targetIdx) {
                            if (sourceIdx == targetIdx) {
                              return SizedBox(
                                  width: 44,
                                  height: 32,
                                  child: Center(
                                      child: Container(
                                          width: 4,
                                          height: 4,
                                          decoration: BoxDecoration(
                                              color: theme.colorScheme.secondary.withOpacity(0.4),
                                              shape: BoxShape.circle))));
                            }
                            InteractionType type = _controller.gates[sourceIdx].interactions[targetIdx] ?? InteractionType.none;
                            bool isNone = type == InteractionType.none;
                            return SizedBox(
                              width: 44,
                              height: 32,
                              child: Padding(
                                padding: const EdgeInsets.all(2.0),
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      var next = InteractionType.values[(type.index + 1) % InteractionType.values.length];
                                      _controller.updateInteraction(sourceIdx, targetIdx, next);
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    decoration: BoxDecoration(
                                      color: isNone ? Colors.transparent : theme.colorScheme.primary.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                          color: isNone
                                              ? theme.colorScheme.primary.withOpacity(0.15)
                                              : theme.colorScheme.primary,
                                          width: 1),
                                    ),
                                    child: Center(
                                      child: Text(
                                        isNone ? '—' : (type == InteractionType.same ? 'SAME' : 'OPP.'),
                                        style: TextStyle(
                                          color: isNone ? theme.textTheme.bodyMedium?.color?.withOpacity(0.3) : theme.colorScheme.primary,
                                          fontSize: 8,
                                          fontWeight: isNone ? FontWeight.normal : FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSolution(ThemeData theme) {
    if (_solution == null) return const SizedBox.shrink();

    List<String> formattedMoves = [];
    int i = 0;
    while (i < _solution!.length) {
      int count = 1;
      final currentMove = _solution![i];
      while (i + 1 < _solution!.length &&
          _solution![i + 1].gateId == currentMove.gateId &&
          _solution![i + 1].direction == currentMove.direction) {
        count++;
        i++;
      }
      String dir = currentMove.direction > 0 ? "LEFT (←)" : "RIGHT (→)";
      formattedMoves.add('GATE ${currentMove.gateId + 1}  →  $dir  (x$count)');
      i++;
    }

    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF141210),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.4), width: 2),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.1),
            blurRadius: 20,
            spreadRadius: 2,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.vpn_key, color: theme.colorScheme.primary, size: 20),
              const SizedBox(width: 12),
              Text('SOLUTION', style: theme.textTheme.titleMedium?.copyWith(letterSpacing: 2)),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: Divider(color: Color(0xFF2D261E)),
          ),
          if (_solution!.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('LOCK IS ALREADY OPEN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              ),
            )
          else
            ...formattedMoves.map((moveStr) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(moveStr, style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'monospace', fontWeight: FontWeight.w500)),
            )),
        ],
      ),
    );
  }
}
