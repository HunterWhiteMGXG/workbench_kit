/// Quote spreadsheet cells losslessly, including literal quotes and newlines.
String encodeTsvCell(String text) =>
    text.contains(_special) ? '"${text.replaceAll('"', '""')}"' : text;

final _special = RegExp(r'["\r\n\t]');

/// Decode on demand so an oversized paste stops at the first invalid cell.
/// One final row delimiter is optional. Preserve explicit trailing empty cells.
Iterable<({int row, int column, String value})> decodeTsv(String text) sync* {
  if (text.isEmpty) return;
  var row = 0, column = 0, i = 0;
  while (true) {
    String value;
    if (i < text.length && text[i] == '"') {
      final out = StringBuffer();
      i++;
      while (true) {
        final end = text.indexOf('"', i);
        if (end == -1) throw const FormatException('Unterminated quoted cell');
        out.write(text.substring(i, end));
        i = end + 1;
        if (i == text.length || text[i] != '"') break;
        out.write('"');
        i++;
      }
      value = out.toString();
    } else {
      final start = i;
      while (i < text.length &&
          text[i] != '\r' &&
          text[i] != '\n' &&
          text[i] != '\t') {
        i++;
      }
      value = text.substring(start, i);
    }
    yield (row: row, column: column, value: value);
    if (i == text.length) return;
    final separator = text[i++];
    if (separator == '\t') {
      column++;
    } else if (separator == '\n' || separator == '\r') {
      if (separator == '\r' && i < text.length && text[i] == '\n') i++;
      if (i == text.length) return;
      row++;
      column = 0;
    } else {
      throw const FormatException('Unexpected character after quoted cell');
    }
  }
}
