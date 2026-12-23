import 'query_ast.dart';

/// Known filter fields.
const knownFields = {
  'tag',
  'deck',
  'flag',
  'is',
  'stability',
  'difficulty',
  'retrievability',
};

/// Known values for the `is` field.
const knownIsValues = {'due', 'suspended', 'leeched', 'flagged', 'new'};

/// Known values for the `flag` field.
const knownFlagValues = {'red', 'yellow', 'green', 'none'};

/// Parses a Glyph note-search DSL query string into a [QueryNode] AST.
///
/// Returns `null` for an empty/whitespace-only query (the caller treats it
/// as "match all"). Throws a [FormatException] with a descriptive message
/// on parse errors.
///
/// Grammar:
///   query  := orExpr
///   orExpr := andExpr ("OR" andExpr)*
///   andExpr:= unary ((" " | "AND") unary)*     // implicit AND on space
///   unary  := "NOT" unary | "-" unary | primary
///   primary:= "(" orExpr ")" | filter | phrase | word
///   filter := IDENT ":" value [comparison]
///   phrase := '"' text '"'
///   word   := text (no spaces)
QueryNode? parseQuery(String input) {
  if (input.trim().isEmpty) return null;
  final parser = _Parser(input);
  final node = parser.parseOr();
  parser.skipWhitespace();
  if (!parser.atEnd) {
    throw FormatException(
      'Unexpected token "${parser.peek()}"',
      input,
      parser.position,
    );
  }
  return node;
}

class _Parser {
  _Parser(this.input);

  final String input;
  int pos = 0;

  int get position => pos;
  bool get atEnd => pos >= input.length;

  String? peek() => atEnd ? null : input[pos];

  void skipWhitespace() {
    while (!atEnd && input[pos].trim().isEmpty) {
      pos++;
    }
  }

  Never _error(String message) {
    throw FormatException('$message at position $pos', input, pos);
  }

  /// True if the upcoming text is [keyword] (case-insensitive) bounded by
  /// whitespace, parentheses, or the input edges.
  bool _keywordAhead(String keyword) {
    if (input.length - pos < keyword.length) return false;
    final candidate = input.substring(pos, pos + keyword.length);
    if (candidate.toLowerCase() != keyword.toLowerCase()) return false;
    if (pos + keyword.length < input.length) {
      final next = input[pos + keyword.length];
      if (next != ' ' && next != '\t' && next != '(' && next != ')') {
        return false;
      }
    }
    if (pos > 0) {
      final prev = input[pos - 1];
      if (prev != ' ' &&
          prev != '\t' &&
          prev != '(' &&
          prev != ')') {
        return false;
      }
    }
    return true;
  }

  QueryNode parseOr() {
    var left = parseAnd();
    skipWhitespace();
    while (_keywordAhead('OR')) {
      pos += 2; // consume "OR"
      skipWhitespace();
      left = OrNode(left, parseAnd());
      skipWhitespace();
    }
    return left;
  }

  QueryNode parseAnd() {
    var left = parseUnary();
    while (true) {
      skipWhitespace();
      if (atEnd || peek() == ')') break;
      if (_keywordAhead('OR')) break; // handled by parseOr
      if (_keywordAhead('AND')) {
        pos += 3; // consume "AND"
        skipWhitespace();
      }
      // Otherwise implicit AND (whitespace-separated or adjacent primary).
      left = AndNode(left, parseUnary());
    }
    return left;
  }

  QueryNode parseUnary() {
    skipWhitespace();
    if (_keywordAhead('NOT')) {
      pos += 3; // consume "NOT"
      return NotNode(parseUnary());
    }
    if (peek() == '-') {
      pos++;
      return NotNode(parseUnary());
    }
    return parsePrimary();
  }

  QueryNode parsePrimary() {
    skipWhitespace();
    if (atEnd) _error('Unexpected end of query');
    final ch = input[pos];
    if (ch == '(') {
      pos++;
      final node = parseOr();
      skipWhitespace();
      if (atEnd || input[pos] != ')') {
        _error('Missing closing parenthesis');
      }
      pos++;
      return node;
    }
    if (ch == ')') _error('Unexpected ")"');
    if (ch == '"') return _parsePhrase();
    return _parseWordOrFilter();
  }

  TextNode _parsePhrase() {
    pos++; // opening quote
    final start = pos;
    while (!atEnd && input[pos] != '"') {
      pos++;
    }
    if (atEnd) _error('Unterminated quoted phrase');
    final text = input.substring(start, pos);
    pos++; // closing quote
    return TextNode(text, phrase: true);
  }

  QueryNode _parseWordOrFilter() {
    final start = pos;
    while (!atEnd &&
        input[pos] != ' ' &&
        input[pos] != '\t' &&
        input[pos] != '(' &&
        input[pos] != ')' &&
        input[pos] != '"') {
      pos++;
    }
    final token = input.substring(start, pos);
    if (token.isEmpty) _error('Unexpected character "${input[pos]}"');

    final colonIndex = token.indexOf(':');
    if (colonIndex < 0) {
      return TextNode(token);
    }

    final field = token.substring(0, colonIndex);
    if (!RegExp(r'^[a-z]+$').hasMatch(field)) {
      _error('Invalid filter field "$field"');
    }
    if (!knownFields.contains(field)) {
      _error('Unknown filter field "$field"');
    }

    var value = token.substring(colonIndex + 1);
    var operator = FilterOperator.eq;

    // Numeric comparison operators. Two-char operators must be checked
    // before their one-char prefixes.
    for (final entry in [
      ('>=', FilterOperator.gte),
      ('<=', FilterOperator.lte),
      ('>', FilterOperator.gt),
      ('<', FilterOperator.lt),
    ]) {
      if (value.startsWith(entry.$1)) {
        operator = entry.$2;
        value = value.substring(entry.$1.length);
        break;
      }
    }
    if (value.isEmpty) {
      _error('Missing value for filter "$field:"');
    }
    if (operator != FilterOperator.eq && num.tryParse(value) == null) {
      _error('Operator ${operator.name} requires a numeric value, got "$value"');
    }

    // Validate known value sets.
    if (field == 'is' && !knownIsValues.contains(value)) {
      _error('Unknown is value "$value"');
    }
    if (field == 'flag' && !knownFlagValues.contains(value)) {
      _error('Unknown flag value "$value"');
    }

    return FilterNode(field, value, operator: operator);
  }
}
