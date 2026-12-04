import 'queens_logic.dart';

/// Solvers for Permaisuri: an exact one that counts answers, and a
/// human-style one that uses the same named reasoning steps a person does.
/// The human-style solver rates levels and powers hints.

// ---- Exact solver ------------------------------------------------------------

/// How many answers [p] has, stopping at [limit].
int countSolutions(QueensPuzzle p, {int limit = 2}) {
  var count = 0;
  _search(p, (_) => ++count < limit);
  return count;
}

/// Up to [limit] answers, each as queen cells ascending.
List<List<int>> findSolutions(QueensPuzzle p, {int limit = 2}) {
  final out = <List<int>>[];
  _search(p, (cols) {
    out.add([for (var r = 0; r < p.size; r++) r * p.size + cols[r]]);
    return out.length < limit;
  });
  return out;
}

/// The answer's queen cells, ascending, or null when there is none.
List<int>? solveExact(QueensPuzzle p) {
  List<int>? found;
  _search(p, (cols) {
    found = [for (var r = 0; r < p.size; r++) r * p.size + cols[r]];
    return false;
  });
  return found;
}

/// Row by row backtracking. [onAnswer] gets the column of each row's queen
/// and returns whether to keep searching.
void _search(QueensPuzzle p, bool Function(List<int> cols) onAnswer) {
  final n = p.size;
  final cols = List.filled(n, -1);
  final usedCol = List.filled(n, false);
  final usedRegion = List.filled(n, false);
  bool place(int r) {
    if (r == n) return onAnswer(cols);
    for (var c = 0; c < n; c++) {
      final region = p.regions[r * n + c];
      if (usedCol[c] || usedRegion[region]) continue;
      if (r > 0 && (cols[r - 1] - c).abs() <= 1) continue;
      cols[r] = c;
      usedCol[c] = usedRegion[region] = true;
      final more = place(r + 1);
      usedCol[c] = usedRegion[region] = false;
      if (!more) return false;
    }
    return true;
  }

  place(0);
}

// ---- Human-style solver --------------------------------------------------------

/// One reasoning step: its tier (1 easiest … 5 hardest), the squares it
/// settles, and a sentence explaining why.
typedef HumanStep = ({int tier, Set<int> queens, Set<int> crosses, String reason});

/// The facts a person knows so far: queens placed and squares ruled out.
class _Facts {
  _Facts(this.p, this.queens, this.crosses);

  final QueensPuzzle p;
  final Set<int> queens;
  final Set<int> crosses;

  bool open(int c) => !queens.contains(c) && !crosses.contains(c);

  List<int> rowCells(int r) => [for (var c = 0; c < p.size; c++) r * p.size + c];
  List<int> colCells(int c) => [for (var r = 0; r < p.size; r++) r * p.size + c];

  bool hasQueen(List<int> unit) => unit.any(queens.contains);
  List<int> openIn(List<int> unit) => [for (final c in unit) if (open(c)) c];

  /// Every row, column and region with no queen yet, with a name for
  /// sentences.
  Iterable<(List<int>, String)> queenlessUnits() sync* {
    for (var r = 0; r < p.size; r++) {
      final u = rowCells(r);
      if (!hasQueen(u)) yield (u, 'row ${r + 1}');
    }
    for (var c = 0; c < p.size; c++) {
      final u = colCells(c);
      if (!hasQueen(u)) yield (u, 'column ${c + 1}');
    }
    for (var g = 0; g < p.regionCells.length; g++) {
      final u = p.regionCells[g];
      if (!hasQueen(u)) yield (u, 'the ${regionNames[g]} region');
    }
  }
}

HumanStep _step(int tier, String reason, {Set<int> queens = const {}, Set<int> crosses = const {}}) =>
    (tier: tier, queens: queens, crosses: crosses, reason: reason);

