// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Study & Life';

  @override
  String get home => 'Home';

  @override
  String get schedule => 'Schedule';

  @override
  String get tutor => 'AI Tutor';

  @override
  String get library => 'Library';

  @override
  String get progress => 'Progress';

  @override
  String get more => 'More';

  @override
  String get settings => 'Settings';

  @override
  String get account => 'Account';

  @override
  String get reminders => 'Reminders';

  @override
  String get focusTimer => 'Focus timer';

  @override
  String get makePlan => 'Plan my tasks';

  @override
  String get commitments => 'Study hours and busy times';

  @override
  String get focusTimerHint => 'Pomodoro, your schedule, or any length';

  @override
  String get remindersHint => 'One-time and repeating alarms';

  @override
  String get commitmentsHint => 'When you can study and when you can\'t';

  @override
  String get makePlanHint => 'Give your tasks a time automatically';

  @override
  String get settingsHint => 'Language, colours, fonts and more';

  @override
  String get accountHint => 'Back up and sync between devices';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get apply => 'Apply';

  @override
  String get allow => 'Allow';

  @override
  String get undo => 'Undo';

  @override
  String get clear => 'Clear';

  @override
  String get discard => 'Discard';

  @override
  String get none => 'None';

  @override
  String get off => 'Off';

  @override
  String get today => 'Today';

  @override
  String get now => 'Now';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get from => 'From';

  @override
  String get to => 'To';

  @override
  String get less => 'Less';

  @override
  String get more_ => 'More';

  @override
  String get listComma => ', ';

  @override
  String get day => 'Day';

  @override
  String get week => 'Week';

  @override
  String get month => 'Month';

  @override
  String get checklist => 'List';

  @override
  String get loadFailed => 'This couldn\'t be loaded';

  @override
  String get loadFailedBody =>
      'Close the app and open it again. Your data is still on this device.';

  @override
  String minutesShort(int m) {
    return '$m min';
  }

  @override
  String hoursShort(int h) {
    return '$h h';
  }

  @override
  String hoursMinutes(int h, int m) {
    return '$h h $m min';
  }

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get nothingToday => 'No tasks scheduled today';

  @override
  String doneAndLeft(int done, int left) {
    return '$done done, $left left';
  }

  @override
  String get customiseHome => 'Customise home';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get nowAndNext => 'Now and next';

  @override
  String get nothingNext => 'Nothing coming up';

  @override
  String until(String time) {
    return 'Until $time';
  }

  @override
  String startsIn(String time) {
    return 'Starts in $time';
  }

  @override
  String get todaySchedule => 'Today\'s schedule';

  @override
  String get statistics => 'Today\'s numbers';

  @override
  String get studiedToday => 'studied today';

  @override
  String get focusSessions => 'Focus sessions';

  @override
  String get tasksFinished => 'Tasks finished';

  @override
  String get deadlines => 'Deadlines';

  @override
  String get noDeadlines => 'No deadlines';

  @override
  String get overdue => 'Overdue';

  @override
  String get nextAlarm => 'Next alarm';

  @override
  String get noAlarms => 'No alarms set';

  @override
  String startMinutes(int m) {
    return 'Start $m min';
  }

  @override
  String get notifyOffTitle => 'Notifications are off';

  @override
  String get notifyOffBody =>
      'Without them, alarms and the timer can\'t reach you when the app is closed.';

  @override
  String get exactOffTitle => 'Alarms may be late';

  @override
  String get exactOffBody =>
      'Android needs your permission to ring at the exact minute.';

  @override
  String get catFirstStudy => 'First study';

  @override
  String get catLecture => 'Lecture';

  @override
  String get catQuestions => 'Solving questions';

  @override
  String get catPersonalStudy => 'Self-study';

  @override
  String get catRevision => 'Revision';

  @override
  String get catExamPractice => 'Exam practice';

  @override
  String get catAssignment => 'Assignment';

  @override
  String get catPersonal => 'Personal';

  @override
  String get catAppointment => 'Appointment';

  @override
  String get catHousehold => 'Household';

  @override
  String get recOnce => 'Once';

  @override
  String get recHourly => 'Hourly';

  @override
  String get recDaily => 'Daily';

  @override
  String get recWeekly => 'Weekly';

  @override
  String get recMonthly => 'Monthly';

  @override
  String get addTask => 'Add task';

  @override
  String get newTask => 'New task';

  @override
  String get editTask => 'Edit task';

  @override
  String get title => 'Title';

  @override
  String get titleNeeded => 'Enter a name';

  @override
  String get kind => 'Type';

  @override
  String get subject => 'Subject';

  @override
  String get lesson => 'Lesson';

  @override
  String get duration => 'Duration';

  @override
  String get breakAfter => 'Break after';

  @override
  String get startTime => 'Start time';

  @override
  String get notScheduled => 'No time set';

  @override
  String get findSlot => 'Find a free time';

  @override
  String get locked => 'Locked';

  @override
  String get lockedHint => 'Planning and rescheduling won\'t move this task';

  @override
  String get deadline => 'Deadline';

  @override
  String get priority => 'Priority';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityNormal => 'Normal';

  @override
  String get priorityHigh => 'High';

  @override
  String get steps => 'Steps';

  @override
  String get addStep => 'Add step';

  @override
  String get notes => 'Notes';

  @override
  String get taskDeleted => 'Task deleted';

  @override
  String get taskGone => 'This task no longer exists';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get discardBody => 'What you changed on this page won\'t be saved.';

  @override
  String get startTask => 'Start';

  @override
  String get markDone => 'Done';

  @override
  String get snooze => 'Snooze';

  @override
  String get alarmStart => 'Time to start';

  @override
  String get alarmEnd => 'Planned time is over';

  @override
  String get reschedule => 'Reschedule';

  @override
  String get rescheduleMissed => 'Missed tasks';

  @override
  String get rescheduleDay => 'Rest of this day';

  @override
  String get rescheduleWeek => 'Rest of this week';

  @override
  String get dayIsOver => 'These days have already passed';

  @override
  String get emptyDay => 'Nothing on this day';

  @override
  String get emptyDayBody => 'Add a task, or plan the ones without a time.';

  @override
  String get free => 'Free';

  @override
  String overloaded(String time) {
    return '$time, over your limit';
  }

  @override
  String taskCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tasks',
      one: '1 task',
      zero: 'no tasks',
    );
    return '$_temp0';
  }

  @override
  String get monthHint =>
      'Darker days have more study planned. A flag marks a deadline.';

  @override
  String get noTasks => 'No tasks yet';

  @override
  String get noTasksBody => 'Tap + to add your first one.';

  @override
  String get reviewChanges => 'Review the changes';

  @override
  String get reviewChangesHint => 'Nothing changes until you apply.';

  @override
  String get nothingToChange => 'Nothing to change';

  @override
  String get whyTooLong => 'Longer than any free time in your study hours';

  @override
  String get whyNoRoom => 'No room in these days';

  @override
  String issueOverlap(String a, String b) {
    return '\"$a\" overlaps \"$b\"';
  }

  @override
  String issueDuration(String a) {
    return '\"$a\" has an invalid duration';
  }

  @override
  String issueHours(String a) {
    return '\"$a\" is outside your study hours';
  }

  @override
  String issueDeadline(String a) {
    return '\"$a\" ends after its deadline';
  }

  @override
  String issueCommitment(String a, String b) {
    return '\"$a\" is during \"$b\"';
  }

  @override
  String issueOverload(String day) {
    return '$day is over your daily study limit';
  }

  @override
  String get nothingToPlan => 'Every task has a time';

  @override
  String get nothingToPlanBody =>
      'Tasks you add without a time will wait here.';

  @override
  String previewPlan(int n) {
    return 'Preview plan ($n)';
  }

  @override
  String get planDays => 'Days';

  @override
  String get orderBy => 'Order';

  @override
  String get orderMine => 'My order';

  @override
  String planRules(String max) {
    return 'Uses your study hours, skips busy times, keeps breaks, and stays within $max of study a day.';
  }

  @override
  String get changeHours => 'Change study hours';

  @override
  String due(String day) {
    return 'due $day';
  }

  @override
  String get studyHours => 'Study hours';

  @override
  String get studyHoursHint => 'Plans only use these hours.';

  @override
  String get dayOff => 'Day off';

  @override
  String get maxDaily => 'Daily study limit';

  @override
  String get busyTimes => 'Busy times';

  @override
  String get busyTimesHint =>
      'School, work or anything else that plans should avoid.';

  @override
  String get addCommitment => 'Add busy time';

  @override
  String get commitmentName => 'Name';

  @override
  String get pickADay => 'Choose at least one day';

  @override
  String get endAfterStart => 'The end must be after the start';

  @override
  String get breakTime => 'Break';

  @override
  String get focusTime => 'Focus';

  @override
  String get longBreak => 'Long break';

  @override
  String get rounds => 'Rounds';

  @override
  String get pomodoro => 'Pomodoro';

  @override
  String get mySchedule => 'My schedule';

  @override
  String get manual => 'Manual';

  @override
  String get scheduleModeHint =>
      'Runs today\'s tasks in order with their own durations and breaks.';

  @override
  String durationAndBreak(String d, String b) {
    return '$d, then $b break';
  }

  @override
  String get startFromHere => 'Start from here';

  @override
  String get start => 'Start';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get paused => 'Paused';

  @override
  String get restart => 'Restart';

  @override
  String get skip => 'Skip';

  @override
  String get skipBreak => 'Skip break';

  @override
  String get extendSession => '+5 min';

  @override
  String get extendBreak => '+5 min break';

  @override
  String get endSession => 'End';

  @override
  String get endTitle => 'End this session?';

  @override
  String get endBody => 'The time you\'ve done so far is saved.';

  @override
  String get readyWhenYouAre => 'Ready when you are';

  @override
  String endsAt(String time) {
    return 'Ends at $time';
  }

  @override
  String upNext(String name, String time) {
    return 'Next: $name, $time';
  }

  @override
  String get timerAllDone => 'All sessions finished';

  @override
  String get sessionSaved => 'Your study time was added to Progress.';

  @override
  String get newSession => 'New session';

  @override
  String get breakOver => 'Break is over';

  @override
  String get sessionOver => 'Session is over';

  @override
  String nowRunning(String name) {
    return 'Now: $name';
  }

  @override
  String tapToStart(String name) {
    return 'Tap to start: $name';
  }

  @override
  String minutesLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n minutes left',
      one: '1 minute left',
    );
    return '$_temp0';
  }

  @override
  String get fullScreen => 'Full screen';

  @override
  String get tapToLeave => 'Tap to leave full screen';

  @override
  String get timerSettings => 'Timer settings';

  @override
  String get shapeCircle => 'Circle';

  @override
  String get shapeVertical => 'Vertical';

  @override
  String get shapeHorizontal => 'Horizontal';

  @override
  String get focusColour => 'Focus colour';

  @override
  String get breakColour => 'Break colour';

  @override
  String get autoBreak => 'Start breaks automatically';

  @override
  String get autoNext => 'Start the next session automatically';

  @override
  String get autoNextHint => 'Study time counts even if you walk away';

  @override
  String get sound => 'Sound';

  @override
  String get vibration => 'Vibration';

  @override
  String get warnBefore => 'Warn before the end';

  @override
  String get appliesNext =>
      'Sound and automatic starts apply from the next session.';

  @override
  String get conflictTitle => 'This runs into your next task';

  @override
  String conflictBody(String name) {
    return 'The extra time reaches \"$name\". What should happen?';
  }

  @override
  String get conflictKeep => 'Keep the schedule as it is';

  @override
  String get conflictPush => 'Move the following tasks later';

  @override
  String get conflictSkipBreak => 'Skip the next break';

  @override
  String get conflictMoveNext => 'Move only the next task';

  @override
  String get tutorOffTitle => 'The tutor isn\'t available yet';

  @override
  String get tutorOffBody =>
      'It will explain lessons and answer questions once the AI service is connected.';

  @override
  String get addSubject => 'Add subject';

  @override
  String get subjectName => 'Subject name';

  @override
  String get icon => 'Icon';

  @override
  String get noSubjects => 'No subjects yet';

  @override
  String get noSubjectsBody =>
      'Add your subjects, then their lessons, and plan them on your schedule.';

  @override
  String get noLessons => 'No lessons yet';

  @override
  String get noLessonsBody => 'Add the lessons you need to study.';

  @override
  String lessonsDone(int done, int all) {
    return '$done of $all lessons done';
  }

  @override
  String get addLesson => 'Add lesson';

  @override
  String get lessonTitle => 'Lesson name';

  @override
  String get chapter => 'Chapter or unit';

  @override
  String get fromPage => 'From page';

  @override
  String get toPage => 'To page';

  @override
  String pages(String a, String b) {
    return 'Pages $a–$b';
  }

  @override
  String get badPages => 'Check the page numbers';

  @override
  String get planLesson => 'Add as task';

  @override
  String deleteSubjectTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteSubjectBody =>
      'Its lessons are deleted too. Your tasks and recorded study time stay.';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get myReminders => 'My reminders';

  @override
  String get noReminders => 'No reminders yet';

  @override
  String get reminderOver => 'Finished';

  @override
  String get remindMe => 'Remind me to';

  @override
  String get timePassed => 'This time has already passed';

  @override
  String monthlySkips(int day) {
    return 'Months without day $day are skipped.';
  }

  @override
  String get scheduleAlarms => 'Schedule alarms';

  @override
  String get alarmAtStart => 'When a task starts';

  @override
  String get alarmAtEnd => 'When a task\'s time is over';

  @override
  String get alarmAtBreakEnd => 'When a break is over';

  @override
  String get snoozeLength => 'Snooze for';

  @override
  String get studyTime => 'Study time';

  @override
  String get sameAsBefore => 'Same as the period before';

  @override
  String moreThanBefore(String time) {
    return '$time more than the period before';
  }

  @override
  String lessThanBefore(String time) {
    return '$time less than the period before';
  }

  @override
  String get noStatsYet =>
      'Finish a task or a focus session and it will show here.';

  @override
  String get tasks => 'Tasks';

  @override
  String get plannedAndDone => 'Scheduled tasks done';

  @override
  String ofTotal(int a, int b) {
    return '$a of $b';
  }

  @override
  String get sessionsCompleted => 'Completed';

  @override
  String get sessionsInterrupted => 'Ended early';

  @override
  String get averageSession => 'Average session';

  @override
  String get plannedTime => 'Planned time';

  @override
  String get actualTime => 'Actual time';

  @override
  String get bySubject => 'By subject';

  @override
  String get noSubject => 'No subject';

  @override
  String get languageAndTime => 'Language and time';

  @override
  String get language => 'Language';

  @override
  String get weekStarts => 'Week starts on';

  @override
  String get clock24 => '24-hour clock';

  @override
  String get appearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'Same as device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get colour => 'Colour';

  @override
  String get customColour => 'Custom colour';

  @override
  String get hue => 'Hue';

  @override
  String get saturation => 'Saturation';

  @override
  String get lightness => 'Lightness';

  @override
  String get font => 'Font';

  @override
  String get fontSystem => 'Device font';

  @override
  String get textSize => 'Text size';

  @override
  String get roundedCards => 'Rounded cards';

  @override
  String get compact => 'Compact layout';

  @override
  String get defaultDuration => 'New task duration';

  @override
  String get defaultBreak => 'New task break';

  @override
  String get myData => 'My data';

  @override
  String get myDataBody =>
      'Everything is stored on this device. It is only copied to the cloud if you sign in.';

  @override
  String get eraseDevice => 'Erase data on this device';

  @override
  String get eraseTitle => 'Erase everything on this device?';

  @override
  String get eraseBody =>
      'Tasks, subjects, study history and settings are removed from this device. This can\'t be undone.';

  @override
  String get erase => 'Erase';

  @override
  String get cloudOffTitle => 'Cloud backup isn\'t set up';

  @override
  String get cloudOffBody =>
      'This version of the app works on this device only. Everything else works normally.';

  @override
  String get accountWhy =>
      'Sign in to back up your data and use it on more than one device.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get badEmail => 'Enter a valid email';

  @override
  String get passwordShort => 'Use at least 8 characters';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get haveAccount => 'I already have an account';

  @override
  String get noAccount => 'Create a new account';

  @override
  String get confirmEmail => 'Open the link we emailed you, then sign in.';

  @override
  String get badLogin => 'Wrong email or password';

  @override
  String get emailTaken => 'This email already has an account';

  @override
  String get cloudFailed =>
      'That didn\'t work. Check your internet and try again.';

  @override
  String get signOut => 'Sign out';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncing => 'Syncing…';

  @override
  String get syncReady => 'Not synced yet';

  @override
  String syncedAt(String time) {
    return 'Synced at $time';
  }

  @override
  String get syncOffline =>
      'Offline. Changes will sync when you\'re connected.';

  @override
  String get syncFailed => 'Sync failed. Your data is safe on this device.';

  @override
  String get syncOtherAccount =>
      'This device holds another account\'s data, so nothing was synced. Sign in with that account, or erase this device\'s data first.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountBody =>
      'Your account and its cloud copy are deleted for good. Data on this device stays.';

  @override
  String get add => 'Add';

  @override
  String get addCard => 'Add card';

  @override
  String addChosen(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Add $n chosen',
      one: 'Add 1 chosen',
    );
    return '$_temp0';
  }

  @override
  String get addColumn => 'Add column';

  @override
  String get addExam => 'Add exam';

  @override
  String get addFiles => 'Upload document';

  @override
  String get addFirstBox => 'Add the first box';

  @override
  String get addItem => 'Add item';

  @override
  String get addNote => 'Add note';

  @override
  String get addOption => 'Add option';

  @override
  String get addQuestion => 'Add question';

  @override
  String get addRevision => 'Add revision';

  @override
  String get addRow => 'Add row';

  @override
  String get aiAnswers => 'AI answers';

  @override
  String get aiBadAnswer =>
      'The AI\'s answer was incomplete or could not be read. Please try again.';

  @override
  String get aiBusy => 'The AI service is busy. Wait a minute and try again.';

  @override
  String get aiDetail => 'Level of detail';

  @override
  String get aiLength => 'Answer length';

  @override
  String get aiLimit => 'You reached the AI limit for now. Try again later.';

  @override
  String get aiNoCredit =>
      'The AI account has no credit left. Whoever runs this app needs to add some.';

  @override
  String get aiNotSetUp =>
      'AI features are not connected in this version of the app. Everything else works without them.';

  @override
  String get aiOffTitle => 'AI is not available';

  @override
  String get aiOffline => 'You are offline. AI features need the internet.';

  @override
  String get aiReading => 'Reading…';

  @override
  String get aiRefused =>
      'The AI declined this request. Try wording it differently.';

  @override
  String get aiServer => 'The AI service had a problem. Please try again.';

  @override
  String get aiSignedOut =>
      'Sign in to use AI features. This keeps the AI access safe.';

  @override
  String get aiSpeak => 'Read answers aloud automatically';

  @override
  String get aiTerms => 'Subject terms';

  @override
  String get aiThinking => 'Thinking…';

  @override
  String get aiTone => 'Tone';

  @override
  String get aiTooLong =>
      'This is too much text for one request. Choose fewer pages.';

  @override
  String get aiVisual => 'Prefer visual explanations';

  @override
  String get aiVisualHint => 'More tables, lists and diagrams, less plain text';

  @override
  String get aiWriting => 'Writing…';

  @override
  String get alarmDeadline => 'Deadline is coming up';

  @override
  String get alarmExam => 'Exam is coming up';

  @override
  String get alarmHabit => 'Time for your habit';

  @override
  String get alarmRevision => 'Revision due today';

  @override
  String get all => 'All';

  @override
  String get allLessons => 'All lessons';

  @override
  String get answerLanguage => 'Answer language';

  @override
  String get askAi => 'Ask AI';

  @override
  String get askAnything => 'Ask anything about your studies';

  @override
  String get askAnythingBody =>
      'Choose documents under Context to get answers from your own material.';

  @override
  String get askTutor => 'Ask the tutor';

  @override
  String get assignmentsDone => 'Assignments finished';

  @override
  String get assistant => 'AI assistant';

  @override
  String get assistantHint => 'What should I arrange?';

  @override
  String get assistantIntro =>
      'Say what you need in your own words. You see every change before it is made.';

  @override
  String get assistantTry1 => 'Study biology chapter 3 for an hour tomorrow';

  @override
  String get assistantTry2 => 'Remind me to call the dentist on Sunday at 10';

  @override
  String get assistantTry3 => 'Add milk and bread to my shopping list';

  @override
  String get attach => 'Attach';

  @override
  String get attempts => 'Attempts';

  @override
  String get autoLayout => 'Arrange automatically';

  @override
  String get back => 'Back';

  @override
  String get back10 => 'Back 10 seconds';

  @override
  String get badChoice =>
      'Fill in at least two different options and mark the right one.';

  @override
  String get badQuestion => 'Write the question and its answer.';

  @override
  String get before => 'Before';

  @override
  String get bold => 'Bold';

  @override
  String get bothSides => 'Fill in both sides.';

  @override
  String get bulletList => 'Bulleted list';

  @override
  String get calendar => 'Calendar';

  @override
  String get calendarHint => 'Day, week and month views';

  @override
  String get calendarLook => 'Calendar';

  @override
  String get cantPlay => 'This file can\'t be played';

  @override
  String get cantPlayBody => 'Try opening it in another app.';

  @override
  String get cantShow => 'This file can\'t be shown';

  @override
  String get cantUndo => 'This can\'t be undone.';

  @override
  String get cardBack => 'Back';

  @override
  String cardCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cards',
      one: '1 card',
      zero: 'No cards',
    );
    return '$_temp0';
  }

  @override
  String get cardFlat => 'Flat';

  @override
  String get cardFront => 'Front';

  @override
  String get cardOutlined => 'Outlined';

  @override
  String get cardSoft => 'Soft shadow';

  @override
  String get cardStyle => 'Card style';

  @override
  String cardsDue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cards due',
      one: '1 card due',
    );
    return '$_temp0';
  }

  @override
  String get categoryColours => 'Category colours';

  @override
  String get chatContext => 'Context';

  @override
  String get chatContextHint => 'The tutor only sees what you choose here.';

  @override
  String get checkAiFound => 'Found by AI. Check it before adding.';

  @override
  String get checkAnswer => 'Check answer';

  @override
  String get clearDone => 'Remove ticked items';

  @override
  String get close => 'Close';

  @override
  String get collectionHint =>
      'Add documents to a collection from the document\'s menu.';

  @override
  String get collections => 'Collections';

  @override
  String get colorByCategory => 'Colour by category';

  @override
  String get colorByCategoryHint => 'Off: tasks take their subject\'s colour';

  @override
  String column(Object n) {
    return 'Column $n';
  }

  @override
  String get comparedWithBefore => 'Compared with the period before';

  @override
  String get confFair => 'Fairly well';

  @override
  String get confStrong => 'Very well';

  @override
  String get confWeak => 'Not well';

  @override
  String get connectedFrom => 'Connected from';

  @override
  String get continue_ => 'Continue';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copyingFiles => 'Adding files…';

  @override
  String get correct => 'Correct';

  @override
  String get create => 'Create';

  @override
  String days(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get definition => 'Definition';

  @override
  String get deleteChatBody => 'The whole conversation is deleted.';

  @override
  String get deleteExamBody =>
      'Its open revisions are deleted too. Finished ones stay in your reports.';

  @override
  String get deleteFileBody =>
      'The file and its text are deleted. Notes and materials made from it stay.';

  @override
  String get deleteFolderBody =>
      'The files inside are kept and move one level up.';

  @override
  String get deleteHabitBody => 'Its history is deleted too.';

  @override
  String get deleteListBody => 'Everything on the list is deleted.';

  @override
  String deleteNamed(Object name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteQuizBody => 'Its questions and results are deleted too.';

  @override
  String get details => 'Details';

  @override
  String doneOf(Object a, Object b) {
    return '$a of $b done';
  }

  @override
  String get download => 'Download';

  @override
  String get dueDay => 'Due';

  @override
  String get dueNow => 'Due now';

  @override
  String get emptyList => 'Nothing on this list yet';

  @override
  String get eveningRoutine => 'Evening routine';

  @override
  String get exam => 'Exam';

  @override
  String get examLessons => 'Lessons in this exam';

  @override
  String get examNoLessons =>
      'Choose the lessons this exam covers to see your readiness and make a plan.';

  @override
  String get exams => 'Exams';

  @override
  String get explainMistakes => 'Explain my mistakes';

  @override
  String get explanation => 'Explanation';

  @override
  String get exportFailed => 'The export did not work. Please try again.';

  @override
  String get exportImages => 'Export as images';

  @override
  String get exportPdf => 'Export as PDF';

  @override
  String get falseWord => 'False';

  @override
  String get file => 'File';

  @override
  String get fileDetails => 'File details';

  @override
  String get fileGone => 'This file is no longer here';

  @override
  String get fileTypes => 'PDF, images, Word, PowerPoint, audio, video, text';

  @override
  String get files => 'Files';

  @override
  String filesAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files added',
      one: '1 file added',
    );
    return '$_temp0';
  }

  @override
  String filesRefused(Object names) {
    return 'Not added (unknown type, empty or too large): $names';
  }

  @override
  String get findLessons => 'Find lessons';

  @override
  String get findTerms => 'Find definitions and formulas';

  @override
  String get finish => 'Finish';

  @override
  String get finishExam => 'Finish the exam?';

  @override
  String get firstView => 'Opens with';

  @override
  String get flashcard => 'Flashcard';

  @override
  String get flashcards => 'Flashcards';

  @override
  String get floatingOff =>
      'The floating window could not open. Allow picture-in-picture for this app in Android\'s settings.';

  @override
  String get floatingTimer => 'Floating timer';

  @override
  String get folderCollection => 'Collection';

  @override
  String get folderExam => 'Exam folder';

  @override
  String get folderGone => 'This folder is no longer here';

  @override
  String get folderPlain => 'Folder';

  @override
  String get folderRevision => 'Revision folder';

  @override
  String get forExam => 'For exam';

  @override
  String get formula => 'Formula';

  @override
  String get formulaHint => 'One formula per line, with what each symbol means';

  @override
  String get forward10 => 'Forward 10 seconds';

  @override
  String get fromGallery => 'From gallery';

  @override
  String get fromPhone => 'From this device';

  @override
  String get gradeAgain => 'Again';

  @override
  String get gradeEasy => 'Easy';

  @override
  String get gradeGood => 'Good';

  @override
  String get gradeHard => 'Hard';

  @override
  String get habit => 'Habit';

  @override
  String get habits => 'Habits';

  @override
  String get heading => 'Heading';

  @override
  String get heardNothing => 'Nothing was heard. Try again.';

  @override
  String get high => 'High';

  @override
  String get highlight => 'Highlight';

  @override
  String get hourHeight => 'Height of an hour';

  @override
  String get howMany => 'How many';

  @override
  String get howWell => 'How well do you know it now?';

  @override
  String get iWasRight => 'I was right';

  @override
  String get iWasWrong => 'I was wrong';

  @override
  String get iconSize => 'Icon size';

  @override
  String get image => 'Image';

  @override
  String inDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'in $n days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get incorrect => 'Incorrect';

  @override
  String get isDecision => 'This is a decision';

  @override
  String get itemGone => 'This is no longer here';

  @override
  String get langAuto => 'Same as my question';

  @override
  String get langEgyptian => 'Egyptian Arabic';

  @override
  String get langGulf => 'Gulf Arabic';

  @override
  String get langIraqi => 'Iraqi Arabic';

  @override
  String get langJordanian => 'Jordanian Arabic';

  @override
  String get langLevantine => 'Levantine Arabic';

  @override
  String get langMaghrebi => 'Maghrebi Arabic';

  @override
  String get langMixed => 'Arabic and English mixed';

  @override
  String get langMsa => 'Modern Standard Arabic';

  @override
  String get large => 'Large';

  @override
  String get later => 'Later';

  @override
  String get learningMaterial => 'Learning material';

  @override
  String lessonCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lessons',
      one: '1 lesson',
      zero: 'No lessons',
    );
    return '$_temp0';
  }

  @override
  String get lessons => 'Lessons';

  @override
  String lessonsAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lessons added',
      one: '1 lesson added',
    );
    return '$_temp0';
  }

  @override
  String get lifeOrganizer => 'Life organizer';

  @override
  String get lifeOrganizerHint => 'Habits, routines, shopping and other lists';

  @override
  String get linkText => 'Text on the line';

  @override
  String get listOther => 'Other';

  @override
  String get listProject => 'Project';

  @override
  String get listShopping => 'Shopping';

  @override
  String get lists => 'Lists';

  @override
  String get low => 'Low';

  @override
  String get madeByAi => 'Made by AI';

  @override
  String get makeFrom => 'Make from';

  @override
  String get makeMaterial => 'Make study material';

  @override
  String get makeMore => 'Make more from this';

  @override
  String get makeMyself => 'Make it myself';

  @override
  String get makeQuestions => 'Make questions';

  @override
  String get makeWhat => 'What to make';

  @override
  String get makeWithAi => 'Make with AI';

  @override
  String get mapHint => 'Tap a box to edit it, drag to move it, pinch to zoom.';

  @override
  String get markOpen => 'Mark your answers';

  @override
  String get markRight => 'Mark as the right answer';

  @override
  String get medium => 'Medium';

  @override
  String get micFailed => 'Speech recognition did not work. Try again.';

  @override
  String get micOff =>
      'Voice input is off. Allow the microphone for this app in Android\'s settings.';

  @override
  String get mockExam => 'Mock exam';

  @override
  String get mockHint => 'Answers are shown only at the end';

  @override
  String get morningRoutine => 'Morning routine';

  @override
  String get moveTo => 'Move to';

  @override
  String get myText => 'My own text';

  @override
  String get newChat => 'New chat';

  @override
  String get newCollection => 'New collection';

  @override
  String get newFolder => 'New folder';

  @override
  String get newList => 'New list';

  @override
  String get newPlan => 'New plan';

  @override
  String get noAnswer => 'No answer';

  @override
  String get noAppToOpen => 'No app on this device can open this file.';

  @override
  String get noCards => 'No cards yet';

  @override
  String get noCardsBody => 'Write your own or make them from a document.';

  @override
  String get noChats => 'No chats yet';

  @override
  String get noChatsBody =>
      'Ask a question, or attach a document and ask about it.';

  @override
  String get noExams => 'No exams coming up';

  @override
  String get noFiles => 'No files yet';

  @override
  String get noFilesBody =>
      'Add documents, photos or recordings. They stay on this device and can be searched.';

  @override
  String get noHabits => 'No habits yet';

  @override
  String get noLists => 'No lists yet';

  @override
  String get noNotes => 'No notes yet';

  @override
  String get noNotesBody => 'Write notes, definitions and formulas here.';

  @override
  String get noQuestions => 'No questions yet';

  @override
  String get noQuestionsBody =>
      'Add your own questions, or make them from a document.';

  @override
  String get noQuizzes => 'No quizzes yet';

  @override
  String get noResults => 'Nothing found';

  @override
  String get noResultsBody => 'Try fewer or different words.';

  @override
  String get noRevisions => 'No revisions planned';

  @override
  String get noRoutine => 'Nothing in this routine yet';

  @override
  String get noTextBody => 'No text was found on this page.';

  @override
  String get noVoice =>
      'This device has no voice for this language. Install one in Android\'s text-to-speech settings.';

  @override
  String get noWeak => 'No weak topics found';

  @override
  String get notAnswered => 'Not answered';

  @override
  String get notOnPhone => 'This file is not on this device';

  @override
  String get notOnPhoneCloud =>
      'It was added on another device. Download it to open it.';

  @override
  String get notOnPhoneLost =>
      'It was not uploaded yet from the device where it was added.';

  @override
  String get notToday => 'Not today';

  @override
  String get note => 'Note';

  @override
  String get noteGone => 'This note is no longer here';

  @override
  String get noteText => 'Text';

  @override
  String get nothingDue => 'Nothing due right now';

  @override
  String get nothingHere => 'Nothing here yet';

  @override
  String get nothingMade => 'Nothing made from this yet';

  @override
  String get nothingToRead => 'There is no text to work with here.';

  @override
  String get numberNeeded => 'Enter a number.';

  @override
  String get openHint =>
      'Open this file in another app to see its original layout.';

  @override
  String get openMaterial => 'Open material';

  @override
  String get openSchedule => 'Open schedule';

  @override
  String get openSource => 'Open source';

  @override
  String get openWith => 'Open with another app';

  @override
  String optionN(Object n) {
    return 'Option $n';
  }

  @override
  String get options => 'Options';

  @override
  String get original => 'Original';

  @override
  String pageCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String pageN(Object n) {
    return 'Page $n';
  }

  @override
  String get pagesRevised => 'Pages revised';

  @override
  String get pagesStudied => 'Pages studied';

  @override
  String passCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Revised $n times',
      one: 'Revised once',
      zero: 'Not revised yet',
    );
    return '$_temp0';
  }

  @override
  String passN(Object n) {
    return 'Round $n';
  }

  @override
  String get passes => 'Rounds of revision';

  @override
  String get past => 'Past';

  @override
  String get pastExams => 'Past exams';

  @override
  String get personalNote => 'Personal note';

  @override
  String get personalise => 'Personalization';

  @override
  String get personaliseHint =>
      'Colours, fonts, cards, calendar and AI answers';

  @override
  String get pickDays => 'Choose at least one day.';

  @override
  String get pickFailed => 'The files could not be opened.';

  @override
  String get pickFile => 'Choose a file.';

  @override
  String get pickKinds => 'Choose at least one type of question.';

  @override
  String get pickLesson => 'Choose a lesson.';

  @override
  String get pickSubjectFirst => 'Choose a subject first.';

  @override
  String get place => 'Place';

  @override
  String get plannerPicks => 'The planner finds a time';

  @override
  String get play => 'Play';

  @override
  String get postpone => 'Postpone';

  @override
  String get practice => 'Practice';

  @override
  String get prepPlan => 'Preparation plan';

  @override
  String get prepPlanBody =>
      'Spreads the lessons over the days before the exam.';

  @override
  String get putInSchedule => 'Put in my schedule';

  @override
  String get qkCalculation => 'Calculation';

  @override
  String get qkChoice => 'Multiple choice';

  @override
  String get qkExam => 'Exam-style';

  @override
  String get qkShort => 'Short answer';

  @override
  String get qkTrueFalse => 'True or false';

  @override
  String get quantity => 'Quantity';

  @override
  String get question => 'Question';

  @override
  String questionCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n questions',
      one: '1 question',
      zero: 'No questions',
    );
    return '$_temp0';
  }

  @override
  String get questions => 'Questions';

  @override
  String get quizzes => 'Quizzes';

  @override
  String get readAgain => 'Read again';

  @override
  String get readAloud => 'Read aloud';

  @override
  String get readFailed => 'Could not be read';

  @override
  String get readFromImage =>
      'Text read from an image. It may contain mistakes.';

  @override
  String get readNone => 'No text found';

  @override
  String readPageWithAi(Object n) {
    return 'Page $n is sent to the AI service and its text on this device is replaced.';
  }

  @override
  String get readPartly => 'Some pages have no text';

  @override
  String get readWaiting => 'Waiting to be read';

  @override
  String get readWithAi => 'Read with AI';

  @override
  String get readiness => 'Readiness';

  @override
  String get readinessHint =>
      'From lessons studied, rounds revised and quiz results';

  @override
  String readingFile(Object n) {
    return 'Reading… $n%';
  }

  @override
  String get remindAt => 'Time of these reminders';

  @override
  String get reminder => 'Reminder';

  @override
  String get removeColumn => 'Remove column';

  @override
  String get removeRow => 'Remove row';

  @override
  String get rename => 'Rename';

  @override
  String get replacePlan =>
      'This replaces the revisions of this exam that are still open.';

  @override
  String get result => 'Result';

  @override
  String get resultsShare => 'Quiz results';

  @override
  String get reviewAll => 'Review all';

  @override
  String get reviewCards => 'Review cards';

  @override
  String get reviewDone => 'Review finished';

  @override
  String reviewDoneBody(Object n, Object m) {
    return 'Cards reviewed: $n. To see again: $m.';
  }

  @override
  String reviewDue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Review $n due cards',
      one: 'Review 1 due card',
    );
    return '$_temp0';
  }

  @override
  String reviseTitle(Object name) {
    return 'Revise $name';
  }

  @override
  String get revisedShare => 'Lessons revised';

  @override
  String get revisionCenter => 'Revision center';

  @override
  String get revisionCenterHint =>
      'Exams, revisions, weak topics, cards and quizzes';

  @override
  String get revisionHint => 'Finishing a revision offers the next one.';

  @override
  String get revisions => 'Revisions';

  @override
  String get revisionsDone => 'Revisions finished';

  @override
  String get rightAnswer => 'Right answer';

  @override
  String get saveAndNext => 'Save and add another';

  @override
  String get saveAsNote => 'Save as note';

  @override
  String get savedIt => 'Saved';

  @override
  String scoreOf(Object a, Object b) {
    return '$a of $b right';
  }

  @override
  String get search => 'Search';

  @override
  String get searchBody =>
      'Finds files, their text, lessons, notes, definitions, formulas and cards.';

  @override
  String get searchChats => 'Search chats';

  @override
  String get searchHint => 'Search everything';

  @override
  String get seeResult => 'See result';

  @override
  String get send => 'Send';

  @override
  String get sessionLength => 'Length of a session';

  @override
  String get share => 'Share';

  @override
  String get shareReport => 'Share report';

  @override
  String get showAnswer => 'Show answer';

  @override
  String get skChapter => 'Chapter summary';

  @override
  String get skChart => 'Comparison chart';

  @override
  String get skConceptMap => 'Concept map';

  @override
  String get skDefinitions => 'Definitions';

  @override
  String get skDetailed => 'Detailed summary';

  @override
  String get skDiagram => 'Diagram';

  @override
  String get skExam => 'Exam summary';

  @override
  String get skFlowchart => 'Flowchart';

  @override
  String get skFormulas => 'Formula sheet';

  @override
  String get skIllustrated => 'Illustrated explanation';

  @override
  String get skInfographic => 'Infographic';

  @override
  String get skMindMap => 'Mind map';

  @override
  String get skPages => 'Page by page';

  @override
  String get skQa => 'Questions and answers';

  @override
  String get skShort => 'Short summary';

  @override
  String get skTable => 'Comparison table';

  @override
  String get skTimeline => 'Timeline';

  @override
  String get small => 'Small';

  @override
  String get speak => 'Speak';

  @override
  String get stop => 'Stop';

  @override
  String get stopListening => 'Stop listening';

  @override
  String get studiedShare => 'Lessons studied';

  @override
  String get studio => 'Study studio';

  @override
  String get studioEmpty => 'Nothing made yet';

  @override
  String get studioEmptyBody =>
      'Make summaries, maps, cards and questions yourself or from your files.';

  @override
  String get studyReminders => 'Study reminders';

  @override
  String get studyRemindersHint => 'Exams, deadlines and revisions';

  @override
  String get studyReport => 'Study report';

  @override
  String get studyTab => 'Study';

  @override
  String get styleBrief => 'Short';

  @override
  String get styleDetailed => 'Detailed';

  @override
  String get styleExam => 'Exam-focused';

  @override
  String get styleExamples => 'With examples';

  @override
  String get styleSimple => 'Simple';

  @override
  String get styleSocratic => 'Guides with questions';

  @override
  String get styleSteps => 'Step by step';

  @override
  String get styleVisual => 'Visual';

  @override
  String get subjectColours => 'Subject colours';

  @override
  String get subjectProgress => 'Lessons finished by subject';

  @override
  String get subjects => 'Subjects';

  @override
  String get summaries => 'Summaries';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get teachingStyle => 'Teaching style';

  @override
  String get term => 'Term';

  @override
  String get termsBoth => 'Both';

  @override
  String get termsEnglish => 'English';

  @override
  String get termsTranslated => 'Translated';

  @override
  String get textTab => 'Text';

  @override
  String get timeLimit => 'Time limit';

  @override
  String get timeUp => 'Time is up';

  @override
  String get titleOptional => 'Title (optional)';

  @override
  String get toneEncouraging => 'Encouraging';

  @override
  String get toneFormal => 'Formal';

  @override
  String get toneFriendly => 'Friendly';

  @override
  String get topLevel => 'Top level';

  @override
  String get transcribe => 'Write out the speech';

  @override
  String get translate => 'Translate';

  @override
  String get translateTo => 'Translate to';

  @override
  String get trueWord => 'True';

  @override
  String get tryAgain => 'Try again';

  @override
  String get typeQuestion => 'Type a question';

  @override
  String unanswered(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n questions are unanswered.',
      one: '1 question is unanswered.',
    );
    return '$_temp0';
  }

  @override
  String get useMyNotes => 'Use my notes';

  @override
  String get useMyNotesHint => 'Passages that fit your question are sent along';

  @override
  String get value => 'Value';

  @override
  String get visuals => 'Visuals';

  @override
  String get voiceLanguage => 'Speech language';

  @override
  String get weak => 'Weak';

  @override
  String get weakTopics => 'Weak topics';

  @override
  String get wereYouRight => 'Were you right?';

  @override
  String get wish => 'Anything special? (optional)';

  @override
  String get yourAnswer => 'Your answer';

  @override
  String get lessonsFinished => 'Lessons finished';

  @override
  String get suggestTasks => 'Suggest study tasks';

  @override
  String get suggestTasksRequest => 'Suggest study tasks for this document';

  @override
  String get aiNotAllowed => 'AI is not switched on for this account';

  @override
  String get emptyCell => 'Empty cell';

  @override
  String get importSchedule => 'Import my schedule';

  @override
  String get importScheduleHint => 'Use the timetable you already have';

  @override
  String get importIntro =>
      'Bring in the timetable you already have. You check everything before it is added.';

  @override
  String get importChooseFile => 'Choose a file';

  @override
  String get importFileHint =>
      'Excel, CSV or calendar files are read on this device. PDF, Word and pictures are read by AI.';

  @override
  String get importPhotoHint =>
      'A photo or screenshot of the timetable is sent to the AI. Hide names or ID numbers first if you don\'t want to share them.';

  @override
  String get importReading => 'Reading your schedule…';

  @override
  String get importNothing => 'No classes found';

  @override
  String get importNothingBody =>
      'The app could not recognise a timetable in this file.';

  @override
  String get importOldExcel =>
      'This is an old Excel file (.xls). Open it in Excel or Google Sheets, save it as .xlsx and choose it again.';

  @override
  String get importTooBig => 'This file is larger than 10 MB.';

  @override
  String get importUnreadable =>
      'This file can\'t be read. Use Excel (.xlsx), CSV, a calendar file (.ics), PDF, Word (.docx) or a picture (JPG, PNG).';

  @override
  String importFound(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entries found',
      one: '1 entry found',
    );
    return '$_temp0';
  }

  @override
  String importPast(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entries are over and were left out.',
      one: '1 entry is over and was left out.',
    );
    return '$_temp0';
  }

  @override
  String get importCheck =>
      'Tap an entry to correct it. Untick what you don\'t want.';

  @override
  String get importSlots =>
      'Some entries have no time. Set the time of one, and all others from the same row get it too.';

  @override
  String importSlotFilled(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'The time was also set for $n more entries.',
      one: 'The time was also set for 1 more entry.',
    );
    return '$_temp0';
  }

  @override
  String get importColumns => 'Choose columns';

  @override
  String get importColumnsHint =>
      'For a sheet with one class per row. Say what each column holds.';

  @override
  String get importReadAi => 'Read with AI';

  @override
  String get importOther => 'Choose something else';

  @override
  String get importApply => 'Read again';

  @override
  String importAddN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Add $n entries',
      one: 'Add 1 entry',
      zero: 'Add',
    );
    return '$_temp0';
  }

  @override
  String importAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entries added to your schedule',
      one: '1 entry added to your schedule',
    );
    return '$_temp0';
  }

  @override
  String importLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n entries still need to be completed. Untick them to leave them out.',
      one: '1 entry still needs to be completed. Untick it to leave it out.',
    );
    return '$_temp0';
  }

  @override
  String get importKnown => 'Already in your schedule';

  @override
  String get importGuessedEnd => 'The file gives no end time. Check it.';

  @override
  String get importEveryOther =>
      'Every two weeks in the file. The app repeats it every week.';

  @override
  String get importNoDay => 'Choose the day';

  @override
  String get importNoTime => 'Set the time';

  @override
  String get weeklyClass => 'Weekly class';

  @override
  String get oneTimeTask => 'One-time task';

  @override
  String get wholeDay => 'No fixed time';

  @override
  String get clearTime => 'Remove the time';

  @override
  String get endTime => 'End';

  @override
  String get classAlarm => 'Remind me before classes and busy times';

  @override
  String get classLead => 'Minutes before';

  @override
  String get room => 'Room';

  @override
  String get entryEdit => 'Edit entry';

  @override
  String get importSaveFailed =>
      'The entries could not be saved. Nothing was added.';

  @override
  String get handoffTitle => 'Ask ChatGPT';

  @override
  String get handoffStep1 =>
      '1. Send the request to ChatGPT. Everything it needs is already written, including the text from your files.';

  @override
  String handoffPicture(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n pictures go with it. If only the pictures arrive, paste the request next to them.',
      one:
          'A picture goes with it. If only the picture arrives, paste the request next to it.',
    );
    return '$_temp0';
  }

  @override
  String get handoffLong =>
      'This is a long text and ChatGPT may skip parts of it. Fewer pages at a time give better answers.';

  @override
  String get handoffSend => 'Send to ChatGPT';

  @override
  String get handoffCopy => 'Copy request';

  @override
  String get handoffCopied =>
      'The request is copied. You can also paste it into ChatGPT yourself.';

  @override
  String get handoffStep2 =>
      '2. When ChatGPT has finished, tap Copy under its answer, come back here and paste it.';

  @override
  String get handoffPaste => 'Paste answer';

  @override
  String get handoffPreparing => 'One moment…';

  @override
  String get handoffEmpty =>
      'Nothing is copied yet. Copy ChatGPT\'s answer first.';

  @override
  String get handoffStillRequest =>
      'That is still the request. Copy ChatGPT\'s answer, then paste it here.';

  @override
  String get handoffCutOff =>
      'The end of the answer is missing. Ask ChatGPT to send the whole answer again, then copy all of it.';

  @override
  String get handoffUnreadable =>
      'This doesn\'t look like the answer to this request. Copy ChatGPT\'s whole answer, or ask it to follow the form in the request.';

  @override
  String get handoffCantShare =>
      'Sharing didn\'t work. Copy the request and paste it into ChatGPT yourself.';

  @override
  String get handoffCancelled => 'Closed without an answer.';

  @override
  String get micNone =>
      'This device has no speech recognition. Use the microphone on your keyboard instead.';

  @override
  String get handoffWebsite => 'Open the ChatGPT website';

  @override
  String get handoffWebsiteHint =>
      'No ChatGPT app? The request is copied when the website opens, so just paste it there.';

  @override
  String get handoffWebsitePictures =>
      'No ChatGPT app? The request is copied when the website opens. The pictures have to be added there by hand.';

  @override
  String get handoffNoBrowser =>
      'No browser could be opened. The request is copied: paste it into ChatGPT yourself.';

  @override
  String get huaweiTitle => 'Let alarms ring on Huawei';

  @override
  String get huaweiBody =>
      'Huawei may close this app in the background and stop its alarms. In Settings, search for \"App launch\", find this app, turn off automatic management and leave all three switches on.';

  @override
  String get huaweiDone => 'I\'ve done this';

  @override
  String get huaweiCantOpen =>
      'Settings could not be opened. Open them yourself.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get importOverHint =>
      'Study times that have passed are not ticked. Tick any that still have to be done.';

  @override
  String get updateTitle => 'Update available';

  @override
  String updateBody(Object version, Object size) {
    return 'Version $version is ready ($size MB). Your schedule and files stay on this device.';
  }

  @override
  String get updateNow => 'Update';

  @override
  String updateDownloading(Object percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateOpened =>
      'Finish in the Android window. If it asks, allow installs from this app, then try again.';

  @override
  String get updateFailed =>
      'The update couldn\'t be downloaded or opened. Check the internet and try again.';
}
