import 'package:glyph_core/glyph_core.dart';
import 'package:test/test.dart';

void main() {
  test('Note.options enumerates option1..option4 in order', () {
    final note = Note(
      id: 1,
      deckId: 1,
      question: 'q',
      option1: 'o1',
      option2: 'o2',
      option3: 'o3',
      option4: 'o4',
      answer: 1,
      explanation: '',
      tags: '',
      createdAt: DateTime.utc(2026),
    );
    expect(note.options, ['o1', 'o2', 'o3', 'o4']);
  });
}