/// Tier 1: a queen on the board rules out its row, column, colour and the
/// eight squares around it.
HumanStep? stepQueenRules(QueensPuzzle p, Set<int> queens, Set<int> crosses) {
  final f = _Facts(p, queens, crosses);
  for (final q in queens.toList()..sort()) {
    final ruled = {
      for (var c = 0; c < p.cellCount; c++)
        if (f.open(c) && p.conflict(q, c)) c,
    };
    if (ruled.isNotEmpty) {
      return _step(1, 'The queen in row ${p.row(q) + 1} rules out its row, column, colour and neighbours.',
          crosses: ruled);
    }
  }
  return null;
}

/// Tier 1: a row, column or region with one open square left must hold its
/// queen there.
HumanStep? stepLastSquare(QueensPuzzle p, Set<int> queens, Set<int> crosses) {
  final f = _Facts(p, queens, crosses);
  for (final (unit, name) in f.queenlessUnits()) {
    final left = f.openIn(unit);
    if (left.length == 1) return _step(1, 'Only one square is left in $name.', queens: {left.single});
  }
  return null;
}

/// Tier 2: a region that fits in one row (or column) owns that line; and a
/// line whose open squares all lie in one region owns that region.
HumanStep? stepLineLock(QueensPuzzle p, Set<int> queens, Set<int> crosses) {
  final f = _Facts(p, queens, crosses);
  for (final byRow in [true, false]) {
    final line = byRow ? 'row' : 'column';
    for (var g = 0; g < p.regionCells.length; g++) {
      final region = p.regionCells[g];
      if (f.hasQueen(region)) continue;
      final left = f.openIn(region);
      if (left.isEmpty) continue;
      final lines = left.map(byRow ? p.row : p.col).toSet();
      if (lines.length != 1) continue;
      final l = lines.single;
      final others = {
        for (final c in byRow ? f.rowCells(l) : f.colCells(l))
          if (f.open(c) && p.regions[c] != g) c,
      };
      if (others.isEmpty) continue;
      final colour = regionNames[g];
      return _step(2,
          'The $colour region fits only in $line ${l + 1}, so no other square in $line ${l + 1} can hold a queen.',
          crosses: others);
    }
  }
  for (final byRow in [true, false]) {
    final line = byRow ? 'Row' : 'Column';
    for (var l = 0; l < p.size; l++) {
      final unit = byRow ? f.rowCells(l) : f.colCells(l);
      if (f.hasQueen(unit)) continue;
      final left = f.openIn(unit);
      if (left.isEmpty) continue;
      final regions = left.map((c) => p.regions[c]).toSet();
      if (regions.length != 1) continue;
      final g = regions.single;
      final others = {
        for (final c in p.regionCells[g])
          if (f.open(c) && (byRow ? p.row(c) : p.col(c)) != l) c,
      };
      if (others.isEmpty) continue;
      final colour = regionNames[g];
      return _step(2,
          '$line ${l + 1} can only get its queen from the $colour region, so the rest of the $colour region is ruled out.',
          crosses: others);
    }
  }
  return null;
}

/// What a queen on [cell] would leave empty: the name of the first
/// queen-less row, column or region with no open square, or null.
String? _blockedBy(_Facts f, int cell) {
  for (final (unit, name) in f.queenlessUnits()) {
    if (unit.contains(cell)) continue;
    if (!unit.any((c) => f.open(c) && !f.p.conflict(cell, c))) return name;
  }
  return null;
}

/// Tier 3: a square where a queen would leave some row, column or region
/// with nowhere to go.
HumanStep? stepTouchOut(QueensPuzzle p, Set<int> queens, Set<int> crosses) {
  final f = _Facts(p, queens, crosses);
  for (var c = 0; c < p.cellCount; c++) {
    if (!f.open(c)) continue;
    final blocked = _blockedBy(f, c);
    if (blocked != null) {
      return _step(3, 'A queen here would leave no room for $blocked.', crosses: {c});
    }
  }
  return null;
}

