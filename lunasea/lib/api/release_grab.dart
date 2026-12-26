import 'package:dio/dio.dart';

enum ReleaseGrab { sent, alreadySent }

// Keep the result across tile rebuilds, but let a fresh search start over.
final _grabs = Expando<Future<ReleaseGrab>>();

Future<ReleaseGrab> grabReleaseOnce(
  Object release,
  Future<void> Function() send,
) async {
  final previous = _grabs[release];
  if (previous != null) {
    await previous;
    return ReleaseGrab.alreadySent;
  }

  final request = _send(send);
  _grabs[release] = request;
  try {
    return await request;
  } catch (_) {
    _grabs[release] = null;
    rethrow;
  }
}

Future<ReleaseGrab> _send(Future<void> Function() send) async {
  try {
    await send();
    return ReleaseGrab.sent;
  } on DioException catch (error) {
    // A 409 can also mean the indexer failed to supply the release.
    final response = error.response;
    final message = switch (response?.data) {
      {'message': final String text} => text,
      final String text => text,
      _ => '',
    };
    if (response?.statusCode == 409 &&
        RegExp(
          r'\balready (?:been )?(?:grabbed|queued|downloading|in (?:the )?(?:download )?queue|added to (?:the )?download client)\b',
          caseSensitive: false,
        ).hasMatch(message)) {
      return ReleaseGrab.alreadySent;
    }
    rethrow;
  }
}
