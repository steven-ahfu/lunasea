import 'package:lunasea/core.dart';

Future<void> showLunaErrorSnackBar({
  required String title,
  dynamic error,
  String? message,
  bool showButton = false,
  String buttonText = 'view',
  Function? buttonOnPressed,
}) async {
  final response = error is DioException ? error.response : null;
  final serverMessage = switch (response?.data) {
    {'message': final String text} when text.trim().isNotEmpty => text.trim(),
    _ => null,
  };
  final status = response?.statusCode;
  return showLunaSnackBar(
    title: title,
    message: message ?? serverMessage ?? LunaLogger.checkLogsMessage,
    type: LunaSnackbarType.ERROR,
    showButton: error != null || showButton,
    buttonText: buttonText,
    buttonOnPressed: () async {
      if (error != null) {
        final detail = serverMessage != null && status != null
            ? 'HTTP $status\n$serverMessage'
            : serverMessage ?? error.toString();
        LunaDialogs().textPreview(LunaState.context, 'Error', detail);
      } else if (buttonOnPressed != null) {
        buttonOnPressed();
      }
    },
  );
}
