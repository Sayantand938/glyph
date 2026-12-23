/// Search query AST node. Sealed class hierarchy:
///   TextNode    — free-text search (word or quoted phrase)
///   FilterNode  — field:value filter (tag:spanish, flag:red, is:due)
///   AndNode     — both children must match
///   OrNode      — either child matches
///   NotNode     — child must NOT match
sealed class QueryNode {
  const QueryNode();
}

class TextNode extends QueryNode {
  const TextNode(this.text, {this.phrase = false});
  final String text;
  final bool phrase; // true if quoted "exact phrase"
}

class FilterNode extends QueryNode {
  const FilterNode(this.field, this.value, {this.operator = FilterOperator.eq});
  final String field; // tag, deck, flag, is, stability, difficulty
  final String value; // raw string value
  final FilterOperator operator;
}

enum FilterOperator { eq, gt, lt, gte, lte }

class AndNode extends QueryNode {
  const AndNode(this.left, this.right);
  final QueryNode left, right;
}

class OrNode extends QueryNode {
  const OrNode(this.left, this.right);
  final QueryNode left, right;
}

class NotNode extends QueryNode {
  const NotNode(this.child);
  final QueryNode child;
}
