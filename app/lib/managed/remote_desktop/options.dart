import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import 'client.dart';

typedef DesktopOptions = ({String? model, String? expert, String? mode, Set<String> skills});

String desktopModeLabel(L10n l10n, String? mode) => switch (mode) {
  'plan' => l10n.desktopRemotePlanMode,
  'ask' => l10n.desktopRemoteAskMode,
  'goal' => l10n.desktopRemoteGoalMode,
  _ => l10n.desktopRemoteNormalMode,
};

Future<DesktopOptions?> chooseDesktopOptions(
  BuildContext context,
  RemoteJson catalog, {
  required DesktopOptions initial,
  required bool creating,
  bool allowGoal = true,
}) => showModalBottomSheet<DesktopOptions>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _OptionsSheet(catalog: catalog, initial: initial, creating: creating, allowGoal: allowGoal),
);

class _OptionsSheet extends StatefulWidget {
  const _OptionsSheet({required this.catalog, required this.initial, required this.creating, required this.allowGoal});

  final RemoteJson catalog;
  final DesktopOptions initial;
  final bool creating;
  final bool allowGoal;

  @override
  State<_OptionsSheet> createState() => _OptionsSheetState();
}

class _OptionsSheetState extends State<_OptionsSheet> {
  late String? _model = _items('models').any((model) => model['id'] == widget.initial.model)
      ? widget.initial.model
      : null;
  late String? _expert = widget.initial.expert;
  late String? _mode = widget.initial.mode;
  late final _availableSkills = _items('skills');
  late final _skills = widget.initial.skills.intersection(_availableSkills.map((item) => item['id'] as String).toSet());
  bool _choosingSkills = false;
  String _skillQuery = '';
  static const _skillLimit = 12;

  List<RemoteJson> _items(String key) => (widget.catalog[key] as List<dynamic>? ?? []).whereType<RemoteJson>().toList();

  Widget _picker(
    String title,
    List<RemoteJson> items,
    String? value,
    ValueChanged<String?> changed, {
    String? defaultLabel,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: items.any((item) => item['id'] == value) ? value : '',
        decoration: InputDecoration(labelText: title, border: const OutlineInputBorder()),
        isExpanded: true,
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(defaultLabel ?? context.l10n.desktopRemoteUseDefault, overflow: TextOverflow.ellipsis),
          ),
          for (final item in items)
            DropdownMenuItem(
              value: item['id'] as String,
              child: Text(item['name'] as String, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: items.isEmpty ? null : (value) => changed(value == '' ? null : value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: _choosingSkills ? .94 : .8,
        child: SafeArea(child: _choosingSkills ? _skillPicker(l10n) : _options(l10n)),
      ),
    );
  }

  Widget _options(L10n l10n) {
    final models = _items('models');
    final defaultModel = models.where((item) => item['id'] == widget.catalog['defaultModelId']).firstOrNull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        Text(l10n.desktopRemoteOptions, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        _picker(
          l10n.desktopRemoteModel,
          models,
          _model,
          (value) => _model = value,
          defaultLabel: defaultModel == null ? null : l10n.desktopRemoteDefaultModel(defaultModel['name'] as String),
        ),
        if (widget.creating) _picker(l10n.desktopRemoteExpert, _items('agents'), _expert, (value) => _expert = value),
        _picker(
          l10n.desktopRemoteMode,
          [
            for (final mode in ['default', 'plan', 'ask', if (widget.allowGoal) 'goal'])
              {'id': mode, 'name': desktopModeLabel(l10n, mode)},
          ],
          _mode,
          (value) => _mode = value,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.extension_outlined),
          title: Text(l10n.desktopRemoteSkills),
          subtitle: Text(
            _availableSkills.isEmpty
                ? l10n.desktopRemoteNoSkills
                : l10n.desktopRemoteSkillSelection(_skills.length, _availableSkills.length),
          ),
          trailing: _availableSkills.isEmpty ? null : const Icon(Icons.chevron_right),
          onTap: _availableSkills.isEmpty ? null : () => setState(() => _choosingSkills = true),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(context, (model: _model, expert: _expert, mode: _mode, skills: _skills)),
          child: Text(l10n.desktopRemoteApplyOptions),
        ),
      ],
    );
  }

  Widget _skillPicker(L10n l10n) {
    final matches = _availableSkills.where((skill) {
      final name = (skill['name'] as String).toLowerCase();
      final id = (skill['id'] as String).toLowerCase();
      return name.contains(_skillQuery) || id.contains(_skillQuery);
    }).toList();
    void done() => setState(() {
      _choosingSkills = false;
      _skillQuery = '';
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: BackButton(onPressed: done),
          title: Text(l10n.desktopRemoteSkills),
          subtitle: Text(l10n.desktopRemoteSkillSelection(_skills.length, _availableSkills.length)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: TextField(
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.desktopRemoteSearchSkills,
              border: const OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _skillQuery = value.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: matches.isEmpty
              ? Center(child: Text(l10n.desktopRemoteNoSkillMatches))
              : ListView.builder(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: matches.length,
                  itemBuilder: (context, index) {
                    final skill = matches[index];
                    final id = skill['id'] as String;
                    final selected = _skills.contains(id);
                    return CheckboxListTile(
                      key: ValueKey(id),
                      title: Text(skill['name'] as String),
                      value: selected,
                      onChanged: !selected && _skills.length >= _skillLimit
                          ? null
                          : (value) => setState(() {
                              if (value == true) {
                                _skills.add(id);
                              } else {
                                _skills.remove(id);
                              }
                            }),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
