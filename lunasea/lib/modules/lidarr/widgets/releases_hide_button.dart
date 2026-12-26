import 'package:flutter/material.dart';
import 'package:lunasea/core.dart';

class LidarrReleasesHideButton extends StatelessWidget {
  final bool hideRejected;
  final ValueChanged<bool> onChanged;

  const LidarrReleasesHideButton({
    super.key,
    required this.hideRejected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => LunaCard(
    context: context,
    child: LunaIconButton(
      icon: hideRejected
          ? Icons.visibility_off_rounded
          : Icons.visibility_rounded,
      onPressed: () => onChanged(!hideRejected),
    ),
    height: LunaTextInputBar.defaultHeight,
    width: LunaTextInputBar.defaultHeight,
    margin:
        LunaTextInputBar.appBarMargin.subtract(
              const EdgeInsets.only(left: 12.0),
            )
            as EdgeInsets,
    color: Theme.of(context).canvasColor,
  );
}
