import 'package:material_ui/material_ui.dart';

/// Minimal RFC-4180-subset CSV parser: comma-separated fields, double-quote
/// escaping (`""` inside quoted fields), quoted fields may contain commas
/// and newlines. Throws [FormatException] on malformed input (unclosed
/// quote) — callers fall back to showing the raw text.
List<List<String>> parseCsv(String source) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var i = 0;

  void endField() {
    row.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    rows.add(row);
    row = <String>[];
  }

  while (i < source.length) {
    final c = source[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < source.length && source[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        i++;
        continue;
      }
      field.write(c);
      i++;
      continue;
    }
    if (c == '"' && field.isEmpty) {
      inQuotes = true;
      i++;
      continue;
    }
    if (c == ',') {
      endField();
      i++;
      continue;
    }
    if (c == '\n') {
      endRow();
      i++;
      continue;
    }
    if (c == '\r') {
      i++;
      continue;
    }
    field.write(c);
    i++;
  }
  if (inQuotes) {
    throw const FormatException('Unclosed quote in CSV input');
  }
  if (field.isNotEmpty || row.isNotEmpty) endRow();

  // A trailing newline must not produce a phantom empty row.
  while (rows.isNotEmpty && rows.last.every((f) => f.isEmpty)) {
    rows.removeLast();
  }
  return rows;
}

/// Renders CSV source as a real table: first row is the header (bold,
/// tinted), subsequent rows are data. Malformed CSV falls back to the
/// raw text in a monospace block — a bad fence must never break the
/// surrounding note render.
class CsvTable extends StatelessWidget {
  const CsvTable({super.key, required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    List<List<String>> rows;
    try {
      rows = parseCsv(source);
    } on FormatException {
      return _rawFallback(scheme, textTheme);
    }
    if (rows.isEmpty) return _rawFallback(scheme, textTheme);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The scroll view gives the table unbounded width, so without
            // a minWidth the table would hug its content and the inner
            // grid lines would stop short of the outer border. RenderTable
            // grows columns equally up to minWidth, so the grid spans the
            // full card width; content wider than the card still scrolls.
            final stretch = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 0.0;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: stretch),
                child: Table(
                  border: TableBorder.symmetric(
                    inside: BorderSide(color: scheme.outlineVariant),
                  ),
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  children: [
                    for (var r = 0; r < rows.length; r++)
                      TableRow(
                        decoration: r == 0
                            ? BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                              )
                            : null,
                        children: [
                          for (final cell in rows[r])
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Text(
                                cell,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: r == 0
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _rawFallback(ColorScheme scheme, TextTheme textTheme) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(12),
      child: Text(
        source,
        style: textTheme.bodySmall?.copyWith(
          color: scheme.onSurface.withValues(alpha: 0.7),
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}
