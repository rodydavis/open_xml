import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:logging/logging.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/validate/validate.dart';

import 'row.dart';
import 'worksheet.dart';

/// High-level SpreadsheetML (`.xlsx`) workbook backed by `coffee`.
class Workbook {
  final List<Worksheet> _worksheets = [];
  final _log = Logger('Workbook');

  List<Worksheet> get worksheets => _worksheets;

  Workbook._();

  /// Creates a new empty Workbook.
  static Future<Workbook> create(FileSystem fs) async {
    await ensureCoffeeInitialized();
    return Workbook._();
  }

  /// Opens an existing Workbook.
  static Future<Workbook> open(File file) async {
    await ensureCoffeeInitialized();
    final bytes = Uint8List.fromList(await file.readAsBytes());
    final coffeeWb = CoffeeXlsx.openMem(bytes);
    try {
      final wb = Workbook._();
      wb._hydrateFromCoffee(coffeeWb);
      return wb;
    } finally {
      coffeeWb.close();
    }
  }

  static final DateTime _excelEpochUtc = DateTime.utc(1899, 12, 30);

  static double _dateTimeToExcelSerial(DateTime value) {
    final diffMs = value.toUtc().difference(_excelEpochUtc).inMilliseconds;
    return diffMs / Duration.millisecondsPerDay;
  }

  static DateTime _excelSerialToDateTime(double serial) {
    final ms = (serial * Duration.millisecondsPerDay).round();
    return _excelEpochUtc.add(Duration(milliseconds: ms));
  }

  static String _formatCellRef(int row1, int col1) {
    var colLetter = '';
    var c = col1;
    while (c > 0) {
      c--;
      colLetter = String.fromCharCode((c % 26) + 65) + colLetter;
      c ~/= 26;
    }
    return '$colLetter$row1';
  }

  void _hydrateFromCoffee(CoffeeXlsx coffeeWb) {
    final sCount = coffeeWb.sheetCount;
    for (var s = 0; s < sCount; s++) {
      final name = coffeeWb.sheetName(s);
      final ws = Worksheet(name, s + 1);
      final range = coffeeWb.usedRange(s);

      if (!range.isEmpty) {
        for (var r = range.r0; r <= range.r1; r++) {
          final row = Row(r + 1);
          var hasAnyCell = false;
          for (var c = 0; c <= range.c1; c++) {
            final t = coffeeWb.cellType(s, r, c);
            if (t == 0) {
              row.addCell(null);
              continue;
            }
            hasAnyCell = true;
            row.addCell(
              _readCellValue(coffeeWb, s, r, c, t),
              formula: t == 7 ? coffeeWb.getFormula(s, r, c) : null,
            );
          }
          if (hasAnyCell) {
            // Trim trailing blank cells added while scanning up to range.c1.
            while (row.cells.isNotEmpty &&
                row.cells.last.value == null &&
                row.cells.last.formula == null) {
              row.cells.removeLast();
            }
            ws.rows.add(row);
          }
        }
      }

      final hlCount = coffeeWb.hyperlinkCount(s);
      for (var h = 0; h < hlCount; h++) {
        final hl = coffeeWb.getHyperlink(s, h);
        final ref = _formatCellRef(hl.row + 1, hl.col + 1);
        if (hl.isExternal) {
          ws.addHyperlink(ref, url: hl.target, location: hl.display);
        } else {
          ws.addHyperlink(ref, location: hl.target);
        }
      }

      final cmCount = coffeeWb.commentCount(s);
      for (var i = 0; i < cmCount; i++) {
        final cm = coffeeWb.commentAt(s, i);
        ws.addComment(cm.row + 1, cm.col + 1, cm.text, author: cm.author);
      }

      _worksheets.add(ws);
    }
  }

  dynamic _readCellValue(CoffeeXlsx wb, int s, int r, int c, int cellType) {
    switch (cellType) {
      case 0: // BLANK
        return null;
      case 1: // NUMBER
        return wb.getNumber(s, r, c);
      case 6: // DATETIME
        return _excelSerialToDateTime(wb.getNumber(s, r, c));
      case 2: // STRING
      case 3: // RICH_STRING
        return wb.getString(s, r, c);
      case 4: // BOOL
        return wb.getBool(s, r, c);
      case 7: // FORMULA
        return _readFormulaCachedValue(wb, s, r, c);
      default:
        return wb.getDisplayString(s, r, c);
    }
  }