/// Tier 4: k regions that fill the same k rows (or columns) own them, and k
/// rows (or columns) whose open squares lie in the same k regions own those
/// regions.
HumanStep? stepGroups(QueensPuzzle p, Set<int> queens, Set<int> crosses) {
  final f = _Facts(p, queens, crosses);
  final regions = [
    for (var g = 0; g < p.regionCells.length; g++)
      if (!f.hasQueen(p.regionCells[g]) && f.openIn(p.regionCells[g]).isNotEmpty) g,
  ];
  List<int> lines(bool byRow) => [
    for (var l = 0; l < p.size; l++)
      if (!f.hasQueen(byRow ? f.rowCells(l) : f.colCells(l)) &&
          f.openIn(byRow ? f.rowCells(l) : f.colCells(l)).isNotEmpty)
        l,
  ];
  String names(List<int> gs) => gs.map((g) => regionNames[g]).join(', ').replaceFirst(RegExp(r', (?=[^,]*$)'), ' and ');
  String nums(List<int> ls) => ls.map((l) => '${l + 1}').join(', ').replaceFirst(RegExp(r', (?=[^,]*$)'), ' and ');

  for (var k = 2; k < p.size; k++) {
    for (final byRow in [true, false]) {
      final line = byRow ? 'rows' : 'columns';
      for (final group in _combinations(regions, k)) {
        final cells = [for (final g in group) ...f.openIn(p.regionCells[g])];
        final spanned = cells.map(byRow ? p.row : p.col).toSet();
        if (spanned.length != k) continue;
        final others = {
          for (var c = 0; c < p.cellCount; c++)
            if (f.open(c) && spanned.contains(byRow ? p.row(c) : p.col(c)) && !group.contains(p.regions[c])) c,
        };
        if (others.isEmpty) continue;
        final sorted = spanned.toList()..sort();
        return _step(4,
            'The ${names(group)} regions fill $line ${nums(sorted)} between them, so nothing else in those $line can hold a queen.',
            crosses: others);
      }
    }
    for (final byRow in [true, false]) {
      final line = byRow ? 'Rows' : 'Columns';
      for (final group in _combinations(lines(byRow), k)) {
        final cells = [for (final l in group) ...f.openIn(byRow ? f.rowCells(l) : f.colCells(l))];
        final spanned = cells.map((c) => p.regions[c]).toSet();
        if (spanned.length != k) continue;
        final others = {
          for (final g in spanned)
            for (final c in p.regionCells[g])
              if (f.open(c) && !group.contains(byRow ? p.row(c) : p.col(c))) c,
        };
        if (others.isEmpty) continue;
        final sorted = spanned.toList()..sort();
        return _step(4,
            '$line ${nums(group)} can only get their queens from the ${names(sorted)} regions, so the rest of those regions is ruled out.',
            crosses: others);
      }
    }
  }
  return null;
}

Iterable<List<int>> _combinations(List<int> items, int k, [int from = 0]) sync* {
  if (k == 0) {
    yield const [];
    return;
  }
  for (var i = from; i <= items.length - k; i++) {
    for (final rest in _combinations(items, k - 1, i + 1)) {
      yield [items[i], ...rest];
    }
  }
}

/// Tier 5: suppose a queen on a square and follow tiers 1–4; if that runs
/// into a clash or leaves a row, column or region with nowhere to go, the
/// square can't hold a queen.
HumanStep? stepWhatIf(QueensPuzzle p, Set<int> queens, Set<int> crosses) {
  final f = _Facts(p, queens, crosses);
  for (var c = 0; c < p.cellCount; c++) {
    if (!f.open(c)) continue;
    final trouble = _whatIfTrouble(p, {...queens, c}, {...crosses});
    if (trouble != null) {
      return _step(5, 'If a queen sat here, $trouble. So this square is ruled out.', crosses: {c});
    }
  }
  return null;
}

