import 'dart:math';

class FuzzySearch {
  const FuzzySearch._();

  static int levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final m = a.length;
    final n = b.length;
    var previous = List<int>.generate(n + 1, (j) => j);
    var current = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      current[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        current[j] = min(
          min(current[j - 1] + 1, previous[j] + 1),
          previous[j - 1] + cost,
        );
      }
      final temp = previous;
      previous = current;
      current = temp;
    }
    return previous[n];
  }

  static double scoreMatch(String query, String target) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return 1.0;

    final t = target.toLowerCase();
    if (t == q) return 100.0;
    if (t.startsWith(q)) return 90.0;
    if (t.contains(q)) return 75.0;

    final queryTokens = q.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    final targetTokens = t.split(RegExp(r'[\s\-_.,&/]+')).where((e) => e.isNotEmpty).toList();
    if (queryTokens.isEmpty || targetTokens.isEmpty) return 0.0;

    var totalScore = 0.0;
    for (final qt in queryTokens) {
      var bestTokenScore = 0.0;
      for (final tt in targetTokens) {
        if (tt == qt) {
          bestTokenScore = max(bestTokenScore, 70.0);
        } else if (tt.startsWith(qt)) {
          bestTokenScore = max(bestTokenScore, 60.0);
        } else if (tt.contains(qt)) {
          bestTokenScore = max(bestTokenScore, 50.0);
        } else if (qt.length >= 4) {
          final maxAllowed = qt.length >= 6 ? 2 : 1;
          final dist = levenshteinDistance(qt, tt);
          if (dist <= maxAllowed) {
            final similarity = 1.0 - (dist / max(qt.length, tt.length));
            bestTokenScore = max(bestTokenScore, 40.0 * similarity);
          }
        }
      }
      if (bestTokenScore == 0.0) {
        return 0.0;
      }
      totalScore += bestTokenScore;
    }

    return totalScore / queryTokens.length;
  }

  static List<T> filterAndRank<T>(
    List<T> items,
    String query,
    String Function(T item) textSelector,
  ) {
    if (query.trim().isEmpty) return List<T>.from(items);

    final scored = <(T, double)>[];
    for (final item in items) {
      final score = scoreMatch(query, textSelector(item));
      if (score > 0) {
        scored.add((item, score));
      }
    }

    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.map((e) => e.$1).toList();
  }
}
