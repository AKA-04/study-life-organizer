import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models.dart';
import '../../features/scheduling/domain/schedule_engine.dart';
import '../../features/settings/prefs.dart';

/// Formats dates and times for the current language and clock setting.
class Fmt {
  Fmt(this.locale, this.h24);
  final String locale;
  final bool h24;

  String time(DateTime t) =>
      (h24 ? DateFormat.Hm(locale) : DateFormat.jm(locale)).format(t);
  String range(DateTime a, DateTime b) => '${time(a)} – ${time(b)}';
  String minuteOfDay(int m) => time(DateTime(2026, 1, 1, 0, m));
  String day(DateTime d) => DateFormat.MMMEd(locale).format(d);
  String fullDay(DateTime d) => DateFormat.MMMMEEEEd(locale).format(d);
  String month(DateTime d) => DateFormat.yMMMM(locale).format(d);
  String weekday(DateTime d) => DateFormat.E(locale).format(d);
  String dateTime(DateTime d) => '${day(d)}, ${time(d)}';
}

final fmtProvider = Provider((ref) => Fmt(ref.watch(localeProvider).languageCode,
    ref.watch(prefsProvider.select((p) => p.use24h))));

/// First day of the week containing [d].
DateTime weekStartOf(DateTime d, int firstWeekday) =>
    addDays(d, -((d.weekday - firstWeekday) % 7));

extension Durations on AppLocalizations {
  String mins(int m) => m < 60
      ? minutesShort(m)
      : m % 60 == 0 ? hoursShort(m ~/ 60) : hoursMinutes(m ~/ 60, m % 60);

  String category(TaskCategory c) => switch (c) {
        TaskCategory.firstStudy => catFirstStudy,
        TaskCategory.lecture => catLecture,
        TaskCategory.questions => catQuestions,
        TaskCategory.personalStudy => catPersonalStudy,
        TaskCategory.revision => catRevision,
        TaskCategory.examPractice => catExamPractice,
        TaskCategory.assignment => catAssignment,
        TaskCategory.personal => catPersonal,
        TaskCategory.appointment => catAppointment,
        TaskCategory.household => catHousehold,
      };

  String recurrence(Recurrence r) => switch (r) {
        Recurrence.once => recOnce,
        Recurrence.hourly => recHourly,
        Recurrence.daily => recDaily,
        Recurrence.weekly => recWeekly,
        Recurrence.monthly => recMonthly,
      };
}

class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.onTap, this.color, this.padding});
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(context.shape.radius), look = context.shape.prefs.cardLook;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: [
        if (look == CardLook.soft)
          BoxShadow(
              color: context.colors.shadow.withValues(alpha: .05),
              blurRadius: 18,
              offset: const Offset(0, 6)),
      ]),
      child: Material(
        color: color ?? context.colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: look == CardLook.outlined
                ? BorderSide(color: context.colors.outlineVariant)
                : BorderSide.none),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
              padding: padding ?? EdgeInsets.all(context.shape.gap + 4),
              child: child),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.body, this.action});
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: context.colors.primary),
            const SizedBox(height: 16),
            Text(title, style: context.text.titleMedium, textAlign: TextAlign.center),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(body!,
                  textAlign: TextAlign.center,
                  style: context.text.bodyMedium
                      ?.copyWith(color: context.colors.onSurfaceVariant)),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ]),
        ),
      );
}

/// Loading and error handling shared by every list.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({super.key, required this.value, required this.builder});
  final AsyncValue<T> value;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => value.when(
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => EmptyState(
            icon: Icons.error_outline_rounded,
            title: context.l.loadFailed,
            body: context.l.loadFailedBody),
      );
}