/// Follows tiers 1–4 from the given facts (changing them). Returns what goes
/// wrong, or null when nothing does.
String? _whatIfTrouble(QueensPuzzle p, Set<int> queens, Set<int> crosses) {
  while (true) {
    final q = queens.toList();
    for (var i = 0; i < q.length; i++) {
      for (var j = i + 1; j < q.length; j++) {
        if (p.conflict(q[i], q[j])) return 'two queens would clash';
      }
    }
    final f = _Facts(p, queens, crosses);
    for (final (unit, name) in f.queenlessUnits()) {
      if (f.openIn(unit).isEmpty) return '$name would have nowhere left';
    }
    final step = nextStep(p, queens, crosses, maxTier: 4);
    if (step == null) return null;
    queens.addAll(step.queens);
    crosses.addAll(step.crosses);
  }
}

/// The easiest step that settles something, trying tiers in order, none
/// above [maxTier].
HumanStep? nextStep(QueensPuzzle p, Set<int> queens, Set<int> crosses, {int maxTier = 5}) {
  const steps = [
    (1, stepQueenRules),
    (1, stepLastSquare),
    (2, stepLineLock),
    (3, stepTouchOut),
    (4, stepGroups),
    (5, stepWhatIf),
  ];
  for (final (tier, find) in steps) {
    if (tier > maxTier) break;
    final step = find(p, queens, crosses);
    if (step != null) return step;
  }
  return null;
}

/// Solves [p] from nothing with the human-style steps. [hardest] is the
/// highest tier needed and [hardSteps] how many steps of that tier.
({bool solved, int hardest, int hardSteps}) rateQueens(QueensPuzzle p, {int maxTier = 5}) {
  final queens = <int>{}, crosses = <int>{};
  var hardest = 0, hardSteps = 0;
  while (queens.length < p.size) {
    final step = nextStep(p, queens, crosses, maxTier: maxTier);
    if (step == null) break;
    if (step.tier > hardest) {
      hardest = step.tier;
      hardSteps = 0;
    }
    if (step.tier == hardest) hardSteps++;
    queens.addAll(step.queens);
    crosses.addAll(step.crosses);
  }
  return (solved: queens.length == p.size, hardest: hardest, hardSteps: hardSteps);
}

// ---- Hints -------------------------------------------------------------------

enum QueensHintKind { wrongQueen, hiddenQueen, step }

typedef QueensHint = ({QueensHintKind kind, Set<int> cells, String text});

/// A hint for the player's [marks]: first a queen that can't be right, then
/// a ✕ over a queen's square, then the next reasoning step. Null when the
/// board is solved or nothing can be said.
QueensHint? queensHint(QueensPuzzle p, List<int> solution, List<Mark> marks) {
  final answer = solution.toSet();
  for (var c = 0; c < marks.length; c++) {
    if (marks[c] == Mark.queen && !answer.contains(c)) {
      return (kind: QueensHintKind.wrongQueen, cells: {c}, text: "This queen can't be right. Undo it?");
    }
  }
  for (var c = 0; c < marks.length; c++) {
    if (marks[c] == Mark.cross && answer.contains(c)) {
      return (kind: QueensHintKind.hiddenQueen, cells: {c}, text: 'There must be a queen under this ✕.');
    }
  }
  final queens = {for (var c = 0; c < marks.length; c++) if (marks[c] == Mark.queen) c};
  if (queens.length == answer.length) return null;
  // Squares a placed queen already rules out count as ruled out, so a hint
  // never spends itself on saying so.
  final crosses = {
    for (var c = 0; c < marks.length; c++)
      if (marks[c] == Mark.cross || (marks[c] == Mark.empty && queens.any((q) => p.conflict(q, c)))) c,
  };
  final step = nextStep(p, queens, crosses);
  if (step == null) return null;
  return (kind: QueensHintKind.step, cells: {...step.queens, ...step.crosses}, text: step.reason);
}
