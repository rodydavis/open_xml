/// Represents a single cell value and optional formula in a [Row].
class CellData {
  final dynamic value;
  final String? formula;

  CellData(this.value, {this.formula});
}

/// A 1-based row of cells in a [Worksheet].
class Row {
  final int index;
  final List<CellData> _cells = [];

  List<CellData> get cells => _cells;

  Row(this.index);

  void addCell(dynamic value, {String? formula}) {
    _cells.add(CellData(value, formula: formula));
  }
}
