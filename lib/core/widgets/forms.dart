import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:intl/intl.dart' show Bidi;

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../data/repository.dart';
import '../db/database.dart';
import 'common.dart';
import 'wide.dart';

Future<T?> openSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
    useRootNavigator: true,
    context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => child);

/// The padding, title and keyboard room every sheet needs.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: context.text.titleLarge),
          const SizedBox(height: 14),
          ...children,
        ]),
      );
}

/// A card with a heading.
class Titled extends StatelessWidget {
  const Titled(this.title, this.children, {super.key, this.onTap, this.trailing});
  final String title;
  final List<Widget> children;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SoftCard(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: context.text.titleMedium)),
            ?trailing,
          ]),
          const SizedBox(height: 10),
          ...children,
        ]),
      );
}

class Muted extends StatelessWidget {
  const Muted(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant));
}

/// Subject, then one of its lessons. Shows nothing until a subject exists.
class SubjectLessonPicker extends ConsumerWidget {
  const SubjectLessonPicker({super.key, required this.subject, required this.lesson, required this.onChanged, this.lessons = true});
  final String? subject, lesson;
  final bool lessons;
  final void Function(String? subject, String? lesson) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? const <Subject>[];
    final own = (ref.watch(lessonsProvider).valueOrNull ?? const <Lesson>[])
        .where((x) => x.subjectId == subject)
        .toList();
    if (subjects.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      DropdownButtonFormField<String?>(
        initialValue: subjects.any((s) => s.id == subject) ? subject : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: l.subject),
        items: [
          DropdownMenuItem(value: null, child: Text(l.none)),
          for (final s in subjects) DropdownMenuItem(value: s.id, child: Text(s.name)),
        ],
        onChanged: (v) => onChanged(v, null),
      ),
      if (lessons && own.isNotEmpty) ...[
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          key: ValueKey(subject),
          initialValue: own.any((x) => x.id == lesson) ? lesson : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.lesson),
          items: [
            DropdownMenuItem(value: null, child: Text(l.none)),
            for (final x in own) DropdownMenuItem(value: x.id, child: Text(x.title)),
          ],
          onChanged: (v) => onChanged(subject, v),
        ),
      ],
      const SizedBox(height: 12),
    ]);
  }
}

/// Asks before leaving a page with unsaved edits. Call [leave] to go without
/// asking.
class UnsavedGuard extends StatefulWidget {
  const UnsavedGuard({super.key, required this.dirty, required this.child});
  final bool dirty;
  final Widget child;

  static void leave(BuildContext context) =>
      context.findAncestorStateOfType<_UnsavedGuardState>()?._leave();

  @override
  State<UnsavedGuard> createState() => _UnsavedGuardState();
}

class _UnsavedGuardState extends State<UnsavedGuard> {
  var _free = false;

  void _leave() {
    setState(() => _free = true);
    // Popping is allowed from the next frame on.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _free || !widget.dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final l = context.l;
          if (await confirm(context, l.discardTitle, l.discardBody, l.discard) && mounted) _leave();
        },
        child: widget.child,
      );
}

/// The main button of a page, kept above the keyboard.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
      minimum: context.page(8, 12 + MediaQuery.viewInsetsOf(context).bottom), child: child);
}

TextDirection directionOf(String s) =>
    Bidi.detectRtlDirectionality(s.replaceAll(RegExp(r'[#*_`>\d.\-\s|=]'), '')) ? TextDirection.rtl : TextDirection.ltr;

/// Markdown with formulas and ==highlights==, in the text's own direction.
class MarkdownView extends StatelessWidget {
  const MarkdownView(this.data, {super.key, this.style, this.streaming = false});
  final String data;
  final TextStyle? style;
  final bool streaming;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: directionOf(data),
        child: GptMarkdown(
          data,
          style: style ?? context.text.bodyLarge,
          textDirection: directionOf(data),
          isStreaming: streaming,
          useDollarSignsForLatex: true,
          inlinePatterns: [
            InlinePattern(
              pattern: RegExp(r'==([^=\n]+)=='),
              builder: (context, m, style) => TextSpan(
                  text: m.group(1),
                  style: style.copyWith(
                      backgroundColor: context.colors.tertiaryContainer,
                      color: context.colors.onTertiaryContainer)),
            ),
          ],
        ),
      );
}
