import 'package:flutter_test/flutter_test.dart';
import 'package:glyph/shared/search/query_ast.dart';
import 'package:glyph/shared/search/query_parser.dart';

void main() {
  group('single filter', () {
    test('tag:spanish', () {
      final node = parseQuery('tag:spanish');
      expect(node, isA<FilterNode>());
      final filter = node as FilterNode;
      expect(filter.field, 'tag');
      expect(filter.value, 'spanish');
      expect(filter.operator, FilterOperator.eq);
    });

    test('flag:red', () {
      final filter = parseQuery('flag:red') as FilterNode;
      expect(filter.field, 'flag');
      expect(filter.value, 'red');
    });

    test('is:due', () {
      final filter = parseQuery('is:due') as FilterNode;
      expect(filter.field, 'is');
      expect(filter.value, 'due');
    });

    test('is:new', () {
      final filter = parseQuery('is:new') as FilterNode;
      expect(filter.field, 'is');
      expect(filter.value, 'new');
    });
  });

  group('free text', () {
    test('bare word', () {
      final node = parseQuery('hello') as TextNode;
      expect(node.text, 'hello');
      expect(node.phrase, isFalse);
    });

    test('quoted phrase', () {
      final node = parseQuery('"hello world"') as TextNode;
      expect(node.text, 'hello world');
      expect(node.phrase, isTrue);
    });
  });

  group('implicit AND', () {
    test('tag:a tag:b', () {
      final node = parseQuery('tag:a tag:b') as AndNode;
      expect(node.left, isA<FilterNode>());
      expect(node.right, isA<FilterNode>());
      expect((node.left as FilterNode).value, 'a');
      expect((node.right as FilterNode).value, 'b');
    });
  });

  group('explicit AND', () {
    test('tag:a AND tag:b', () {
      final node = parseQuery('tag:a AND tag:b') as AndNode;
      expect((node.left as FilterNode).value, 'a');
      expect((node.right as FilterNode).value, 'b');
    });

    test('AND is case-insensitive', () {
      final node = parseQuery('tag:a and tag:b') as AndNode;
      expect(node, isA<AndNode>());
    });
  });

  group('OR', () {
    test('tag:a OR tag:b', () {
      final node = parseQuery('tag:a OR tag:b') as OrNode;
      expect(node.left, isA<FilterNode>());
      expect(node.right, isA<FilterNode>());
      expect((node.left as FilterNode).value, 'a');
      expect((node.right as FilterNode).value, 'b');
    });

    test('OR is case-insensitive', () {
      final node = parseQuery('tag:a or tag:b') as OrNode;
      expect(node, isA<OrNode>());
    });
  });

  group('NOT', () {
    test('-tag:x prefix', () {
      final node = parseQuery('-tag:x') as NotNode;
      final child = node.child as FilterNode;
      expect(child.field, 'tag');
      expect(child.value, 'x');
    });

    test('NOT keyword', () {
      final node = parseQuery('NOT tag:x') as NotNode;
      expect(node.child, isA<FilterNode>());
    });

    test('NOT keyword is case-insensitive', () {
      final node = parseQuery('not tag:x') as NotNode;
      expect(node, isA<NotNode>());
    });

    test('tag:a -is:suspended', () {
      final node = parseQuery('tag:a -is:suspended') as AndNode;
      expect(node.left, isA<FilterNode>());
      expect(node.right, isA<NotNode>());
      expect(((node.right as NotNode).child as FilterNode).value, 'suspended');
    });
  });

  group('numeric operators', () {
    test('stability:>30', () {
      final filter = parseQuery('stability:>30') as FilterNode;
      expect(filter.field, 'stability');
      expect(filter.value, '30');
      expect(filter.operator, FilterOperator.gt);
    });

    test('difficulty:<=5', () {
      final filter = parseQuery('difficulty:<=5') as FilterNode;
      expect(filter.value, '5');
      expect(filter.operator, FilterOperator.lte);
    });

    test('stability:>=10', () {
      final filter = parseQuery('stability:>=10') as FilterNode;
      expect(filter.value, '10');
      expect(filter.operator, FilterOperator.gte);
    });

    test('retrievability:<0.5', () {
      final filter = parseQuery('retrievability:<0.5') as FilterNode;
      expect(filter.value, '0.5');
      expect(filter.operator, FilterOperator.lt);
    });
  });

  group('parentheses', () {
    test('(tag:a OR tag:b) is:due', () {
      final node = parseQuery('(tag:a OR tag:b) is:due') as AndNode;
      expect(node.left, isA<OrNode>());
      expect(node.right, isA<FilterNode>());
      expect((node.right as FilterNode).field, 'is');
    });

    test('nested parentheses', () {
      final node = parseQuery('(tag:a OR (tag:b AND tag:c))') as OrNode;
      expect(node.left, isA<FilterNode>());
      expect(node.right, isA<AndNode>());
    });
  });

  group('empty query', () {
    test('empty string returns null', () {
      expect(parseQuery(''), isNull);
    });

    test('whitespace only returns null', () {
      expect(parseQuery('   \t  '), isNull);
    });
  });

  group('parse errors', () {
    test('unterminated quote throws FormatException', () {
      expect(() => parseQuery('"hello'), throwsFormatException);
    });

    test('missing closing parenthesis throws FormatException', () {
      expect(() => parseQuery('(tag:a'), throwsFormatException);
    });

    test('unexpected closing parenthesis throws FormatException', () {
      expect(() => parseQuery('tag:a)'), throwsFormatException);
    });

    test('trailing OR throws FormatException', () {
      expect(() => parseQuery('tag:a OR'), throwsFormatException);
    });

    test('filter with missing value throws FormatException', () {
      expect(() => parseQuery('tag:'), throwsFormatException);
    });

    test('unknown field throws FormatException', () {
      expect(() => parseQuery('bogus:value'), throwsFormatException);
    });

    test('unknown is value throws FormatException', () {
      expect(() => parseQuery('is:onfire'), throwsFormatException);
    });

    test('unknown flag value throws FormatException', () {
      expect(() => parseQuery('flag:blue'), throwsFormatException);
    });

    test('non-numeric value with comparison operator throws', () {
      expect(() => parseQuery('stability:>abc'), throwsFormatException);
    });

    test('error message is descriptive', () {
      try {
        parseQuery('(tag:a');
        fail('should have thrown');
      } on FormatException catch (e) {
        expect(e.message, contains('parenthesis'));
      }
    });
  });

  group('complex queries', () {
    test('tag:spanish -is:suspended OR tag:french flag:red', () {
      final node =
          parseQuery('tag:spanish -is:suspended OR tag:french flag:red')
              as OrNode;
      // Left: tag:spanish AND NOT is:suspended
      final left = node.left as AndNode;
      expect(left.left, isA<FilterNode>());
      expect((left.left as FilterNode).value, 'spanish');
      expect(left.right, isA<NotNode>());
      // Right: tag:french AND flag:red
      final right = node.right as AndNode;
      expect((right.left as FilterNode).value, 'french');
      expect((right.right as FilterNode).field, 'flag');
      expect((right.right as FilterNode).value, 'red');
    });

    test('mixed text and filters', () {
      final node = parseQuery('spanish "exact phrase" tag:a') as AndNode;
      expect(node.left, isA<AndNode>());
      final inner = node.left as AndNode;
      expect(inner.left, isA<TextNode>());
      expect((inner.left as TextNode).phrase, isFalse);
      expect((inner.right as TextNode).phrase, isTrue);
      expect(node.right, isA<FilterNode>());
    });
  });
}
