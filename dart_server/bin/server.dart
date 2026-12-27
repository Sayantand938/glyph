import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';

import 'app_router.dart';
import 'handlers/context.dart';

const _corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

Middleware _corsMiddleware() {
  return (innerHandler) {
    return (request) async {
      if (request.method == 'OPTIONS') {
        return Response.ok('', headers: _corsHeaders);
      }
      final response = await innerHandler(request);
      return response.change(headers: _corsHeaders);
    };
  };
}

void main(List<String> args) async {
  final dbPath = Platform.environment['GLYPH_DB_PATH'] ?? '../data/glyph.db';
  db = GlyphDatabase(dbPath);
  mediaDir = Directory('${File(dbPath).parent.path}/media');
  await mediaDir.create(recursive: true);

  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_corsMiddleware())
      .addHandler(buildAppRouter().call);

  final port = int.parse(Platform.environment['PORT'] ?? '8899');
  final server = await serve(handler, InternetAddress.anyIPv4, port);
  print('Glyph server listening on http://${server.address.host}:${server.port}');
  print('Database: $dbPath');
}
