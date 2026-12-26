import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lunasea/types/release_presets.dart';
import 'package:lunasea/widgets/ui.dart';

enum _Action { rename, update, delete }

class ReleasePresetsDialog extends StatefulWidget {
  final ReleaseService service;
  final ReleasePreset current;
  const ReleasePresetsDialog({
    super.key,
    required this.service,
    required this.current,
  });

  @override
  State<ReleasePresetsDialog> createState() => _PresetsState();
}

class _PresetsState extends State<ReleasePresetsDialog> {
  late final presets = ReleasePresets(widget.service);

  Future<void> _name([String? old]) async {
    var name = old ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) {
          final valid = presets.available(name, except: old);
          void submit() {
            if (valid) Navigator.pop(context, name);
          }

          return AlertDialog(
            shape: LunaUI.shapeBorder,
            title: Text(
              (old == null ? 'lunasea.PresetSave' : 'lunasea.Rename').tr(),
            ),
            content: TextFormField(
              autofocus: true,
              initialValue: old,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: 'lunasea.PresetName'.tr(),
                errorText: !valid && name.isNotEmpty
                    ? 'lunasea.PresetTaken'.tr()
                    : null,
              ),
              onChanged: (value) => refresh(() => name = value.trim()),
              onFieldSubmitted: (_) => submit(),
            ),
            actions: [
              LunaDialog.cancel(context),
              TextButton(
                onPressed: valid ? submit : null,
                child: Text('lunasea.PresetSubmit'.tr()),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (old == null) {
        presets.save(result, widget.current);
      } else {
        presets.rename(old, result);
      }
    });
  }

  Future<void> _manage(String name, _Action action) async {
    if (action == _Action.rename) return _name(name);
    final delete = action == _Action.delete;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: LunaUI.shapeBorder,
        title: Text(name),
        content: Text(
          (delete ? 'lunasea.PresetDelete' : 'lunasea.PresetReplace').tr(),
        ),
        actions: [
          LunaDialog.cancel(context),
          LunaDialog.button(
            text: (delete ? 'lunasea.Delete' : 'lunasea.Update').tr(),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      if (delete) {
        presets.delete(name);
      } else {
        presets.save(name, widget.current);
      }
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    shape: LunaUI.shapeBorder,
    title: LunaDialog.title(text: 'lunasea.FilterPresets'.tr()),
    contentPadding: LunaDialog.listDialogContentPadding(),
    content: SizedBox(
      width: 360,
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: const Icon(Icons.add_rounded, color: LunaColours.accent),
            title: Text('lunasea.PresetSave'.tr()),
            onTap: _name,
          ),
          if (presets.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'lunasea.PresetHint'.tr(),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          for (final name in presets.items.keys) _tile(name),
        ],
      ),
    ),
    actions: [LunaDialog.cancel(context, text: 'lunasea.Close'.tr())],
  );

  Widget _tile(String name) {
    final active = presets.defaultName == name;
    return ListTile(
      leading: IconButton(
        tooltip: (active ? 'lunasea.PresetUnset' : 'lunasea.PresetSet').tr(),
        icon: Icon(
          active ? Icons.star_rounded : Icons.star_border_rounded,
          color: active ? LunaColours.accent : null,
        ),
        onPressed: () => setState(() => presets.toggleDefault(name)),
      ),
      title: Text(name),
      subtitle: active ? Text('lunasea.PresetDefault'.tr()) : null,
      onTap: () => Navigator.pop(context, presets.items[name]),
      trailing: PopupMenuButton<_Action>(
        onSelected: (action) => _manage(name, action),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: _Action.rename,
            child: Text('lunasea.Rename'.tr()),
          ),
          PopupMenuItem(
            value: _Action.update,
            child: Text('lunasea.PresetUpdate'.tr()),
          ),
          PopupMenuItem(
            value: _Action.delete,
            child: Text('lunasea.Delete'.tr()),
          ),
        ],
      ),
    );
  }
}
