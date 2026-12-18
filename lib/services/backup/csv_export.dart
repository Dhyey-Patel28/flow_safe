import 'dart:convert';

import '../../data/local_db/date_utils_local.dart';
import 'data_snapshot.dart';

/// Spreadsheet-friendly export of day logs (RFC 4180 CSV, UTF-8 with a BOM
/// so Excel shows non-English text correctly).
///
/// Cells that a spreadsheet would treat as a formula (starting with `=`,
/// `+`, `-`, `@`, tab or carriage return) are prefixed with an apostrophe,
/// so a note can never run as a formula when the file is opened.
class CsvExport {
  const CsvExport._();

  static const header = ['date', 'flow', 'pain', 'note', 'updated_at'];

  static List<int> encode(DataSnapshot snapshot) {
    final out = StringBuffer()
      ..write(header.join(','))
      ..write('\r\n');
    for (final l in snapshot.dayLogs) {
      out
        ..write(
          [
            DateUtilsLocal.toIsoDate(l.date),
            l.flowLevel?.value ?? '',
            l.painLevel?.toString() ?? '',
            l.note ?? '',
            l.updatedAt.toUtc().toIso8601String(),
          ].map(_cell).join(','),
        )
        ..write('\r\n');
    }
    return [0xEF, 0xBB, 0xBF, ...utf8.encode(out.toString())];
  }

  static String _cell(String value) {
    var v = value;
    if (v.isNotEmpty && '=+-@\t\r'.contains(v[0])) v = "'$v";
    final needsQuotes =
        v.contains(',') ||
        v.contains('"') ||
        v.contains('\n') ||
        v.contains('\r');
    return needsQuotes ? '"${v.replaceAll('"', '""')}"' : v;
  }
}