  dynamic _readFormulaCachedValue(CoffeeXlsx wb, int s, int r, int c) {
    final cachedType = wb.getCellCachedType(s, r, c);
    switch (cachedType) {
      case 0: // BLANK
        return null;
      case 1: // NUMBER
        return wb.getNumber(s, r, c);
      case 6: // DATETIME
        return _excelSerialToDateTime(wb.getNumber(s, r, c));
      case 2: // STRING
      case 3: // RICH_STRING
        return wb.getString(s, r, c);
      case 4: // BOOL
        return wb.getBool(s, r, c);
      default:
        return wb.getDisplayString(s, r, c);
    }
  }

  /// Releases resources associated with this workbook.
  Future<void> close() async {
    _log.info('Workbook closed successfully');
  }

  /// Validates the workbook by serializing it in memory and running `CoffeeValidator`.
  Future<(bool, List<String>)> validate() async {
    final bytes = _buildBytes();
    return await validateBytes(bytes);
  }

  /// Adds a worksheet to the workbook.
  Worksheet addSheet(String name) {
    final sheet = Worksheet(name, _worksheets.length + 1);
    _worksheets.add(sheet);
    return sheet;
  }

  Uint8List _buildBytes() {
    final firstName = _worksheets.isNotEmpty ? _worksheets.first.name : null;
    final coffeeWb = CoffeeXlsx.createBlank(sheetName: firstName);
    try {
      var hasFormulas = false;

      for (var i = 0; i < _worksheets.length; i++) {
        final sheet = _worksheets[i];
        final sIdx = i == 0 ? 0 : coffeeWb.addSheet(sheet.name);

        for (final row in sheet.rows) {
          final r0 = row.index > 0 ? row.index - 1 : 0;
          for (var c0 = 0; c0 < row.cells.length; c0++) {
            final cell = row.cells[c0];
            if (cell.formula != null) {
              hasFormulas = true;
              coffeeWb.setFormula(sIdx, r0, c0, cell.formula!);
            } else if (cell.value == null) {
              continue;
            } else if (cell.value is bool) {
              coffeeWb.setBool(sIdx, r0, c0, cell.value as bool);
            } else if (cell.value is DateTime) {
              coffeeWb.setNumber(
                sIdx,
                r0,
                c0,
                _dateTimeToExcelSerial(cell.value as DateTime),
              );
            } else if (cell.value is num) {
              coffeeWb.setNumber(sIdx, r0, c0, (cell.value as num).toDouble());
            } else {
              coffeeWb.setString(sIdx, r0, c0, cell.value.toString());
            }
          }
        }

        for (final link in sheet.hyperlinks) {
          final coords = _parseCellRef(link.cellRef);
          if (coords == null) continue;
          final isExternal = link.url != null;
          final rawTarget = isExternal ? link.url : link.location;
          if (rawTarget == null || rawTarget.isEmpty) continue;
          final target = !isExternal && rawTarget.startsWith('#')
              ? rawTarget.substring(1)
              : rawTarget;
          coffeeWb.addHyperlinkEx(
            sIdx,
            coords.$1,
            coords.$2,
            target,
            display: isExternal ? link.location : null,
            isExternal: isExternal,
          );
        }

        for (final cm in sheet.comments) {
          final r0 = cm.row > 0 ? cm.row - 1 : 0;
          final c0 = cm.col > 0 ? cm.col - 1 : 0;
          coffeeWb.setComment(
            sIdx,
            r0,
            c0,
            cm.comment.text,
            author: cm.comment.author,
          );
        }
      }

      if (hasFormulas) {
        try {
          coffeeWb.recalc();
        } catch (e) {
          _log.fine('Workbook recalc skipped/partial: $e');
        }
      }

      return coffeeWb.saveMem();
    } finally {
      coffeeWb.close();
    }
  }

  /// Parses an A1 cell reference (e.g. `B3`) into 0-based `(row, col)`.
  static (int, int)? _parseCellRef(String ref) {
    final match = RegExp(r'^([A-Za-z]+)(\d+)$').firstMatch(ref.trim());
    if (match == null) return null;
    final colLetters = match.group(1)!.toUpperCase();
    final rowNum = int.tryParse(match.group(2)!);
    if (rowNum == null || rowNum <= 0) return null;
    var col = 0;
    for (var i = 0; i < colLetters.length; i++) {
      col = col * 26 + (colLetters.codeUnitAt(i) - 64);
    }
    return (rowNum - 1, col - 1);
  }

  /// Saves the workbook to the specified [outputFile].
  Future<void> save(File outputFile) async {
    _log.info('Saving Workbook to ${outputFile.path}');
    final bytes = _buildBytes();
    await outputFile.parent.create(recursive: true);
    await outputFile.writeAsBytes(bytes);

    final (isValid, messages) = await validateBytes(bytes);
    if (!isValid) {
      _log.warning('Validation failed:');
      for (final msg in messages) {
        _log.warning(msg);
      }
    }
    _log.info('Workbook saved successfully');
  }
}
