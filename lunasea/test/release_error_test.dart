import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:lunasea/router/router.dart';
import 'package:lunasea/widgets/ui/snackbar/snackbar_error.dart';

void main() {
  late Directory directory;
  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('lunasea-error-');
    Hive.init(directory.path);
    await Hive.openBox<dynamic>('lunasea');
  });
  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  testWidgets('a rejected grab shows the server reason and HTTP status', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(navigatorKey: LunaRouter.navigator, home: const Scaffold()),
    );
    const reason = 'Getting release from indexer failed';
    final request = RequestOptions(path: '/api/v3/release', method: 'POST');
    await showLunaErrorSnackBar(
      title: 'Failed to Download Release',
      error: DioException.badResponse(
        statusCode: 409,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 409,
          data: {'message': reason, 'description': 'internal stack trace'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(reason), findsOneWidget);

    await tester.tap(find.text('VIEW'));
    await tester.pumpAndSettle();
    expect(find.textContaining(reason), findsOneWidget);
    expect(find.textContaining('HTTP 409'), findsOneWidget);
    expect(find.textContaining('internal stack trace'), findsNothing);
  });
}
