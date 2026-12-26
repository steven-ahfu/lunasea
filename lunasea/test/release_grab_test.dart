import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunasea/api/release_grab.dart';

DioException rejection(int status, String message) {
  final request = RequestOptions(path: '/api/v3/release', method: 'POST');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: request,
    response: Response(
      requestOptions: request,
      statusCode: status,
      data: {'message': message},
    ),
  );
}

void main() {
  test('repeat taps share a request and remember a successful send', () async {
    final release = Object();
    final pending = Completer<void>();
    var calls = 0;
    Future<void> send() {
      calls++;
      return pending.future;
    }

    final first = grabReleaseOnce(release, send);
    final second = grabReleaseOnce(release, send);
    pending.complete();
    expect(await first, ReleaseGrab.sent);
    expect(await second, ReleaseGrab.alreadySent);
    expect(await grabReleaseOnce(release, send), ReleaseGrab.alreadySent);
    expect(calls, 1);

    expect(await grabReleaseOnce(Object(), send), ReleaseGrab.sent);
    expect(calls, 2);
  });

  test('an explicit duplicate conflict counts as already sent', () async {
    final release = Object();
    final error = rejection(409, 'Release is already in the download queue');
    expect(
      await grabReleaseOnce(release, () async => throw error),
      ReleaseGrab.alreadySent,
    );
    expect(
      await grabReleaseOnce(release, () async => fail('resubmitted')),
      ReleaseGrab.alreadySent,
    );
  });

  test('other failures remain visible and allow retries', () async {
    final release = Object();
    for (final error in [
      rejection(409, 'Getting release from indexer failed'),
      rejection(409, 'Conflict'),
      rejection(500, 'Release already queued'),
    ]) {
      await expectLater(
        grabReleaseOnce(release, () async => throw error),
        throwsA(same(error)),
      );
    }
    expect(await grabReleaseOnce(release, () async {}), ReleaseGrab.sent);
  });
}
