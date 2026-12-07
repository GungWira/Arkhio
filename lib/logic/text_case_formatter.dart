enum TextCaseMode {
  original,
  lowercase,
  uppercase,
  titleCase,
}

class TextCaseFormatter {
  const TextCaseFormatter._();

  static String combineAndFormat(
    List<String> selectedSegments, {
    TextCaseMode mode = TextCaseMode.original,
  }) {
    final cleaned = selectedSegments
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isEmpty) return '';
    return applyCase(cleaned, mode);
  }

  static String applyCase(String text, TextCaseMode mode) {
    return switch (mode) {
      TextCaseMode.original => text,
      TextCaseMode.lowercase => text.toLowerCase(),
      TextCaseMode.uppercase => text.toUpperCase(),
      TextCaseMode.titleCase => _toTitleCase(text),
    };
  }

  static String _toTitleCase(String input) {
    return input.split(' ').map((word) {
      if (word.isEmpty) return word;
      final lower = word.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
    }).join(' ');
  }
}
