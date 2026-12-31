import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Study & Life'**
  String get appName;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @tutor.
  ///
  /// In en, this message translates to:
  /// **'AI Tutor'**
  String get tutor;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @focusTimer.
  ///
  /// In en, this message translates to:
  /// **'Focus timer'**
  String get focusTimer;

  /// No description provided for @makePlan.
  ///
  /// In en, this message translates to:
  /// **'Plan my tasks'**
  String get makePlan;

  /// No description provided for @commitments.
  ///
  /// In en, this message translates to:
  /// **'Study hours and busy times'**
  String get commitments;

  /// No description provided for @focusTimerHint.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro, your schedule, or any length'**
  String get focusTimerHint;

  /// No description provided for @remindersHint.
  ///
  /// In en, this message translates to:
  /// **'One-time and repeating alarms'**
  String get remindersHint;

  /// No description provided for @commitmentsHint.
  ///
  /// In en, this message translates to:
  /// **'When you can study and when you can\'t'**
  String get commitmentsHint;

  /// No description provided for @makePlanHint.
  ///
  /// In en, this message translates to:
  /// **'Give your tasks a time automatically'**
  String get makePlanHint;

  /// No description provided for @settingsHint.
  ///
  /// In en, this message translates to:
  /// **'Language, colours, fonts and more'**
  String get settingsHint;

  /// No description provided for @accountHint.
  ///
  /// In en, this message translates to:
  /// **'Back up and sync between devices'**
  String get accountHint;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @from.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from;

  /// No description provided for @to.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get to;

  /// No description provided for @less.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get less;

  /// No description provided for @more_.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more_;

  /// No description provided for @listComma.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listComma;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @checklist.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get checklist;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'This couldn\'t be loaded'**
  String get loadFailed;

  /// No description provided for @loadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Close the app and open it again. Your data is still on this device.'**
  String get loadFailedBody;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String minutesShort(int m);

  /// No description provided for @hoursShort.
  ///
  /// In en, this message translates to:
  /// **'{h} h'**
  String hoursShort(int h);

  /// No description provided for @hoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String hoursMinutes(int h, int m);

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @nothingToday.
  ///
  /// In en, this message translates to:
  /// **'No tasks scheduled today'**
  String get nothingToday;

  /// No description provided for @doneAndLeft.
  ///
  /// In en, this message translates to:
  /// **'{done} done, {left} left'**
  String doneAndLeft(int done, int left);

  /// No description provided for @customiseHome.
  ///
  /// In en, this message translates to:
  /// **'Customise home'**
  String get customiseHome;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @nowAndNext.
  ///
  /// In en, this message translates to:
  /// **'Now and next'**
  String get nowAndNext;

  /// No description provided for @nothingNext.
  ///
  /// In en, this message translates to:
  /// **'Nothing coming up'**
  String get nothingNext;

  /// No description provided for @until.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String until(String time);

  /// No description provided for @startsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {time}'**
  String startsIn(String time);

  /// No description provided for @todaySchedule.
  ///
  /// In en, this message translates to:
  /// **'Today\'s schedule'**
  String get todaySchedule;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Today\'s numbers'**
  String get statistics;

  /// No description provided for @studiedToday.
  ///
  /// In en, this message translates to:
  /// **'studied today'**
  String get studiedToday;

  /// No description provided for @focusSessions.
  ///
  /// In en, this message translates to:
  /// **'Focus sessions'**
  String get focusSessions;

  /// No description provided for @tasksFinished.
  ///
  /// In en, this message translates to:
  /// **'Tasks finished'**
  String get tasksFinished;

  /// No description provided for @deadlines.
  ///
  /// In en, this message translates to:
  /// **'Deadlines'**
  String get deadlines;

  /// No description provided for @noDeadlines.
  ///
  /// In en, this message translates to:
  /// **'No deadlines'**
  String get noDeadlines;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @nextAlarm.
  ///
  /// In en, this message translates to:
  /// **'Next alarm'**
  String get nextAlarm;

  /// No description provided for @noAlarms.
  ///
  /// In en, this message translates to:
  /// **'No alarms set'**
  String get noAlarms;

  /// No description provided for @startMinutes.
  ///
  /// In en, this message translates to:
  /// **'Start {m} min'**
  String startMinutes(int m);

  /// No description provided for @notifyOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get notifyOffTitle;

  /// No description provided for @notifyOffBody.
  ///
  /// In en, this message translates to:
  /// **'Without them, alarms and the timer can\'t reach you when the app is closed.'**
  String get notifyOffBody;

  /// No description provided for @exactOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarms may be late'**
  String get exactOffTitle;

  /// No description provided for @exactOffBody.
  ///
  /// In en, this message translates to:
  /// **'Android needs your permission to ring at the exact minute.'**
  String get exactOffBody;

  /// No description provided for @catFirstStudy.
  ///
  /// In en, this message translates to:
  /// **'First study'**
  String get catFirstStudy;

  /// No description provided for @catLecture.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get catLecture;

  /// No description provided for @catQuestions.
  ///
  /// In en, this message translates to:
  /// **'Solving questions'**
  String get catQuestions;

  /// No description provided for @catPersonalStudy.
  ///
  /// In en, this message translates to:
  /// **'Self-study'**
  String get catPersonalStudy;

  /// No description provided for @catRevision.
  ///
  /// In en, this message translates to:
  /// **'Revision'**
  String get catRevision;

  /// No description provided for @catExamPractice.
  ///
  /// In en, this message translates to:
  /// **'Exam practice'**
  String get catExamPractice;

  /// No description provided for @catAssignment.
  ///
  /// In en, this message translates to:
  /// **'Assignment'**
  String get catAssignment;

  /// No description provided for @catPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get catPersonal;

  /// No description provided for @catAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get catAppointment;

  /// No description provided for @catHousehold.
  ///
  /// In en, this message translates to:
  /// **'Household'**
  String get catHousehold;

  /// No description provided for @recOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get recOnce;

  /// No description provided for @recHourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly'**
  String get recHourly;

  /// No description provided for @recDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get recDaily;

  /// No description provided for @recWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get recWeekly;

  /// No description provided for @recMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get recMonthly;

  /// No description provided for @addTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get addTask;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTask;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @titleNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get titleNeeded;

  /// No description provided for @kind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get kind;

  /// No description provided for @subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subject;

  /// No description provided for @lesson.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get lesson;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @breakAfter.
  ///
  /// In en, this message translates to:
  /// **'Break after'**
  String get breakAfter;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get startTime;

  /// No description provided for @notScheduled.
  ///
  /// In en, this message translates to:
  /// **'No time set'**
  String get notScheduled;

  /// No description provided for @findSlot.
  ///
  /// In en, this message translates to:
  /// **'Find a free time'**
  String get findSlot;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @lockedHint.
  ///
  /// In en, this message translates to:
  /// **'Planning and rescheduling won\'t move this task'**
  String get lockedHint;

  /// No description provided for @deadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadline;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get priorityNormal;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @addStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get addStep;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @taskDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get taskDeleted;

  /// No description provided for @taskGone.
  ///
  /// In en, this message translates to:
  /// **'This task no longer exists'**
  String get taskGone;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'What you changed on this page won\'t be saved.'**
  String get discardBody;

  /// No description provided for @startTask.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startTask;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get markDone;

  /// No description provided for @snooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get snooze;

  /// No description provided for @alarmStart.
  ///
  /// In en, this message translates to:
  /// **'Time to start'**
  String get alarmStart;

  /// No description provided for @alarmEnd.
  ///
  /// In en, this message translates to:
  /// **'Planned time is over'**
  String get alarmEnd;

  /// No description provided for @reschedule.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get reschedule;

  /// No description provided for @rescheduleMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed tasks'**
  String get rescheduleMissed;

  /// No description provided for @rescheduleDay.
  ///
  /// In en, this message translates to:
  /// **'Rest of this day'**
  String get rescheduleDay;

  /// No description provided for @rescheduleWeek.
  ///
  /// In en, this message translates to:
  /// **'Rest of this week'**
  String get rescheduleWeek;

  /// No description provided for @dayIsOver.
  ///
  /// In en, this message translates to:
  /// **'These days have already passed'**
  String get dayIsOver;

  /// No description provided for @emptyDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day'**
  String get emptyDay;

  /// No description provided for @emptyDayBody.
  ///
  /// In en, this message translates to:
  /// **'Add a task, or plan the ones without a time.'**
  String get emptyDayBody;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @overloaded.
  ///
  /// In en, this message translates to:
  /// **'{time}, over your limit'**
  String overloaded(String time);

  /// No description provided for @taskCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{no tasks} =1{1 task} other{{n} tasks}}'**
  String taskCount(int n);

  /// No description provided for @monthHint.
  ///
  /// In en, this message translates to:
  /// **'Darker days have more study planned. A flag marks a deadline.'**
  String get monthHint;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get noTasks;

  /// No description provided for @noTasksBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first one.'**
  String get noTasksBody;

  /// No description provided for @reviewChanges.
  ///
  /// In en, this message translates to:
  /// **'Review the changes'**
  String get reviewChanges;

  /// No description provided for @reviewChangesHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing changes until you apply.'**
  String get reviewChangesHint;

  /// No description provided for @nothingToChange.
  ///
  /// In en, this message translates to:
  /// **'Nothing to change'**
  String get nothingToChange;

  /// No description provided for @whyTooLong.
  ///
  /// In en, this message translates to:
  /// **'Longer than any free time in your study hours'**
  String get whyTooLong;

  /// No description provided for @whyNoRoom.
  ///
  /// In en, this message translates to:
  /// **'No room in these days'**
  String get whyNoRoom;

  /// No description provided for @issueOverlap.
  ///
  /// In en, this message translates to:
  /// **'\"{a}\" overlaps \"{b}\"'**
  String issueOverlap(String a, String b);

  /// No description provided for @issueDuration.
  ///
  /// In en, this message translates to:
  /// **'\"{a}\" has an invalid duration'**
  String issueDuration(String a);

  /// No description provided for @issueHours.
  ///
  /// In en, this message translates to:
  /// **'\"{a}\" is outside your study hours'**
  String issueHours(String a);

  /// No description provided for @issueDeadline.
  ///
  /// In en, this message translates to:
  /// **'\"{a}\" ends after its deadline'**
  String issueDeadline(String a);

  /// No description provided for @issueCommitment.
  ///
  /// In en, this message translates to:
  /// **'\"{a}\" is during \"{b}\"'**
  String issueCommitment(String a, String b);

  /// No description provided for @issueOverload.
  ///
  /// In en, this message translates to:
  /// **'{day} is over your daily study limit'**
  String issueOverload(String day);

  /// No description provided for @nothingToPlan.
  ///
  /// In en, this message translates to:
  /// **'Every task has a time'**
  String get nothingToPlan;

  /// No description provided for @nothingToPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks you add without a time will wait here.'**
  String get nothingToPlanBody;

  /// No description provided for @previewPlan.
  ///
  /// In en, this message translates to:
  /// **'Preview plan ({n})'**
  String previewPlan(int n);

  /// No description provided for @planDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get planDays;

  /// No description provided for @orderBy.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderBy;

  /// No description provided for @orderMine.
  ///
  /// In en, this message translates to:
  /// **'My order'**
  String get orderMine;

  /// No description provided for @planRules.
  ///
  /// In en, this message translates to:
  /// **'Uses your study hours, skips busy times, keeps breaks, and stays within {max} of study a day.'**
  String planRules(String max);

  /// No description provided for @changeHours.
  ///
  /// In en, this message translates to:
  /// **'Change study hours'**
  String get changeHours;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'due {day}'**
  String due(String day);

  /// No description provided for @studyHours.
  ///
  /// In en, this message translates to:
  /// **'Study hours'**
  String get studyHours;

  /// No description provided for @studyHoursHint.
  ///
  /// In en, this message translates to:
  /// **'Plans only use these hours.'**
  String get studyHoursHint;

  /// No description provided for @dayOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get dayOff;

  /// No description provided for @maxDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily study limit'**
  String get maxDaily;

  /// No description provided for @busyTimes.
  ///
  /// In en, this message translates to:
  /// **'Busy times'**
  String get busyTimes;

  /// No description provided for @busyTimesHint.
  ///
  /// In en, this message translates to:
  /// **'School, work or anything else that plans should avoid.'**
  String get busyTimesHint;

  /// No description provided for @addCommitment.
  ///
  /// In en, this message translates to:
  /// **'Add busy time'**
  String get addCommitment;

  /// No description provided for @commitmentName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get commitmentName;

  /// No description provided for @pickADay.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day'**
  String get pickADay;

  /// No description provided for @endAfterStart.
  ///
  /// In en, this message translates to:
  /// **'The end must be after the start'**
  String get endAfterStart;

  /// No description provided for @breakTime.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get breakTime;

  /// No description provided for @focusTime.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusTime;

  /// No description provided for @longBreak.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get longBreak;

  /// No description provided for @rounds.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get rounds;

  /// No description provided for @pomodoro.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro'**
  String get pomodoro;

  /// No description provided for @mySchedule.
  ///
  /// In en, this message translates to:
  /// **'My schedule'**
  String get mySchedule;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// No description provided for @scheduleModeHint.
  ///
  /// In en, this message translates to:
  /// **'Runs today\'s tasks in order with their own durations and breaks.'**
  String get scheduleModeHint;

  /// No description provided for @durationAndBreak.
  ///
  /// In en, this message translates to:
  /// **'{d}, then {b} break'**
  String durationAndBreak(String d, String b);

  /// No description provided for @startFromHere.
  ///
  /// In en, this message translates to:
  /// **'Start from here'**
  String get startFromHere;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @restart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @skipBreak.
  ///
  /// In en, this message translates to:
  /// **'Skip break'**
  String get skipBreak;

  /// No description provided for @extendSession.
  ///
  /// In en, this message translates to:
  /// **'+5 min'**
  String get extendSession;

  /// No description provided for @extendBreak.
  ///
  /// In en, this message translates to:
  /// **'+5 min break'**
  String get extendBreak;

  /// No description provided for @endSession.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endSession;

  /// No description provided for @endTitle.
  ///
  /// In en, this message translates to:
  /// **'End this session?'**
  String get endTitle;

  /// No description provided for @endBody.
  ///
  /// In en, this message translates to:
  /// **'The time you\'ve done so far is saved.'**
  String get endBody;

  /// No description provided for @readyWhenYouAre.
  ///
  /// In en, this message translates to:
  /// **'Ready when you are'**
  String get readyWhenYouAre;

  /// No description provided for @endsAt.
  ///
  /// In en, this message translates to:
  /// **'Ends at {time}'**
  String endsAt(String time);

  /// No description provided for @upNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}, {time}'**
  String upNext(String name, String time);

  /// No description provided for @timerAllDone.
  ///
  /// In en, this message translates to:
  /// **'All sessions finished'**
  String get timerAllDone;

  /// No description provided for @sessionSaved.
  ///
  /// In en, this message translates to:
  /// **'Your study time was added to Progress.'**
  String get sessionSaved;

  /// No description provided for @newSession.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get newSession;

  /// No description provided for @breakOver.
  ///
  /// In en, this message translates to:
  /// **'Break is over'**
  String get breakOver;

  /// No description provided for @sessionOver.
  ///
  /// In en, this message translates to:
  /// **'Session is over'**
  String get sessionOver;

  /// No description provided for @nowRunning.
  ///
  /// In en, this message translates to:
  /// **'Now: {name}'**
  String nowRunning(String name);

  /// No description provided for @tapToStart.
  ///
  /// In en, this message translates to:
  /// **'Tap to start: {name}'**
  String tapToStart(String name);

  /// No description provided for @minutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 minute left} other{{n} minutes left}}'**
  String minutesLeft(int n);

  /// No description provided for @fullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get fullScreen;

  /// No description provided for @tapToLeave.
  ///
  /// In en, this message translates to:
  /// **'Tap to leave full screen'**
  String get tapToLeave;

  /// No description provided for @timerSettings.
  ///
  /// In en, this message translates to:
  /// **'Timer settings'**
  String get timerSettings;

  /// No description provided for @shapeCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get shapeCircle;

  /// No description provided for @shapeVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get shapeVertical;

  /// No description provided for @shapeHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Horizontal'**
  String get shapeHorizontal;

  /// No description provided for @focusColour.
  ///
  /// In en, this message translates to:
  /// **'Focus colour'**
  String get focusColour;

  /// No description provided for @breakColour.
  ///
  /// In en, this message translates to:
  /// **'Break colour'**
  String get breakColour;

  /// No description provided for @autoBreak.
  ///
  /// In en, this message translates to:
  /// **'Start breaks automatically'**
  String get autoBreak;

  /// No description provided for @autoNext.
  ///
  /// In en, this message translates to:
  /// **'Start the next session automatically'**
  String get autoNext;

  /// No description provided for @autoNextHint.
  ///
  /// In en, this message translates to:
  /// **'Study time counts even if you walk away'**
  String get autoNextHint;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// No description provided for @warnBefore.
  ///
  /// In en, this message translates to:
  /// **'Warn before the end'**
  String get warnBefore;

  /// No description provided for @appliesNext.
  ///
  /// In en, this message translates to:
  /// **'Sound and automatic starts apply from the next session.'**
  String get appliesNext;

  /// No description provided for @conflictTitle.
  ///
  /// In en, this message translates to:
  /// **'This runs into your next task'**
  String get conflictTitle;

  /// No description provided for @conflictBody.
  ///
  /// In en, this message translates to:
  /// **'The extra time reaches \"{name}\". What should happen?'**
  String conflictBody(String name);

  /// No description provided for @conflictKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep the schedule as it is'**
  String get conflictKeep;

  /// No description provided for @conflictPush.
  ///
  /// In en, this message translates to:
  /// **'Move the following tasks later'**
  String get conflictPush;

  /// No description provided for @conflictSkipBreak.
  ///
  /// In en, this message translates to:
  /// **'Skip the next break'**
  String get conflictSkipBreak;

  /// No description provided for @conflictMoveNext.
  ///
  /// In en, this message translates to:
  /// **'Move only the next task'**
  String get conflictMoveNext;

  /// No description provided for @tutorOffTitle.
  ///
  /// In en, this message translates to:
  /// **'The tutor isn\'t available yet'**
  String get tutorOffTitle;

  /// No description provided for @tutorOffBody.
  ///
  /// In en, this message translates to:
  /// **'It will explain lessons and answer questions once the AI service is connected.'**
  String get tutorOffBody;

  /// No description provided for @addSubject.
  ///
  /// In en, this message translates to:
  /// **'Add subject'**
  String get addSubject;

  /// No description provided for @subjectName.
  ///
  /// In en, this message translates to:
  /// **'Subject name'**
  String get subjectName;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @noSubjects.
  ///
  /// In en, this message translates to:
  /// **'No subjects yet'**
  String get noSubjects;

  /// No description provided for @noSubjectsBody.
  ///
  /// In en, this message translates to:
  /// **'Add your subjects, then their lessons, and plan them on your schedule.'**
  String get noSubjectsBody;

  /// No description provided for @noLessons.
  ///
  /// In en, this message translates to:
  /// **'No lessons yet'**
  String get noLessons;

  /// No description provided for @noLessonsBody.
  ///
  /// In en, this message translates to:
  /// **'Add the lessons you need to study.'**
  String get noLessonsBody;

  /// No description provided for @lessonsDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {all} lessons done'**
  String lessonsDone(int done, int all);

  /// No description provided for @addLesson.
  ///
  /// In en, this message translates to:
  /// **'Add lesson'**
  String get addLesson;

  /// No description provided for @lessonTitle.
  ///
  /// In en, this message translates to:
  /// **'Lesson name'**
  String get lessonTitle;

  /// No description provided for @chapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter or unit'**
  String get chapter;

  /// No description provided for @fromPage.
  ///
  /// In en, this message translates to:
  /// **'From page'**
  String get fromPage;

  /// No description provided for @toPage.
  ///
  /// In en, this message translates to:
  /// **'To page'**
  String get toPage;

  /// No description provided for @pages.
  ///
  /// In en, this message translates to:
  /// **'Pages {a}–{b}'**
  String pages(String a, String b);

  /// No description provided for @badPages.
  ///
  /// In en, this message translates to:
  /// **'Check the page numbers'**
  String get badPages;

  /// No description provided for @planLesson.
  ///
  /// In en, this message translates to:
  /// **'Add as task'**
  String get planLesson;

  /// No description provided for @deleteSubjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deleteSubjectTitle(String name);

  /// No description provided for @deleteSubjectBody.
  ///
  /// In en, this message translates to:
  /// **'Its lessons are deleted too. Your tasks and recorded study time stay.'**
  String get deleteSubjectBody;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @myReminders.
  ///
  /// In en, this message translates to:
  /// **'My reminders'**
  String get myReminders;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get noReminders;

  /// No description provided for @reminderOver.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get reminderOver;

  /// No description provided for @remindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me to'**
  String get remindMe;

  /// No description provided for @timePassed.
  ///
  /// In en, this message translates to:
  /// **'This time has already passed'**
  String get timePassed;

  /// No description provided for @monthlySkips.
  ///
  /// In en, this message translates to:
  /// **'Months without day {day} are skipped.'**
  String monthlySkips(int day);

  /// No description provided for @scheduleAlarms.
  ///
  /// In en, this message translates to:
  /// **'Schedule alarms'**
  String get scheduleAlarms;

  /// No description provided for @alarmAtStart.
  ///
  /// In en, this message translates to:
  /// **'When a task starts'**
  String get alarmAtStart;

  /// No description provided for @alarmAtEnd.
  ///
  /// In en, this message translates to:
  /// **'When a task\'s time is over'**
  String get alarmAtEnd;

  /// No description provided for @alarmAtBreakEnd.
  ///
  /// In en, this message translates to:
  /// **'When a break is over'**
  String get alarmAtBreakEnd;

  /// No description provided for @snoozeLength.
  ///
  /// In en, this message translates to:
  /// **'Snooze for'**
  String get snoozeLength;

  /// No description provided for @studyTime.
  ///
  /// In en, this message translates to:
  /// **'Study time'**
  String get studyTime;

  /// No description provided for @sameAsBefore.
  ///
  /// In en, this message translates to:
  /// **'Same as the period before'**
  String get sameAsBefore;

  /// No description provided for @moreThanBefore.
  ///
  /// In en, this message translates to:
  /// **'{time} more than the period before'**
  String moreThanBefore(String time);

  /// No description provided for @lessThanBefore.
  ///
  /// In en, this message translates to:
  /// **'{time} less than the period before'**
  String lessThanBefore(String time);

  /// No description provided for @noStatsYet.
  ///
  /// In en, this message translates to:
  /// **'Finish a task or a focus session and it will show here.'**
  String get noStatsYet;

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// No description provided for @plannedAndDone.
  ///
  /// In en, this message translates to:
  /// **'Scheduled tasks done'**
  String get plannedAndDone;

  /// No description provided for @ofTotal.
  ///
  /// In en, this message translates to:
  /// **'{a} of {b}'**
  String ofTotal(int a, int b);

  /// No description provided for @sessionsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sessionsCompleted;

  /// No description provided for @sessionsInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Ended early'**
  String get sessionsInterrupted;

  /// No description provided for @averageSession.
  ///
  /// In en, this message translates to:
  /// **'Average session'**
  String get averageSession;

  /// No description provided for @plannedTime.
  ///
  /// In en, this message translates to:
  /// **'Planned time'**
  String get plannedTime;

  /// No description provided for @actualTime.
  ///
  /// In en, this message translates to:
  /// **'Actual time'**
  String get actualTime;

  /// No description provided for @bySubject.
  ///
  /// In en, this message translates to:
  /// **'By subject'**
  String get bySubject;

  /// No description provided for @noSubject.
  ///
  /// In en, this message translates to:
  /// **'No subject'**
  String get noSubject;

  /// No description provided for @languageAndTime.
  ///
  /// In en, this message translates to:
  /// **'Language and time'**
  String get languageAndTime;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @weekStarts.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get weekStarts;

  /// No description provided for @clock24.
  ///
  /// In en, this message translates to:
  /// **'24-hour clock'**
  String get clock24;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as device'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @colour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get colour;

  /// No description provided for @customColour.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get customColour;

  /// No description provided for @hue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get hue;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// No description provided for @lightness.
  ///
  /// In en, this message translates to:
  /// **'Lightness'**
  String get lightness;

  /// No description provided for @font.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get font;

  /// No description provided for @fontSystem.
  ///
  /// In en, this message translates to:
  /// **'Device font'**
  String get fontSystem;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @roundedCards.
  ///
  /// In en, this message translates to:
  /// **'Rounded cards'**
  String get roundedCards;

  /// No description provided for @compact.
  ///
  /// In en, this message translates to:
  /// **'Compact layout'**
  String get compact;

  /// No description provided for @defaultDuration.
  ///
  /// In en, this message translates to:
  /// **'New task duration'**
  String get defaultDuration;

  /// No description provided for @defaultBreak.
  ///
  /// In en, this message translates to:
  /// **'New task break'**
  String get defaultBreak;

  /// No description provided for @myData.
  ///
  /// In en, this message translates to:
  /// **'My data'**
  String get myData;

  /// No description provided for @myDataBody.
  ///
  /// In en, this message translates to:
  /// **'Everything is stored on this device. It is only copied to the cloud if you sign in.'**
  String get myDataBody;

  /// No description provided for @eraseDevice.
  ///
  /// In en, this message translates to:
  /// **'Erase data on this device'**
  String get eraseDevice;

  /// No description provided for @eraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase everything on this device?'**
  String get eraseTitle;

  /// No description provided for @eraseBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks, subjects, study history and settings are removed from this device. This can\'t be undone.'**
  String get eraseBody;

  /// No description provided for @erase.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get erase;

  /// No description provided for @cloudOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup isn\'t set up'**
  String get cloudOffTitle;

  /// No description provided for @cloudOffBody.
  ///
  /// In en, this message translates to:
  /// **'This version of the app works on this device only. Everything else works normally.'**
  String get cloudOffBody;

  /// No description provided for @accountWhy.
  ///
  /// In en, this message translates to:
  /// **'Sign in to back up your data and use it on more than one device.'**
  String get accountWhy;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @badEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get badEmail;

  /// No description provided for @passwordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get passwordShort;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get haveAccount;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Create a new account'**
  String get noAccount;

  /// No description provided for @confirmEmail.
  ///
  /// In en, this message translates to:
  /// **'Open the link we emailed you, then sign in.'**
  String get confirmEmail;

  /// No description provided for @badLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password'**
  String get badLogin;

  /// No description provided for @emailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account'**
  String get emailTaken;

  /// No description provided for @cloudFailed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Check your internet and try again.'**
  String get cloudFailed;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncing;

  /// No description provided for @syncReady.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncReady;

  /// No description provided for @syncedAt.
  ///
  /// In en, this message translates to:
  /// **'Synced at {time}'**
  String syncedAt(String time);

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline. Changes will sync when you\'re connected.'**
  String get syncOffline;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Your data is safe on this device.'**
  String get syncFailed;

  /// No description provided for @syncOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'This device holds another account\'s data, so nothing was synced. Sign in with that account, or erase this device\'s data first.'**
  String get syncOtherAccount;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your account and its cloud copy are deleted for good. Data on this device stays.'**
  String get deleteAccountBody;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addCard.
  ///
  /// In en, this message translates to:
  /// **'Add card'**
  String get addCard;

  /// No description provided for @addChosen.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Add 1 chosen} other{Add {n} chosen}}'**
  String addChosen(int n);

  /// No description provided for @addColumn.
  ///
  /// In en, this message translates to:
  /// **'Add column'**
  String get addColumn;

  /// No description provided for @addExam.
  ///
  /// In en, this message translates to:
  /// **'Add exam'**
  String get addExam;

  /// No description provided for @addFiles.
  ///
  /// In en, this message translates to:
  /// **'Upload document'**
  String get addFiles;

  /// No description provided for @addFirstBox.
  ///
  /// In en, this message translates to:
  /// **'Add the first box'**
  String get addFirstBox;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @addOption.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get addOption;

  /// No description provided for @addQuestion.
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get addQuestion;

  /// No description provided for @addRevision.
  ///
  /// In en, this message translates to:
  /// **'Add revision'**
  String get addRevision;

  /// No description provided for @addRow.
  ///
  /// In en, this message translates to:
  /// **'Add row'**
  String get addRow;

  /// No description provided for @aiAnswers.
  ///
  /// In en, this message translates to:
  /// **'AI answers'**
  String get aiAnswers;

  /// No description provided for @aiBadAnswer.
  ///
  /// In en, this message translates to:
  /// **'The AI\'s answer was incomplete or could not be read. Please try again.'**
  String get aiBadAnswer;

  /// No description provided for @aiBusy.
  ///
  /// In en, this message translates to:
  /// **'The AI service is busy. Wait a minute and try again.'**
  String get aiBusy;

  /// No description provided for @aiDetail.
  ///
  /// In en, this message translates to:
  /// **'Level of detail'**
  String get aiDetail;

  /// No description provided for @aiLength.
  ///
  /// In en, this message translates to:
  /// **'Answer length'**
  String get aiLength;

  /// No description provided for @aiLimit.
  ///
  /// In en, this message translates to:
  /// **'You reached the AI limit for now. Try again later.'**
  String get aiLimit;

  /// No description provided for @aiNoCredit.
  ///
  /// In en, this message translates to:
  /// **'The AI account has no credit left. Whoever runs this app needs to add some.'**
  String get aiNoCredit;

  /// No description provided for @aiNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'AI features are not connected in this version of the app. Everything else works without them.'**
  String get aiNotSetUp;

  /// No description provided for @aiOffTitle.
  ///
  /// In en, this message translates to:
  /// **'AI is not available'**
  String get aiOffTitle;

  /// No description provided for @aiOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. AI features need the internet.'**
  String get aiOffline;

  /// No description provided for @aiReading.
  ///
  /// In en, this message translates to:
  /// **'Reading…'**
  String get aiReading;

  /// No description provided for @aiRefused.
  ///
  /// In en, this message translates to:
  /// **'The AI declined this request. Try wording it differently.'**
  String get aiRefused;

  /// No description provided for @aiServer.
  ///
  /// In en, this message translates to:
  /// **'The AI service had a problem. Please try again.'**
  String get aiServer;

  /// No description provided for @aiSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use AI features. This keeps the AI access safe.'**
  String get aiSignedOut;

  /// No description provided for @aiSpeak.
  ///
  /// In en, this message translates to:
  /// **'Read answers aloud automatically'**
  String get aiSpeak;

  /// No description provided for @aiTerms.
  ///
  /// In en, this message translates to:
  /// **'Subject terms'**
  String get aiTerms;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get aiThinking;

  /// No description provided for @aiTone.
  ///
  /// In en, this message translates to:
  /// **'Tone'**
  String get aiTone;

  /// No description provided for @aiTooLong.
  ///
  /// In en, this message translates to:
  /// **'This is too much text for one request. Choose fewer pages.'**
  String get aiTooLong;

  /// No description provided for @aiVisual.
  ///
  /// In en, this message translates to:
  /// **'Prefer visual explanations'**
  String get aiVisual;

  /// No description provided for @aiVisualHint.
  ///
  /// In en, this message translates to:
  /// **'More tables, lists and diagrams, less plain text'**
  String get aiVisualHint;

  /// No description provided for @aiWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing…'**
  String get aiWriting;

  /// No description provided for @alarmDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline is coming up'**
  String get alarmDeadline;

  /// No description provided for @alarmExam.
  ///
  /// In en, this message translates to:
  /// **'Exam is coming up'**
  String get alarmExam;

  /// No description provided for @alarmHabit.
  ///
  /// In en, this message translates to:
  /// **'Time for your habit'**
  String get alarmHabit;

  /// No description provided for @alarmRevision.
  ///
  /// In en, this message translates to:
  /// **'Revision due today'**
  String get alarmRevision;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @allLessons.
  ///
  /// In en, this message translates to:
  /// **'All lessons'**
  String get allLessons;

  /// No description provided for @answerLanguage.
  ///
  /// In en, this message translates to:
  /// **'Answer language'**
  String get answerLanguage;

  /// No description provided for @askAi.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get askAi;

  /// No description provided for @askAnything.
  ///
  /// In en, this message translates to:
  /// **'Ask anything about your studies'**
  String get askAnything;

  /// No description provided for @askAnythingBody.
  ///
  /// In en, this message translates to:
  /// **'Choose documents under Context to get answers from your own material.'**
  String get askAnythingBody;

  /// No description provided for @askTutor.
  ///
  /// In en, this message translates to:
  /// **'Ask the tutor'**
  String get askTutor;

  /// No description provided for @assignmentsDone.
  ///
  /// In en, this message translates to:
  /// **'Assignments finished'**
  String get assignmentsDone;

  /// No description provided for @assistant.
  ///
  /// In en, this message translates to:
  /// **'AI assistant'**
  String get assistant;

  /// No description provided for @assistantHint.
  ///
  /// In en, this message translates to:
  /// **'What should I arrange?'**
  String get assistantHint;

  /// No description provided for @assistantIntro.
  ///
  /// In en, this message translates to:
  /// **'Say what you need in your own words. You see every change before it is made.'**
  String get assistantIntro;

  /// No description provided for @assistantTry1.
  ///
  /// In en, this message translates to:
  /// **'Study biology chapter 3 for an hour tomorrow'**
  String get assistantTry1;

  /// No description provided for @assistantTry2.
  ///
  /// In en, this message translates to:
  /// **'Remind me to call the dentist on Sunday at 10'**
  String get assistantTry2;

  /// No description provided for @assistantTry3.
  ///
  /// In en, this message translates to:
  /// **'Add milk and bread to my shopping list'**
  String get assistantTry3;

  /// No description provided for @attach.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get attach;

  /// No description provided for @attempts.
  ///
  /// In en, this message translates to:
  /// **'Attempts'**
  String get attempts;

  /// No description provided for @autoLayout.
  ///
  /// In en, this message translates to:
  /// **'Arrange automatically'**
  String get autoLayout;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @back10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get back10;

  /// No description provided for @badChoice.
  ///
  /// In en, this message translates to:
  /// **'Fill in at least two different options and mark the right one.'**
  String get badChoice;

  /// No description provided for @badQuestion.
  ///
  /// In en, this message translates to:
  /// **'Write the question and its answer.'**
  String get badQuestion;

  /// No description provided for @before.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get before;

  /// No description provided for @bold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get bold;

  /// No description provided for @bothSides.
  ///
  /// In en, this message translates to:
  /// **'Fill in both sides.'**
  String get bothSides;

  /// No description provided for @bulletList.
  ///
  /// In en, this message translates to:
  /// **'Bulleted list'**
  String get bulletList;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @calendarHint.
  ///
  /// In en, this message translates to:
  /// **'Day, week and month views'**
  String get calendarHint;

  /// No description provided for @calendarLook.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarLook;

  /// No description provided for @cantPlay.
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be played'**
  String get cantPlay;

  /// No description provided for @cantPlayBody.
  ///
  /// In en, this message translates to:
  /// **'Try opening it in another app.'**
  String get cantPlayBody;

  /// No description provided for @cantShow.
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be shown'**
  String get cantShow;

  /// No description provided for @cantUndo.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone.'**
  String get cantUndo;

  /// No description provided for @cardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get cardBack;

  /// No description provided for @cardCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No cards} one{1 card} other{{n} cards}}'**
  String cardCount(int n);

  /// No description provided for @cardFlat.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get cardFlat;

  /// No description provided for @cardFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get cardFront;

  /// No description provided for @cardOutlined.
  ///
  /// In en, this message translates to:
  /// **'Outlined'**
  String get cardOutlined;

  /// No description provided for @cardSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft shadow'**
  String get cardSoft;

  /// No description provided for @cardStyle.
  ///
  /// In en, this message translates to:
  /// **'Card style'**
  String get cardStyle;

  /// No description provided for @cardsDue.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 card due} other{{n} cards due}}'**
  String cardsDue(int n);

  /// No description provided for @categoryColours.
  ///
  /// In en, this message translates to:
  /// **'Category colours'**
  String get categoryColours;

  /// No description provided for @chatContext.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get chatContext;

  /// No description provided for @chatContextHint.
  ///
  /// In en, this message translates to:
  /// **'The tutor only sees what you choose here.'**
  String get chatContextHint;

  /// No description provided for @checkAiFound.
  ///
  /// In en, this message translates to:
  /// **'Found by AI. Check it before adding.'**
  String get checkAiFound;

  /// No description provided for @checkAnswer.
  ///
  /// In en, this message translates to:
  /// **'Check answer'**
  String get checkAnswer;

  /// No description provided for @clearDone.
  ///
  /// In en, this message translates to:
  /// **'Remove ticked items'**
  String get clearDone;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @collectionHint.
  ///
  /// In en, this message translates to:
  /// **'Add documents to a collection from the document\'s menu.'**
  String get collectionHint;

  /// No description provided for @collections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collections;

  /// No description provided for @colorByCategory.
  ///
  /// In en, this message translates to:
  /// **'Colour by category'**
  String get colorByCategory;

  /// No description provided for @colorByCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Off: tasks take their subject\'s colour'**
  String get colorByCategoryHint;

  /// No description provided for @column.
  ///
  /// In en, this message translates to:
  /// **'Column {n}'**
  String column(Object n);

  /// No description provided for @comparedWithBefore.
  ///
  /// In en, this message translates to:
  /// **'Compared with the period before'**
  String get comparedWithBefore;

  /// No description provided for @confFair.
  ///
  /// In en, this message translates to:
  /// **'Fairly well'**
  String get confFair;

  /// No description provided for @confStrong.
  ///
  /// In en, this message translates to:
  /// **'Very well'**
  String get confStrong;

  /// No description provided for @confWeak.
  ///
  /// In en, this message translates to:
  /// **'Not well'**
  String get confWeak;

  /// No description provided for @connectedFrom.
  ///
  /// In en, this message translates to:
  /// **'Connected from'**
  String get connectedFrom;

  /// No description provided for @continue_.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continue_;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copyingFiles.
  ///
  /// In en, this message translates to:
  /// **'Adding files…'**
  String get copyingFiles;

  /// No description provided for @correct.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get correct;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 day} other{{n} days}}'**
  String days(int n);

  /// No description provided for @definition.
  ///
  /// In en, this message translates to:
  /// **'Definition'**
  String get definition;

  /// No description provided for @deleteChatBody.
  ///
  /// In en, this message translates to:
  /// **'The whole conversation is deleted.'**
  String get deleteChatBody;

  /// No description provided for @deleteExamBody.
  ///
  /// In en, this message translates to:
  /// **'Its open revisions are deleted too. Finished ones stay in your reports.'**
  String get deleteExamBody;

  /// No description provided for @deleteFileBody.
  ///
  /// In en, this message translates to:
  /// **'The file and its text are deleted. Notes and materials made from it stay.'**
  String get deleteFileBody;

  /// No description provided for @deleteFolderBody.
  ///
  /// In en, this message translates to:
  /// **'The files inside are kept and move one level up.'**
  String get deleteFolderBody;

  /// No description provided for @deleteHabitBody.
  ///
  /// In en, this message translates to:
  /// **'Its history is deleted too.'**
  String get deleteHabitBody;

  /// No description provided for @deleteListBody.
  ///
  /// In en, this message translates to:
  /// **'Everything on the list is deleted.'**
  String get deleteListBody;

  /// No description provided for @deleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteNamed(Object name);

  /// No description provided for @deleteQuizBody.
  ///
  /// In en, this message translates to:
  /// **'Its questions and results are deleted too.'**
  String get deleteQuizBody;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @doneOf.
  ///
  /// In en, this message translates to:
  /// **'{a} of {b} done'**
  String doneOf(Object a, Object b);

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @dueDay.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get dueDay;

  /// No description provided for @dueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get dueNow;

  /// No description provided for @emptyList.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this list yet'**
  String get emptyList;

  /// No description provided for @eveningRoutine.
  ///
  /// In en, this message translates to:
  /// **'Evening routine'**
  String get eveningRoutine;

  /// No description provided for @exam.
  ///
  /// In en, this message translates to:
  /// **'Exam'**
  String get exam;

  /// No description provided for @examLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons in this exam'**
  String get examLessons;

  /// No description provided for @examNoLessons.
  ///
  /// In en, this message translates to:
  /// **'Choose the lessons this exam covers to see your readiness and make a plan.'**
  String get examNoLessons;

  /// No description provided for @exams.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get exams;

  /// No description provided for @explainMistakes.
  ///
  /// In en, this message translates to:
  /// **'Explain my mistakes'**
  String get explainMistakes;

  /// No description provided for @explanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get explanation;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'The export did not work. Please try again.'**
  String get exportFailed;

  /// No description provided for @exportImages.
  ///
  /// In en, this message translates to:
  /// **'Export as images'**
  String get exportImages;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF'**
  String get exportPdf;

  /// No description provided for @falseWord.
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get falseWord;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// No description provided for @fileDetails.
  ///
  /// In en, this message translates to:
  /// **'File details'**
  String get fileDetails;

  /// No description provided for @fileGone.
  ///
  /// In en, this message translates to:
  /// **'This file is no longer here'**
  String get fileGone;

  /// No description provided for @fileTypes.
  ///
  /// In en, this message translates to:
  /// **'PDF, images, Word, PowerPoint, audio, video, text'**
  String get fileTypes;

  /// No description provided for @files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get files;

  /// No description provided for @filesAdded.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 file added} other{{n} files added}}'**
  String filesAdded(int n);

  /// No description provided for @filesRefused.
  ///
  /// In en, this message translates to:
  /// **'Not added (unknown type, empty or too large): {names}'**
  String filesRefused(Object names);

  /// No description provided for @findLessons.
  ///
  /// In en, this message translates to:
  /// **'Find lessons'**
  String get findLessons;

  /// No description provided for @findTerms.
  ///
  /// In en, this message translates to:
  /// **'Find definitions and formulas'**
  String get findTerms;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @finishExam.
  ///
  /// In en, this message translates to:
  /// **'Finish the exam?'**
  String get finishExam;

  /// No description provided for @firstView.
  ///
  /// In en, this message translates to:
  /// **'Opens with'**
  String get firstView;

  /// No description provided for @flashcard.
  ///
  /// In en, this message translates to:
  /// **'Flashcard'**
  String get flashcard;

  /// No description provided for @flashcards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get flashcards;

  /// No description provided for @floatingOff.
  ///
  /// In en, this message translates to:
  /// **'The floating window could not open. Allow picture-in-picture for this app in Android\'s settings.'**
  String get floatingOff;

  /// No description provided for @floatingTimer.
  ///
  /// In en, this message translates to:
  /// **'Floating timer'**
  String get floatingTimer;

  /// No description provided for @folderCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get folderCollection;

  /// No description provided for @folderExam.
  ///
  /// In en, this message translates to:
  /// **'Exam folder'**
  String get folderExam;

  /// No description provided for @folderGone.
  ///
  /// In en, this message translates to:
  /// **'This folder is no longer here'**
  String get folderGone;

  /// No description provided for @folderPlain.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folderPlain;

  /// No description provided for @folderRevision.
  ///
  /// In en, this message translates to:
  /// **'Revision folder'**
  String get folderRevision;

  /// No description provided for @forExam.
  ///
  /// In en, this message translates to:
  /// **'For exam'**
  String get forExam;

  /// No description provided for @formula.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get formula;

  /// No description provided for @formulaHint.
  ///
  /// In en, this message translates to:
  /// **'One formula per line, with what each symbol means'**
  String get formulaHint;

  /// No description provided for @forward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get forward10;

  /// No description provided for @fromGallery.
  ///
  /// In en, this message translates to:
  /// **'From gallery'**
  String get fromGallery;

  /// No description provided for @fromPhone.
  ///
  /// In en, this message translates to:
  /// **'From this device'**
  String get fromPhone;

  /// No description provided for @gradeAgain.
  ///
  /// In en, this message translates to:
  /// **'Again'**
  String get gradeAgain;

  /// No description provided for @gradeEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get gradeEasy;

  /// No description provided for @gradeGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get gradeGood;

  /// No description provided for @gradeHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get gradeHard;

  /// No description provided for @habit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get habit;

  /// No description provided for @habits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get habits;

  /// No description provided for @heading.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get heading;

  /// No description provided for @heardNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing was heard. Try again.'**
  String get heardNothing;

  /// No description provided for @high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get high;

  /// No description provided for @highlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get highlight;

  /// No description provided for @hourHeight.
  ///
  /// In en, this message translates to:
  /// **'Height of an hour'**
  String get hourHeight;

  /// No description provided for @howMany.
  ///
  /// In en, this message translates to:
  /// **'How many'**
  String get howMany;

  /// No description provided for @howWell.
  ///
  /// In en, this message translates to:
  /// **'How well do you know it now?'**
  String get howWell;

  /// No description provided for @iWasRight.
  ///
  /// In en, this message translates to:
  /// **'I was right'**
  String get iWasRight;

  /// No description provided for @iWasWrong.
  ///
  /// In en, this message translates to:
  /// **'I was wrong'**
  String get iWasWrong;

  /// No description provided for @iconSize.
  ///
  /// In en, this message translates to:
  /// **'Icon size'**
  String get iconSize;

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image;

  /// No description provided for @inDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{in 1 day} other{in {n} days}}'**
  String inDays(int n);

  /// No description provided for @incorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect'**
  String get incorrect;

  /// No description provided for @isDecision.
  ///
  /// In en, this message translates to:
  /// **'This is a decision'**
  String get isDecision;

  /// No description provided for @itemGone.
  ///
  /// In en, this message translates to:
  /// **'This is no longer here'**
  String get itemGone;

  /// No description provided for @langAuto.
  ///
  /// In en, this message translates to:
  /// **'Same as my question'**
  String get langAuto;

  /// No description provided for @langEgyptian.
  ///
  /// In en, this message translates to:
  /// **'Egyptian Arabic'**
  String get langEgyptian;

  /// No description provided for @langGulf.
  ///
  /// In en, this message translates to:
  /// **'Gulf Arabic'**
  String get langGulf;

  /// No description provided for @langIraqi.
  ///
  /// In en, this message translates to:
  /// **'Iraqi Arabic'**
  String get langIraqi;

  /// No description provided for @langJordanian.
  ///
  /// In en, this message translates to:
  /// **'Jordanian Arabic'**
  String get langJordanian;

  /// No description provided for @langLevantine.
  ///
  /// In en, this message translates to:
  /// **'Levantine Arabic'**
  String get langLevantine;

  /// No description provided for @langMaghrebi.
  ///
  /// In en, this message translates to:
  /// **'Maghrebi Arabic'**
  String get langMaghrebi;

  /// No description provided for @langMixed.
  ///
  /// In en, this message translates to:
  /// **'Arabic and English mixed'**
  String get langMixed;

  /// No description provided for @langMsa.
  ///
  /// In en, this message translates to:
  /// **'Modern Standard Arabic'**
  String get langMsa;

  /// No description provided for @large.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get large;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @learningMaterial.
  ///
  /// In en, this message translates to:
  /// **'Learning material'**
  String get learningMaterial;

  /// No description provided for @lessonCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No lessons} one{1 lesson} other{{n} lessons}}'**
  String lessonCount(int n);

  /// No description provided for @lessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessons;

  /// No description provided for @lessonsAdded.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 lesson added} other{{n} lessons added}}'**
  String lessonsAdded(int n);

  /// No description provided for @lifeOrganizer.
  ///
  /// In en, this message translates to:
  /// **'Life organizer'**
  String get lifeOrganizer;

  /// No description provided for @lifeOrganizerHint.
  ///
  /// In en, this message translates to:
  /// **'Habits, routines, shopping and other lists'**
  String get lifeOrganizerHint;

  /// No description provided for @linkText.
  ///
  /// In en, this message translates to:
  /// **'Text on the line'**
  String get linkText;

  /// No description provided for @listOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get listOther;

  /// No description provided for @listProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get listProject;

  /// No description provided for @listShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get listShopping;

  /// No description provided for @lists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get lists;

  /// No description provided for @low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// No description provided for @madeByAi.
  ///
  /// In en, this message translates to:
  /// **'Made by AI'**
  String get madeByAi;

  /// No description provided for @makeFrom.
  ///
  /// In en, this message translates to:
  /// **'Make from'**
  String get makeFrom;

  /// No description provided for @makeMaterial.
  ///
  /// In en, this message translates to:
  /// **'Make study material'**
  String get makeMaterial;

  /// No description provided for @makeMore.
  ///
  /// In en, this message translates to:
  /// **'Make more from this'**
  String get makeMore;

  /// No description provided for @makeMyself.
  ///
  /// In en, this message translates to:
  /// **'Make it myself'**
  String get makeMyself;

  /// No description provided for @makeQuestions.
  ///
  /// In en, this message translates to:
  /// **'Make questions'**
  String get makeQuestions;

  /// No description provided for @makeWhat.
  ///
  /// In en, this message translates to:
  /// **'What to make'**
  String get makeWhat;

  /// No description provided for @makeWithAi.
  ///
  /// In en, this message translates to:
  /// **'Make with AI'**
  String get makeWithAi;

  /// No description provided for @mapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a box to edit it, drag to move it, pinch to zoom.'**
  String get mapHint;

  /// No description provided for @markOpen.
  ///
  /// In en, this message translates to:
  /// **'Mark your answers'**
  String get markOpen;

  /// No description provided for @markRight.
  ///
  /// In en, this message translates to:
  /// **'Mark as the right answer'**
  String get markRight;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @micFailed.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition did not work. Try again.'**
  String get micFailed;

  /// No description provided for @micOff.
  ///
  /// In en, this message translates to:
  /// **'Voice input is off. Allow the microphone for this app in Android\'s settings.'**
  String get micOff;

  /// No description provided for @mockExam.
  ///
  /// In en, this message translates to:
  /// **'Mock exam'**
  String get mockExam;

  /// No description provided for @mockHint.
  ///
  /// In en, this message translates to:
  /// **'Answers are shown only at the end'**
  String get mockHint;

  /// No description provided for @morningRoutine.
  ///
  /// In en, this message translates to:
  /// **'Morning routine'**
  String get morningRoutine;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get moveTo;

  /// No description provided for @myText.
  ///
  /// In en, this message translates to:
  /// **'My own text'**
  String get myText;

  /// No description provided for @newChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get newChat;

  /// No description provided for @newCollection.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get newCollection;

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @newList.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get newList;

  /// No description provided for @newPlan.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get newPlan;

  /// No description provided for @noAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get noAnswer;

  /// No description provided for @noAppToOpen.
  ///
  /// In en, this message translates to:
  /// **'No app on this device can open this file.'**
  String get noAppToOpen;

  /// No description provided for @noCards.
  ///
  /// In en, this message translates to:
  /// **'No cards yet'**
  String get noCards;

  /// No description provided for @noCardsBody.
  ///
  /// In en, this message translates to:
  /// **'Write your own or make them from a document.'**
  String get noCardsBody;

  /// No description provided for @noChats.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get noChats;

  /// No description provided for @noChatsBody.
  ///
  /// In en, this message translates to:
  /// **'Ask a question, or attach a document and ask about it.'**
  String get noChatsBody;

  /// No description provided for @noExams.
  ///
  /// In en, this message translates to:
  /// **'No exams coming up'**
  String get noExams;

  /// No description provided for @noFiles.
  ///
  /// In en, this message translates to:
  /// **'No files yet'**
  String get noFiles;

  /// No description provided for @noFilesBody.
  ///
  /// In en, this message translates to:
  /// **'Add documents, photos or recordings. They stay on this device and can be searched.'**
  String get noFilesBody;

  /// No description provided for @noHabits.
  ///
  /// In en, this message translates to:
  /// **'No habits yet'**
  String get noHabits;

  /// No description provided for @noLists.
  ///
  /// In en, this message translates to:
  /// **'No lists yet'**
  String get noLists;

  /// No description provided for @noNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get noNotes;

  /// No description provided for @noNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Write notes, definitions and formulas here.'**
  String get noNotesBody;

  /// No description provided for @noQuestions.
  ///
  /// In en, this message translates to:
  /// **'No questions yet'**
  String get noQuestions;

  /// No description provided for @noQuestionsBody.
  ///
  /// In en, this message translates to:
  /// **'Add your own questions, or make them from a document.'**
  String get noQuestionsBody;

  /// No description provided for @noQuizzes.
  ///
  /// In en, this message translates to:
  /// **'No quizzes yet'**
  String get noQuizzes;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get noResults;

  /// No description provided for @noResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try fewer or different words.'**
  String get noResultsBody;

  /// No description provided for @noRevisions.
  ///
  /// In en, this message translates to:
  /// **'No revisions planned'**
  String get noRevisions;

  /// No description provided for @noRoutine.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this routine yet'**
  String get noRoutine;

  /// No description provided for @noTextBody.
  ///
  /// In en, this message translates to:
  /// **'No text was found on this page.'**
  String get noTextBody;

  /// No description provided for @noVoice.
  ///
  /// In en, this message translates to:
  /// **'This device has no voice for this language. Install one in Android\'s text-to-speech settings.'**
  String get noVoice;

  /// No description provided for @noWeak.
  ///
  /// In en, this message translates to:
  /// **'No weak topics found'**
  String get noWeak;

  /// No description provided for @notAnswered.
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get notAnswered;

  /// No description provided for @notOnPhone.
  ///
  /// In en, this message translates to:
  /// **'This file is not on this device'**
  String get notOnPhone;

  /// No description provided for @notOnPhoneCloud.
  ///
  /// In en, this message translates to:
  /// **'It was added on another device. Download it to open it.'**
  String get notOnPhoneCloud;

  /// No description provided for @notOnPhoneLost.
  ///
  /// In en, this message translates to:
  /// **'It was not uploaded yet from the device where it was added.'**
  String get notOnPhoneLost;

  /// No description provided for @notToday.
  ///
  /// In en, this message translates to:
  /// **'Not today'**
  String get notToday;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @noteGone.
  ///
  /// In en, this message translates to:
  /// **'This note is no longer here'**
  String get noteGone;

  /// No description provided for @noteText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get noteText;

  /// No description provided for @nothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing due right now'**
  String get nothingDue;

  /// No description provided for @nothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get nothingHere;

  /// No description provided for @nothingMade.
  ///
  /// In en, this message translates to:
  /// **'Nothing made from this yet'**
  String get nothingMade;

  /// No description provided for @nothingToRead.
  ///
  /// In en, this message translates to:
  /// **'There is no text to work with here.'**
  String get nothingToRead;

  /// No description provided for @numberNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter a number.'**
  String get numberNeeded;

  /// No description provided for @openHint.
  ///
  /// In en, this message translates to:
  /// **'Open this file in another app to see its original layout.'**
  String get openHint;

  /// No description provided for @openMaterial.
  ///
  /// In en, this message translates to:
  /// **'Open material'**
  String get openMaterial;

  /// No description provided for @openSchedule.
  ///
  /// In en, this message translates to:
  /// **'Open schedule'**
  String get openSchedule;

  /// No description provided for @openSource.
  ///
  /// In en, this message translates to:
  /// **'Open source'**
  String get openSource;

  /// No description provided for @openWith.
  ///
  /// In en, this message translates to:
  /// **'Open with another app'**
  String get openWith;

  /// No description provided for @optionN.
  ///
  /// In en, this message translates to:
  /// **'Option {n}'**
  String optionN(Object n);

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get options;

  /// No description provided for @original.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get original;

  /// No description provided for @pageCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 page} other{{n} pages}}'**
  String pageCount(int n);

  /// No description provided for @pageN.
  ///
  /// In en, this message translates to:
  /// **'Page {n}'**
  String pageN(Object n);

  /// No description provided for @pagesRevised.
  ///
  /// In en, this message translates to:
  /// **'Pages revised'**
  String get pagesRevised;

  /// No description provided for @pagesStudied.
  ///
  /// In en, this message translates to:
  /// **'Pages studied'**
  String get pagesStudied;

  /// No description provided for @passCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Not revised yet} one{Revised once} other{Revised {n} times}}'**
  String passCount(int n);

  /// No description provided for @passN.
  ///
  /// In en, this message translates to:
  /// **'Round {n}'**
  String passN(Object n);

  /// No description provided for @passes.
  ///
  /// In en, this message translates to:
  /// **'Rounds of revision'**
  String get passes;

  /// No description provided for @past.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get past;

  /// No description provided for @pastExams.
  ///
  /// In en, this message translates to:
  /// **'Past exams'**
  String get pastExams;

  /// No description provided for @personalNote.
  ///
  /// In en, this message translates to:
  /// **'Personal note'**
  String get personalNote;

  /// No description provided for @personalise.
  ///
  /// In en, this message translates to:
  /// **'Personalization'**
  String get personalise;

  /// No description provided for @personaliseHint.
  ///
  /// In en, this message translates to:
  /// **'Colours, fonts, cards, calendar and AI answers'**
  String get personaliseHint;

  /// No description provided for @pickDays.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day.'**
  String get pickDays;

  /// No description provided for @pickFailed.
  ///
  /// In en, this message translates to:
  /// **'The files could not be opened.'**
  String get pickFailed;

  /// No description provided for @pickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file.'**
  String get pickFile;

  /// No description provided for @pickKinds.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one type of question.'**
  String get pickKinds;

  /// No description provided for @pickLesson.
  ///
  /// In en, this message translates to:
  /// **'Choose a lesson.'**
  String get pickLesson;

  /// No description provided for @pickSubjectFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a subject first.'**
  String get pickSubjectFirst;

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get place;

  /// No description provided for @plannerPicks.
  ///
  /// In en, this message translates to:
  /// **'The planner finds a time'**
  String get plannerPicks;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @postpone.
  ///
  /// In en, this message translates to:
  /// **'Postpone'**
  String get postpone;

  /// No description provided for @practice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practice;

  /// No description provided for @prepPlan.
  ///
  /// In en, this message translates to:
  /// **'Preparation plan'**
  String get prepPlan;

  /// No description provided for @prepPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Spreads the lessons over the days before the exam.'**
  String get prepPlanBody;

  /// No description provided for @putInSchedule.
  ///
  /// In en, this message translates to:
  /// **'Put in my schedule'**
  String get putInSchedule;

  /// No description provided for @qkCalculation.
  ///
  /// In en, this message translates to:
  /// **'Calculation'**
  String get qkCalculation;

  /// No description provided for @qkChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get qkChoice;

  /// No description provided for @qkExam.
  ///
  /// In en, this message translates to:
  /// **'Exam-style'**
  String get qkExam;

  /// No description provided for @qkShort.
  ///
  /// In en, this message translates to:
  /// **'Short answer'**
  String get qkShort;

  /// No description provided for @qkTrueFalse.
  ///
  /// In en, this message translates to:
  /// **'True or false'**
  String get qkTrueFalse;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @question.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// No description provided for @questionCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No questions} one{1 question} other{{n} questions}}'**
  String questionCount(int n);

  /// No description provided for @questions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get questions;

  /// No description provided for @quizzes.
  ///
  /// In en, this message translates to:
  /// **'Quizzes'**
  String get quizzes;

  /// No description provided for @readAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get readAgain;

  /// No description provided for @readAloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get readAloud;

  /// No description provided for @readFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not be read'**
  String get readFailed;

  /// No description provided for @readFromImage.
  ///
  /// In en, this message translates to:
  /// **'Text read from an image. It may contain mistakes.'**
  String get readFromImage;

  /// No description provided for @readNone.
  ///
  /// In en, this message translates to:
  /// **'No text found'**
  String get readNone;

  /// No description provided for @readPageWithAi.
  ///
  /// In en, this message translates to:
  /// **'Page {n} is sent to the AI service and its text on this device is replaced.'**
  String readPageWithAi(Object n);

  /// No description provided for @readPartly.
  ///
  /// In en, this message translates to:
  /// **'Some pages have no text'**
  String get readPartly;

  /// No description provided for @readWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be read'**
  String get readWaiting;

  /// No description provided for @readWithAi.
  ///
  /// In en, this message translates to:
  /// **'Read with AI'**
  String get readWithAi;

  /// No description provided for @readiness.
  ///
  /// In en, this message translates to:
  /// **'Readiness'**
  String get readiness;

  /// No description provided for @readinessHint.
  ///
  /// In en, this message translates to:
  /// **'From lessons studied, rounds revised and quiz results'**
  String get readinessHint;

  /// No description provided for @readingFile.
  ///
  /// In en, this message translates to:
  /// **'Reading… {n}%'**
  String readingFile(Object n);

  /// No description provided for @remindAt.
  ///
  /// In en, this message translates to:
  /// **'Time of these reminders'**
  String get remindAt;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @removeColumn.
  ///
  /// In en, this message translates to:
  /// **'Remove column'**
  String get removeColumn;

  /// No description provided for @removeRow.
  ///
  /// In en, this message translates to:
  /// **'Remove row'**
  String get removeRow;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @replacePlan.
  ///
  /// In en, this message translates to:
  /// **'This replaces the revisions of this exam that are still open.'**
  String get replacePlan;

  /// No description provided for @result.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get result;

  /// No description provided for @resultsShare.
  ///
  /// In en, this message translates to:
  /// **'Quiz results'**
  String get resultsShare;

  /// No description provided for @reviewAll.
  ///
  /// In en, this message translates to:
  /// **'Review all'**
  String get reviewAll;

  /// No description provided for @reviewCards.
  ///
  /// In en, this message translates to:
  /// **'Review cards'**
  String get reviewCards;

  /// No description provided for @reviewDone.
  ///
  /// In en, this message translates to:
  /// **'Review finished'**
  String get reviewDone;

  /// No description provided for @reviewDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Cards reviewed: {n}. To see again: {m}.'**
  String reviewDoneBody(Object n, Object m);

  /// No description provided for @reviewDue.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Review 1 due card} other{Review {n} due cards}}'**
  String reviewDue(int n);

  /// No description provided for @reviseTitle.
  ///
  /// In en, this message translates to:
  /// **'Revise {name}'**
  String reviseTitle(Object name);

  /// No description provided for @revisedShare.
  ///
  /// In en, this message translates to:
  /// **'Lessons revised'**
  String get revisedShare;

  /// No description provided for @revisionCenter.
  ///
  /// In en, this message translates to:
  /// **'Revision center'**
  String get revisionCenter;

  /// No description provided for @revisionCenterHint.
  ///
  /// In en, this message translates to:
  /// **'Exams, revisions, weak topics, cards and quizzes'**
  String get revisionCenterHint;

  /// No description provided for @revisionHint.
  ///
  /// In en, this message translates to:
  /// **'Finishing a revision offers the next one.'**
  String get revisionHint;

  /// No description provided for @revisions.
  ///
  /// In en, this message translates to:
  /// **'Revisions'**
  String get revisions;

  /// No description provided for @revisionsDone.
  ///
  /// In en, this message translates to:
  /// **'Revisions finished'**
  String get revisionsDone;

  /// No description provided for @rightAnswer.
  ///
  /// In en, this message translates to:
  /// **'Right answer'**
  String get rightAnswer;

  /// No description provided for @saveAndNext.
  ///
  /// In en, this message translates to:
  /// **'Save and add another'**
  String get saveAndNext;

  /// No description provided for @saveAsNote.
  ///
  /// In en, this message translates to:
  /// **'Save as note'**
  String get saveAsNote;

  /// No description provided for @savedIt.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedIt;

  /// No description provided for @scoreOf.
  ///
  /// In en, this message translates to:
  /// **'{a} of {b} right'**
  String scoreOf(Object a, Object b);

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchBody.
  ///
  /// In en, this message translates to:
  /// **'Finds files, their text, lessons, notes, definitions, formulas and cards.'**
  String get searchBody;

  /// No description provided for @searchChats.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get searchChats;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search everything'**
  String get searchHint;

  /// No description provided for @seeResult.
  ///
  /// In en, this message translates to:
  /// **'See result'**
  String get seeResult;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @sessionLength.
  ///
  /// In en, this message translates to:
  /// **'Length of a session'**
  String get sessionLength;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareReport.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get shareReport;

  /// No description provided for @showAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show answer'**
  String get showAnswer;

  /// No description provided for @skChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter summary'**
  String get skChapter;

  /// No description provided for @skChart.
  ///
  /// In en, this message translates to:
  /// **'Comparison chart'**
  String get skChart;

  /// No description provided for @skConceptMap.
  ///
  /// In en, this message translates to:
  /// **'Concept map'**
  String get skConceptMap;

  /// No description provided for @skDefinitions.
  ///
  /// In en, this message translates to:
  /// **'Definitions'**
  String get skDefinitions;

  /// No description provided for @skDetailed.
  ///
  /// In en, this message translates to:
  /// **'Detailed summary'**
  String get skDetailed;

  /// No description provided for @skDiagram.
  ///
  /// In en, this message translates to:
  /// **'Diagram'**
  String get skDiagram;

  /// No description provided for @skExam.
  ///
  /// In en, this message translates to:
  /// **'Exam summary'**
  String get skExam;

  /// No description provided for @skFlowchart.
  ///
  /// In en, this message translates to:
  /// **'Flowchart'**
  String get skFlowchart;

  /// No description provided for @skFormulas.
  ///
  /// In en, this message translates to:
  /// **'Formula sheet'**
  String get skFormulas;

  /// No description provided for @skIllustrated.
  ///
  /// In en, this message translates to:
  /// **'Illustrated explanation'**
  String get skIllustrated;

  /// No description provided for @skInfographic.
  ///
  /// In en, this message translates to:
  /// **'Infographic'**
  String get skInfographic;

  /// No description provided for @skMindMap.
  ///
  /// In en, this message translates to:
  /// **'Mind map'**
  String get skMindMap;

  /// No description provided for @skPages.
  ///
  /// In en, this message translates to:
  /// **'Page by page'**
  String get skPages;

  /// No description provided for @skQa.
  ///
  /// In en, this message translates to:
  /// **'Questions and answers'**
  String get skQa;

  /// No description provided for @skShort.
  ///
  /// In en, this message translates to:
  /// **'Short summary'**
  String get skShort;

  /// No description provided for @skTable.
  ///
  /// In en, this message translates to:
  /// **'Comparison table'**
  String get skTable;

  /// No description provided for @skTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get skTimeline;

  /// No description provided for @small.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get small;

  /// No description provided for @speak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get speak;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @stopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get stopListening;

  /// No description provided for @studiedShare.
  ///
  /// In en, this message translates to:
  /// **'Lessons studied'**
  String get studiedShare;

  /// No description provided for @studio.
  ///
  /// In en, this message translates to:
  /// **'Study studio'**
  String get studio;

  /// No description provided for @studioEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing made yet'**
  String get studioEmpty;

  /// No description provided for @studioEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Make summaries, maps, cards and questions yourself or from your files.'**
  String get studioEmptyBody;

  /// No description provided for @studyReminders.
  ///
  /// In en, this message translates to:
  /// **'Study reminders'**
  String get studyReminders;

  /// No description provided for @studyRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'Exams, deadlines and revisions'**
  String get studyRemindersHint;

  /// No description provided for @studyReport.
  ///
  /// In en, this message translates to:
  /// **'Study report'**
  String get studyReport;

  /// No description provided for @studyTab.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get studyTab;

  /// No description provided for @styleBrief.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get styleBrief;

  /// No description provided for @styleDetailed.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get styleDetailed;

  /// No description provided for @styleExam.
  ///
  /// In en, this message translates to:
  /// **'Exam-focused'**
  String get styleExam;

  /// No description provided for @styleExamples.
  ///
  /// In en, this message translates to:
  /// **'With examples'**
  String get styleExamples;

  /// No description provided for @styleSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get styleSimple;

  /// No description provided for @styleSocratic.
  ///
  /// In en, this message translates to:
  /// **'Guides with questions'**
  String get styleSocratic;

  /// No description provided for @styleSteps.
  ///
  /// In en, this message translates to:
  /// **'Step by step'**
  String get styleSteps;

  /// No description provided for @styleVisual.
  ///
  /// In en, this message translates to:
  /// **'Visual'**
  String get styleVisual;

  /// No description provided for @subjectColours.
  ///
  /// In en, this message translates to:
  /// **'Subject colours'**
  String get subjectColours;

  /// No description provided for @subjectProgress.
  ///
  /// In en, this message translates to:
  /// **'Lessons finished by subject'**
  String get subjectProgress;

  /// No description provided for @subjects.
  ///
  /// In en, this message translates to:
  /// **'Subjects'**
  String get subjects;

  /// No description provided for @summaries.
  ///
  /// In en, this message translates to:
  /// **'Summaries'**
  String get summaries;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @teachingStyle.
  ///
  /// In en, this message translates to:
  /// **'Teaching style'**
  String get teachingStyle;

  /// No description provided for @term.
  ///
  /// In en, this message translates to:
  /// **'Term'**
  String get term;

  /// No description provided for @termsBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get termsBoth;

  /// No description provided for @termsEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get termsEnglish;

  /// No description provided for @termsTranslated.
  ///
  /// In en, this message translates to:
  /// **'Translated'**
  String get termsTranslated;

  /// No description provided for @textTab.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get textTab;

  /// No description provided for @timeLimit.
  ///
  /// In en, this message translates to:
  /// **'Time limit'**
  String get timeLimit;

  /// No description provided for @timeUp.
  ///
  /// In en, this message translates to:
  /// **'Time is up'**
  String get timeUp;

  /// No description provided for @titleOptional.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get titleOptional;

  /// No description provided for @toneEncouraging.
  ///
  /// In en, this message translates to:
  /// **'Encouraging'**
  String get toneEncouraging;

  /// No description provided for @toneFormal.
  ///
  /// In en, this message translates to:
  /// **'Formal'**
  String get toneFormal;

  /// No description provided for @toneFriendly.
  ///
  /// In en, this message translates to:
  /// **'Friendly'**
  String get toneFriendly;

  /// No description provided for @topLevel.
  ///
  /// In en, this message translates to:
  /// **'Top level'**
  String get topLevel;

  /// No description provided for @transcribe.
  ///
  /// In en, this message translates to:
  /// **'Write out the speech'**
  String get transcribe;

  /// No description provided for @translate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translate;

  /// No description provided for @translateTo.
  ///
  /// In en, this message translates to:
  /// **'Translate to'**
  String get translateTo;

  /// No description provided for @trueWord.
  ///
  /// In en, this message translates to:
  /// **'True'**
  String get trueWord;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @typeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Type a question'**
  String get typeQuestion;

  /// No description provided for @unanswered.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 question is unanswered.} other{{n} questions are unanswered.}}'**
  String unanswered(int n);

  /// No description provided for @useMyNotes.
  ///
  /// In en, this message translates to:
  /// **'Use my notes'**
  String get useMyNotes;

  /// No description provided for @useMyNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Passages that fit your question are sent along'**
  String get useMyNotesHint;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get value;

  /// No description provided for @visuals.
  ///
  /// In en, this message translates to:
  /// **'Visuals'**
  String get visuals;

  /// No description provided for @voiceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Speech language'**
  String get voiceLanguage;

  /// No description provided for @weak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get weak;

  /// No description provided for @weakTopics.
  ///
  /// In en, this message translates to:
  /// **'Weak topics'**
  String get weakTopics;

  /// No description provided for @wereYouRight.
  ///
  /// In en, this message translates to:
  /// **'Were you right?'**
  String get wereYouRight;

  /// No description provided for @wish.
  ///
  /// In en, this message translates to:
  /// **'Anything special? (optional)'**
  String get wish;

  /// No description provided for @yourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get yourAnswer;

  /// No description provided for @lessonsFinished.
  ///
  /// In en, this message translates to:
  /// **'Lessons finished'**
  String get lessonsFinished;

  /// No description provided for @suggestTasks.
  ///
  /// In en, this message translates to:
  /// **'Suggest study tasks'**
  String get suggestTasks;

  /// No description provided for @suggestTasksRequest.
  ///
  /// In en, this message translates to:
  /// **'Suggest study tasks for this document'**
  String get suggestTasksRequest;

  /// No description provided for @aiNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'AI is not switched on for this account'**
  String get aiNotAllowed;

  /// No description provided for @emptyCell.
  ///
  /// In en, this message translates to:
  /// **'Empty cell'**
  String get emptyCell;

  /// No description provided for @importSchedule.
  ///
  /// In en, this message translates to:
  /// **'Import my schedule'**
  String get importSchedule;

  /// No description provided for @importScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'Use the timetable you already have'**
  String get importScheduleHint;

  /// No description provided for @importIntro.
  ///
  /// In en, this message translates to:
  /// **'Bring in the timetable you already have. You check everything before it is added.'**
  String get importIntro;

  /// No description provided for @importChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get importChooseFile;

  /// No description provided for @importFileHint.
  ///
  /// In en, this message translates to:
  /// **'Excel, CSV or calendar files are read on this device. PDF, Word and pictures are read by AI.'**
  String get importFileHint;

  /// No description provided for @importPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'A photo or screenshot of the timetable is sent to the AI. Hide names or ID numbers first if you don\'t want to share them.'**
  String get importPhotoHint;

  /// No description provided for @importReading.
  ///
  /// In en, this message translates to:
  /// **'Reading your schedule…'**
  String get importReading;

  /// No description provided for @importNothing.
  ///
  /// In en, this message translates to:
  /// **'No classes found'**
  String get importNothing;

  /// No description provided for @importNothingBody.
  ///
  /// In en, this message translates to:
  /// **'The app could not recognise a timetable in this file.'**
  String get importNothingBody;

  /// No description provided for @importOldExcel.
  ///
  /// In en, this message translates to:
  /// **'This is an old Excel file (.xls). Open it in Excel or Google Sheets, save it as .xlsx and choose it again.'**
  String get importOldExcel;

  /// No description provided for @importTooBig.
  ///
  /// In en, this message translates to:
  /// **'This file is larger than 10 MB.'**
  String get importTooBig;

  /// No description provided for @importUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be read. Use Excel (.xlsx), CSV, a calendar file (.ics), PDF, Word (.docx) or a picture (JPG, PNG).'**
  String get importUnreadable;

  /// No description provided for @importFound.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 entry found} other{{n} entries found}}'**
  String importFound(int n);

  /// No description provided for @importPast.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 entry is over and was left out.} other{{n} entries are over and were left out.}}'**
  String importPast(int n);

  /// No description provided for @importCheck.
  ///
  /// In en, this message translates to:
  /// **'Tap an entry to correct it. Untick what you don\'t want.'**
  String get importCheck;

  /// No description provided for @importSlots.
  ///
  /// In en, this message translates to:
  /// **'Some entries have no time. Set the time of one, and all others from the same row get it too.'**
  String get importSlots;

  /// No description provided for @importSlotFilled.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{The time was also set for 1 more entry.} other{The time was also set for {n} more entries.}}'**
  String importSlotFilled(int n);

  /// No description provided for @importColumns.
  ///
  /// In en, this message translates to:
  /// **'Choose columns'**
  String get importColumns;

  /// No description provided for @importColumnsHint.
  ///
  /// In en, this message translates to:
  /// **'For a sheet with one class per row. Say what each column holds.'**
  String get importColumnsHint;

  /// No description provided for @importReadAi.
  ///
  /// In en, this message translates to:
  /// **'Read with AI'**
  String get importReadAi;

  /// No description provided for @importOther.
  ///
  /// In en, this message translates to:
  /// **'Choose something else'**
  String get importOther;

  /// No description provided for @importApply.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get importApply;

  /// No description provided for @importAddN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Add} one{Add 1 entry} other{Add {n} entries}}'**
  String importAddN(int n);

  /// No description provided for @importAdded.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 entry added to your schedule} other{{n} entries added to your schedule}}'**
  String importAdded(int n);

  /// No description provided for @importLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 entry still needs to be completed. Untick it to leave it out.} other{{n} entries still need to be completed. Untick them to leave them out.}}'**
  String importLeft(int n);

  /// No description provided for @importKnown.
  ///
  /// In en, this message translates to:
  /// **'Already in your schedule'**
  String get importKnown;

  /// No description provided for @importGuessedEnd.
  ///
  /// In en, this message translates to:
  /// **'The file gives no end time. Check it.'**
  String get importGuessedEnd;

  /// No description provided for @importEveryOther.
  ///
  /// In en, this message translates to:
  /// **'Every two weeks in the file. The app repeats it every week.'**
  String get importEveryOther;

  /// No description provided for @importNoDay.
  ///
  /// In en, this message translates to:
  /// **'Choose the day'**
  String get importNoDay;

  /// No description provided for @importNoTime.
  ///
  /// In en, this message translates to:
  /// **'Set the time'**
  String get importNoTime;

  /// No description provided for @weeklyClass.
  ///
  /// In en, this message translates to:
  /// **'Weekly class'**
  String get weeklyClass;

  /// No description provided for @oneTimeTask.
  ///
  /// In en, this message translates to:
  /// **'One-time task'**
  String get oneTimeTask;

  /// No description provided for @wholeDay.
  ///
  /// In en, this message translates to:
  /// **'No fixed time'**
  String get wholeDay;

  /// No description provided for @clearTime.
  ///
  /// In en, this message translates to:
  /// **'Remove the time'**
  String get clearTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endTime;

  /// No description provided for @classAlarm.
  ///
  /// In en, this message translates to:
  /// **'Remind me before classes and busy times'**
  String get classAlarm;

  /// No description provided for @classLead.
  ///
  /// In en, this message translates to:
  /// **'Minutes before'**
  String get classLead;

  /// No description provided for @room.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get room;

  /// No description provided for @entryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get entryEdit;

  /// No description provided for @importSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The entries could not be saved. Nothing was added.'**
  String get importSaveFailed;

  /// No description provided for @handoffTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask ChatGPT'**
  String get handoffTitle;

  /// No description provided for @handoffStep1.
  ///
  /// In en, this message translates to:
  /// **'1. Send the request to ChatGPT. Everything it needs is already written, including the text from your files.'**
  String get handoffStep1;

  /// No description provided for @handoffPicture.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{A picture goes with it. If only the picture arrives, paste the request next to it.} other{{n} pictures go with it. If only the pictures arrive, paste the request next to them.}}'**
  String handoffPicture(int n);

  /// No description provided for @handoffLong.
  ///
  /// In en, this message translates to:
  /// **'This is a long text and ChatGPT may skip parts of it. Fewer pages at a time give better answers.'**
  String get handoffLong;

  /// No description provided for @handoffSend.
  ///
  /// In en, this message translates to:
  /// **'Send to ChatGPT'**
  String get handoffSend;

  /// No description provided for @handoffCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy request'**
  String get handoffCopy;

  /// No description provided for @handoffCopied.
  ///
  /// In en, this message translates to:
  /// **'The request is copied. You can also paste it into ChatGPT yourself.'**
  String get handoffCopied;

  /// No description provided for @handoffStep2.
  ///
  /// In en, this message translates to:
  /// **'2. When ChatGPT has finished, tap Copy under its answer, come back here and paste it.'**
  String get handoffStep2;

  /// No description provided for @handoffPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste answer'**
  String get handoffPaste;

  /// No description provided for @handoffPreparing.
  ///
  /// In en, this message translates to:
  /// **'One moment…'**
  String get handoffPreparing;

  /// No description provided for @handoffEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is copied yet. Copy ChatGPT\'s answer first.'**
  String get handoffEmpty;

  /// No description provided for @handoffStillRequest.
  ///
  /// In en, this message translates to:
  /// **'That is still the request. Copy ChatGPT\'s answer, then paste it here.'**
  String get handoffStillRequest;

  /// No description provided for @handoffCutOff.
  ///
  /// In en, this message translates to:
  /// **'The end of the answer is missing. Ask ChatGPT to send the whole answer again, then copy all of it.'**
  String get handoffCutOff;

  /// No description provided for @handoffUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like the answer to this request. Copy ChatGPT\'s whole answer, or ask it to follow the form in the request.'**
  String get handoffUnreadable;

  /// No description provided for @handoffCantShare.
  ///
  /// In en, this message translates to:
  /// **'Sharing didn\'t work. Copy the request and paste it into ChatGPT yourself.'**
  String get handoffCantShare;

  /// No description provided for @handoffCancelled.
  ///
  /// In en, this message translates to:
  /// **'Closed without an answer.'**
  String get handoffCancelled;

  /// No description provided for @micNone.
  ///
  /// In en, this message translates to:
  /// **'This device has no speech recognition. Use the microphone on your keyboard instead.'**
  String get micNone;

  /// No description provided for @handoffWebsite.
  ///
  /// In en, this message translates to:
  /// **'Open the ChatGPT website'**
  String get handoffWebsite;

  /// No description provided for @handoffWebsiteHint.
  ///
  /// In en, this message translates to:
  /// **'No ChatGPT app? The request is copied when the website opens, so just paste it there.'**
  String get handoffWebsiteHint;

  /// No description provided for @handoffWebsitePictures.
  ///
  /// In en, this message translates to:
  /// **'No ChatGPT app? The request is copied when the website opens. The pictures have to be added there by hand.'**
  String get handoffWebsitePictures;

  /// No description provided for @handoffNoBrowser.
  ///
  /// In en, this message translates to:
  /// **'No browser could be opened. The request is copied: paste it into ChatGPT yourself.'**
  String get handoffNoBrowser;

  /// No description provided for @huaweiTitle.
  ///
  /// In en, this message translates to:
  /// **'Let alarms ring on Huawei'**
  String get huaweiTitle;

  /// No description provided for @huaweiBody.
  ///
  /// In en, this message translates to:
  /// **'Huawei may close this app in the background and stop its alarms. In Settings, search for \"App launch\", find this app, turn off automatic management and leave all three switches on.'**
  String get huaweiBody;

  /// No description provided for @huaweiDone.
  ///
  /// In en, this message translates to:
  /// **'I\'ve done this'**
  String get huaweiDone;

  /// No description provided for @huaweiCantOpen.
  ///
  /// In en, this message translates to:
  /// **'Settings could not be opened. Open them yourself.'**
  String get huaweiCantOpen;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @importOverHint.
  ///
  /// In en, this message translates to:
  /// **'Study times that have passed are not ticked. Tick any that still have to be done.'**
  String get importOverHint;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateTitle;

  /// No description provided for @updateBody.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready ({size} MB). Your schedule and files stay on this device.'**
  String updateBody(Object version, Object size);

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String updateDownloading(Object percent);

  /// No description provided for @updateOpened.
  ///
  /// In en, this message translates to:
  /// **'Finish in the Android window. If it asks, allow installs from this app, then try again.'**
  String get updateOpened;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update couldn\'t be downloaded or opened. Check the internet and try again.'**
  String get updateFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