/// −/+ control for minutes and counts; tap the value to type it.
class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 600,
    this.step = 5,
    this.format,
  });

  final String label;
  final int value, min, max, step;
  final ValueChanged<int> onChanged;
  final String Function(int)? format;

  void _set(int v) => onChanged(v.clamp(min, max));

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label, style: context.text.bodyLarge)),
        IconButton(
            tooltip: context.l.less,
            onPressed: value > min ? () => _set(value - step) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded)),
        InkWell(
          onTap: () async {
            final v = await askText(context,
                title: label, initial: '$value', number: true);
            final n = int.tryParse(v ?? '');
            if (n != null) _set(n);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
            child: Center(
              widthFactor: 1,
              child: Text((format ?? context.l.mins)(value),
                  textAlign: TextAlign.center,
                  style: context.text.titleMedium),
            ),
          ),
        ),
        IconButton(
            tooltip: context.l.more_,
            onPressed: value < max ? () => _set(value + step) : null,
            icon: const Icon(Icons.add_circle_outline_rounded)),
      ]);
}

class ColorDots extends StatelessWidget {
  const ColorDots({super.key, required this.colors, required this.value, required this.onChanged, this.custom = false});
  final List<int> colors;
  final int value;
  final ValueChanged<int> onChanged;

  /// Adds a dot that opens the free colour picker.
  final bool custom;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 4, runSpacing: 4, children: [
        for (final (i, c) in {...colors, if (value != 0) value}.indexed)
          Semantics(
            button: true,
            selected: c == value,
            label: '${context.l.colour} ${i + 1}',
            child: InkResponse(
              onTap: () => onChanged(c),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: Color(c),
                  child: c == value
                      ? Icon(Icons.check_rounded, color: inkOn(Color(c)))
                      : null,
                ),
              ),
            ),
          ),
        if (custom)
          IconButton(
            tooltip: context.l.customColour,
            onPressed: () async {
              final c = await showDialog<int>(
                  context: context, builder: (_) => _ColorPicker(value));
              if (c != null) onChanged(c);
            },
            icon: const Icon(Icons.colorize_rounded),
          ),
      ]);
}

class _ColorPicker extends StatefulWidget {
  const _ColorPicker(this.initial);
  final int initial;
  @override
  State<_ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<_ColorPicker> {
  late HSLColor c = HSLColor.fromColor(Color(widget.initial));

  Widget _slider(String label, double v, double max, HSLColor Function(double) f) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label),
        Slider(value: v, max: max, onChanged: (x) => setState(() => c = f(x))),
      ]);

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      title: Text(l.customColour),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              height: 56,
              decoration: BoxDecoration(
                  color: c.toColor(),
                  borderRadius: BorderRadius.circular(context.shape.radius))),
          const SizedBox(height: 12),
          _slider(l.hue, c.hue, 360, (x) => c.withHue(x)),
          _slider(l.saturation, c.saturation, 1, (x) => c.withSaturation(x)),
          _slider(l.lightness, c.lightness, 1, (x) => c.withLightness(x)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
            onPressed: () => Navigator.pop(context, c.toColor().toARGB32()),
            child: Text(l.save)),
      ],
    );
  }
}

Future<bool> confirm(BuildContext context, String title, String body, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

Future<String?> askText(BuildContext context,
        {required String title, String initial = '', bool number = false}) =>
    showDialog<String>(
        context: context, builder: (_) => _TextDialog(title, initial, number));

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.title, this.initial, this.number);
  final String title, initial;
  final bool number;
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _c = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ok() {
    final v = _c.text.trim();
    if (v.isNotEmpty) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
            controller: _c,
            autofocus: true,
            keyboardType: widget.number ? TextInputType.number : null,
            onSubmitted: (_) => _ok()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l.cancel)),
          FilledButton(onPressed: _ok, child: Text(context.l.save)),
        ],
      );
}

void showMessage(BuildContext context, String text, {String? action, VoidCallback? onAction}) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(text),
          persist: false,
          action: action == null
              ? null
              : SnackBarAction(label: action, onPressed: onAction!)));

Future<DateTime?> pickDate(BuildContext context, DateTime initial) =>
    showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(initial.year - 2),
        lastDate: DateTime(initial.year + 5));

Future<int?> pickMinute(BuildContext context, int minute, bool h24) async {
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minute ~/ 60 % 24, minute: minute % 60),
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: h24),
        child: child!),
  );
  return t == null ? null : t.hour * 60 + t.minute;
}
