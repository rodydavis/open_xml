// SPDX-License-Identifier: Apache-2.0
// Shared data models and exceptions for the internal coffee Native + Web bridge.

import 'dart:convert';

/// Exception thrown when a `coffee` FFI / WASM call returns a non-OK status.
class CoffeeException implements Exception {
  final int status;
  final String message;

  const CoffeeException(this.status, this.message);

  @override
  String toString() => 'CoffeeException($status): $message';
}

/// Checks a `coffee_status` integer (0 == COFFEE_OK) and throws on error.
void checkCoffeeStatus(int status, String op) {
  if (status != 0) {
    throw CoffeeException(status, '$op failed (status=$status)');
  }
}

/// Single diagnostic issue returned by `CoffeeValidator.validateMem`.
class CoffeeValidationIssue {
  final String severity;
  final String category;
  final int code;
  final int line;
  final int col;
  final String part;
  final String spec;
  final String message;

  const CoffeeValidationIssue({
    required this.severity,
    required this.category,
    required this.code,
    required this.line,
    required this.col,
    required this.part,
    required this.spec,
    required this.message,
  });

  bool get isError => severity == 'error';
  bool get isWarning => severity == 'warning';

  factory CoffeeValidationIssue.fromJson(Map<String, Object?> json) {
    return CoffeeValidationIssue(
      severity: (json['severity'] as String?) ?? 'error',
      category: (json['category'] as String?) ?? '',
      code: (json['code'] as num?)?.toInt() ?? 0,
      line: (json['line'] as num?)?.toInt() ?? 0,
      col: (json['col'] as num?)?.toInt() ?? 0,
      part: (json['part'] as String?) ?? '',
      spec: (json['spec'] as String?) ?? '',
      message: (json['message'] as String?) ?? '',
    );
  }
}

/// Parsed OOXML validation report from `coffee_val_ffi_validate_mem_json`.
class CoffeeValidationReport {
  final bool valid;
  final int errorCount;
  final int warningCount;
  final int zipEntries;
  final int opcParts;
  final int xmlParts;
  final List<CoffeeValidationIssue> issues;

  const CoffeeValidationReport({
    required this.valid,
    required this.errorCount,
    required this.warningCount,
    required this.zipEntries,
    required this.opcParts,
    required this.xmlParts,
    required this.issues,
  });

  List<CoffeeValidationIssue> get errors =>
      issues.where((i) => i.isError).toList(growable: false);

  List<CoffeeValidationIssue> get warnings =>
      issues.where((i) => i.isWarning).toList(growable: false);

  factory CoffeeValidationReport.fromJsonString(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, Object?>;
    final rawIssues = (map['issues'] as List<Object?>?) ?? const [];
    final issues = rawIssues
        .map((e) => CoffeeValidationIssue.fromJson(e! as Map<String, Object?>))
        .toList(growable: false);
    return CoffeeValidationReport(
      valid: (map['valid'] as bool?) ?? false,
      errorCount: (map['error_count'] as num?)?.toInt() ?? 0,
      warningCount: (map['warning_count'] as num?)?.toInt() ?? 0,
      zipEntries: (map['zip_entries'] as num?)?.toInt() ?? 0,
      opcParts: (map['opc_parts'] as num?)?.toInt() ?? 0,
      xmlParts: (map['xml_parts'] as num?)?.toInt() ?? 0,
      issues: issues,
    );
  }
}

/// Comment record returned by `CoffeeDocx.getComment`.
class CoffeeDocxComment {
  final int id;
  final String author;
  final String date;
  final String text;

  const CoffeeDocxComment({
    required this.id,
    required this.author,
    required this.date,
    required this.text,
  });
}

/// Comment record returned by `CoffeeXlsx.getComment`.
class CoffeeXlsxComment {
  final String author;
  final String text;

  const CoffeeXlsxComment({required this.author, required this.text});
}

/// Comment record with cell coordinates returned by `CoffeeXlsx.commentAt`.
class CoffeeXlsxCommentAt {
  final int row;
  final int col;
  final String author;
  final String text;

  const CoffeeXlsxCommentAt({
    required this.row,
    required this.col,
    required this.author,
    required this.text,
  });
}

/// Hyperlink record returned by `CoffeeXlsx.getHyperlink`.
class CoffeeXlsxHyperlink {
  final int row;
  final int col;
  final String target;
  final String? display;
  final bool isExternal;

  const CoffeeXlsxHyperlink({
    required this.row,
    required this.col,
    required this.target,
    this.display,
    required this.isExternal,
  });
}

/// Used cell range bounds for an XLSX worksheet.
class CoffeeXlsxUsedRange {
  final int r0;
  final int c0;
  final int r1;
  final int c1;
  final bool isEmpty;

  const CoffeeXlsxUsedRange({
    required this.r0,
    required this.c0,
    required this.r1,
    required this.c1,
    required this.isEmpty,
  });
}

/// Slide dimensions in EMUs.
class CoffeePptxSlideSize {
  final int cxEmu;
  final int cyEmu;

  const CoffeePptxSlideSize({required this.cxEmu, required this.cyEmu});
}

/// Shape bounding box in EMUs.
class CoffeePptxBounds {
  final int xEmu;
  final int yEmu;
  final int cxEmu;
  final int cyEmu;

  const CoffeePptxBounds({
    required this.xEmu,
    required this.yEmu,
    required this.cxEmu,
    required this.cyEmu,
  });
}

/// Gradient stop (`posPct` in 0..100000, `rgb24` as 0xRRGGBB).
class CoffeePptxGradStop {
  final int posPct;
  final int rgb24;

  const CoffeePptxGradStop({required this.posPct, required this.rgb24});
}
