import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import 'prefs.dart';

class SettingsSection extends StatelessWidget {
  const SettingsSection(this.title, this.children, {super.key});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: context.shape.gap),
        child: SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.text.titleMedium),
            const SizedBox(height: 10),
            ...children,
          ]),
        ),
      );
}

class SettingsChoice<T> extends StatelessWidget {
  const SettingsChoice(this.title, this.value, this.options, this.onPick, {super.key});
  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in options.entries)
              ChoiceChip(label: Text(e.value), selected: e.key == value, onSelected: (_) => onPick(e.key)),
          ]),
        ]),
      );
}

class SettingsToggle extends ConsumerWidget {
  const SettingsToggle(this.title, this.prefKey, this.value, {super.key, this.hint});
  final String title, prefKey;
  final String? hint;
  final bool value;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: hint == null ? null : Text(hint!),
      value: value,
      onChanged: (x) => ref.read(prefsProvider.notifier).set(prefKey, x));
}
