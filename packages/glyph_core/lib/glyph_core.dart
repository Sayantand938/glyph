/// Glyph core — public barrel.
///
/// Pure layers only: domain + application (the [GlyphBackend] contract,
/// wire types, [ApiFailure]). No Drift, no `dart:io` — safe for any client.
/// Bootstrap points additionally import `glyph_core_infra.dart` for the opener.
library;

export 'src/domain/deck.dart';
export 'src/domain/note.dart';
export 'src/domain/card.dart';
export 'src/domain/fsrs.dart';
export 'src/domain/fsrs_optimizer.dart';
export 'src/domain/fuzz.dart';
export 'src/domain/note_search.dart';
export 'src/application/api_failure.dart';
export 'src/application/contract.dart';
export 'src/application/facade.dart';
export 'src/application/search/query_ast.dart';
export 'src/application/search/query_evaluator.dart';
export 'src/application/search/query_parser.dart';
