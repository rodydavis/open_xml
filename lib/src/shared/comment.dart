class Comment {
  final int id;
  final String text;
  final String author;
  final String initials;
  final DateTime date;

  Comment({
    required this.id,
    required this.text,
    required this.author,
    String? initials,
    DateTime? date,
  }) : initials = initials ?? _deriveInitials(author),
       date = date ?? DateTime.now();

  static String _deriveInitials(String author) {
    final letters = author
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0])
        .join()
        .toUpperCase();
    return letters.length > 2 ? letters.substring(0, 2) : letters;
  }

  // Helper for ISO 8601 formatting usually needed by XML
  String get isoDate => date.toIso8601String();
}
