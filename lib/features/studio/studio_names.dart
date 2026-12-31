import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../revision/revision_logic.dart';
import 'studio_doc.dart';

extension StudioNames on AppLocalizations {
  String studioKind(StudioKind k) => switch (k) {
        StudioKind.summaryDetailed => skDetailed,
        StudioKind.summaryShort => skShort,
        StudioKind.summaryExam => skExam,
        StudioKind.summaryChapter => skChapter,
        StudioKind.summaryPages => skPages,
        StudioKind.formulaSheet => skFormulas,
        StudioKind.definitions => skDefinitions,
        StudioKind.questionsAnswers => skQa,
        StudioKind.comparisonTable => skTable,
        StudioKind.mindMap => skMindMap,
        StudioKind.conceptMap => skConceptMap,
        StudioKind.flowchart => skFlowchart,
        StudioKind.diagram => skDiagram,
        StudioKind.timeline => skTimeline,
        StudioKind.infographic => skInfographic,
        StudioKind.illustrated => skIllustrated,
        StudioKind.comparisonChart => skChart,
      };

  String questionKind(QuestionKind k) => switch (k) {
        QuestionKind.choice => qkChoice,
        QuestionKind.trueFalse => qkTrueFalse,
        QuestionKind.short => qkShort,
        QuestionKind.calculation => qkCalculation,
        QuestionKind.exam => qkExam,
      };
}

IconData studioKindIcon(StudioKind k) => switch (k) {
      StudioKind.comparisonTable => Icons.table_chart_outlined,
      StudioKind.mindMap => Icons.hub_outlined,
      StudioKind.conceptMap => Icons.bubble_chart_outlined,
      StudioKind.flowchart => Icons.account_tree_outlined,
      StudioKind.diagram => Icons.schema_outlined,
      StudioKind.timeline => Icons.timeline_rounded,
      StudioKind.infographic => Icons.dashboard_outlined,
      StudioKind.illustrated => Icons.auto_stories_outlined,
      StudioKind.comparisonChart => Icons.bar_chart_rounded,
      _ => Icons.article_outlined,
    };

/// Pictures for infographics. The AI picks from these names.
const studioIcons = <String, IconData>{
  'idea': Icons.lightbulb_outline_rounded,
  'book': Icons.menu_book_rounded,
  'science': Icons.science_outlined,
  'math': Icons.functions_rounded,
  'chart': Icons.insights_rounded,
  'time': Icons.schedule_rounded,
  'people': Icons.groups_outlined,
  'person': Icons.person_outline_rounded,
  'world': Icons.public_rounded,
  'place': Icons.place_outlined,
  'money': Icons.payments_outlined,
  'health': Icons.favorite_border_rounded,
  'body': Icons.accessibility_new_rounded,
  'nature': Icons.eco_outlined,
  'water': Icons.water_drop_outlined,
  'energy': Icons.bolt_rounded,
  'heat': Icons.local_fire_department_outlined,
  'computer': Icons.computer_rounded,
  'gear': Icons.settings_outlined,
  'building': Icons.account_balance_outlined,
  'law': Icons.gavel_rounded,
  'language': Icons.translate_rounded,
  'art': Icons.palette_outlined,
  'warning': Icons.warning_amber_rounded,
  'check': Icons.check_circle_outline_rounded,
  'question': Icons.help_outline_rounded,
  'star': Icons.star_outline_rounded,
};

class StudioTile extends StatelessWidget {
  const StudioTile(this.x, {super.key});
  final StudioItem x;
  @override
  Widget build(BuildContext context) {
    final kind = StudioKind.of(x.kind);
    return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(studioKindIcon(kind), color: context.colors.primary),
        title: Text(x.title),
        subtitle: Text([context.l.studioKind(kind), if (x.byAi) context.l.madeByAi].join(' · ')),
        onTap: () => context.push('/studio/${x.id}'));
  }
}

class QuizTile extends StatelessWidget {
  const QuizTile(this.q, {super.key});
  final Quiz q;
  @override
  Widget build(BuildContext context) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(q.mock ? Icons.assignment_outlined : Icons.quiz_outlined, color: context.colors.primary),
      title: Text(q.title),
      subtitle: Text([q.mock ? context.l.mockExam : context.l.practice, if (q.byAi) context.l.madeByAi].join(' · ')),
      onTap: () => context.push('/quiz/${q.id}'));
}
