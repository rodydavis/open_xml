import 'package:open_xml/src/shared/comment.dart';

import 'row.dart';

/// A cell-anchored comment in a [Worksheet] (1-based [row] and [col]).
class SheetComment {
  final int row;
  final int col;
  final Comment comment;

  SheetComment(this.row, this.col, this.comment);

  String get cellRef {
    var colLetter = '';
    var c = col;
    while (c > 0) {
      c--;
      colLetter = String.fromCharCode((c % 26) + 65) + colLetter;
      c ~/= 26;
    }
    return '$colLetter$row';
  }
}

/// A worksheet inside a [Workbook].
class Worksheet {
  final String name;
  final int id;
  final List<Row> _rows = [];
  final List<SheetComment> _comments = [];
  final List<SpreadsheetHyperlink> _hyperlinks = [];

  List<Row> get rows => _rows;
  List<SpreadsheetHyperlink> get hyperlinks => _hyperlinks;
  List<SheetComment> get comments => List.unmodifiable(_comments);

  Worksheet(this.name, this.id);

  Row addRow() {
    var maxIndex = 0;
    for (final existing in _rows) {
      if (existing.index > maxIndex) {
        maxIndex = existing.index;
      }
    }
    final row = Row(maxIndex + 1);
    _rows.add(row);
    return row;
  }

  void addHyperlink(String cellRef, {String? url, String? location}) {
    _hyperlinks.add(
      SpreadsheetHyperlink(cellRef, url: url, location: location),
    );
  }

  void addComment(
    int row,
    int col,
    String text, {
    String author = 'Author',
    String? initials,
  }) {
    _comments.add(
      SheetComment(
        row,
        col,
        Comment(
          id: _comments.length,
          text: text,
          author: author,
          initials: initials,
          date: DateTime.now(),
        ),
      ),
    );
  }
}

/// A cell hyperlink (external [url] or internal [location]).
class SpreadsheetHyperlink {
  final String cellRef;
  final String? url;
  final String? location;

  SpreadsheetHyperlink(this.cellRef, {this.url, this.location});
}
