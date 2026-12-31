// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'دراستي وحياتي';

  @override
  String get home => 'الرئيسية';

  @override
  String get schedule => 'الجدول';

  @override
  String get tutor => 'المعلّم الذكي';

  @override
  String get library => 'المكتبة';

  @override
  String get progress => 'تقدّمي';

  @override
  String get more => 'المزيد';

  @override
  String get settings => 'الإعدادات';

  @override
  String get account => 'الحساب';

  @override
  String get reminders => 'التذكيرات';

  @override
  String get focusTimer => 'مؤقّت التركيز';

  @override
  String get makePlan => 'رتّب مهامي';

  @override
  String get commitments => 'ساعات الدراسة والانشغالات';

  @override
  String get focusTimerHint => 'بومودورو أو حسب جدولك أو أي مدة تختارها';

  @override
  String get remindersHint => 'تنبيهات لمرة واحدة أو متكررة';

  @override
  String get commitmentsHint => 'متى تقدر تدرس ومتى تكون مشغولًا';

  @override
  String get makePlanHint => 'توزيع المهام على أوقات مناسبة تلقائيًا';

  @override
  String get settingsHint => 'اللغة والألوان والخطوط وغيرها';

  @override
  String get accountHint => 'نسخ احتياطي ومزامنة بين أجهزتك';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get apply => 'تطبيق';

  @override
  String get allow => 'سماح';

  @override
  String get undo => 'تراجع';

  @override
  String get clear => 'مسح';

  @override
  String get discard => 'تجاهل';

  @override
  String get none => 'لا شيء';

  @override
  String get off => 'متوقف';

  @override
  String get today => 'اليوم';

  @override
  String get now => 'الآن';

  @override
  String get next => 'التالي';

  @override
  String get previous => 'السابق';

  @override
  String get from => 'من';

  @override
  String get to => 'إلى';

  @override
  String get less => 'أقل';

  @override
  String get more_ => 'المزيد';

  @override
  String get listComma => '، ';

  @override
  String get day => 'يوم';

  @override
  String get week => 'أسبوع';

  @override
  String get month => 'شهر';

  @override
  String get checklist => 'قائمة';

  @override
  String get loadFailed => 'تعذّر تحميل المحتوى';

  @override
  String get loadFailedBody =>
      'أغلق التطبيق وافتحه من جديد. بياناتك ما زالت محفوظة على الجهاز.';

  @override
  String minutesShort(int m) {
    return '$m د';
  }

  @override
  String hoursShort(int h) {
    return '$h س';
  }

  @override
  String hoursMinutes(int h, int m) {
    return '$h س $m د';
  }

  @override
  String get goodMorning => 'صباح الخير';

  @override
  String get goodAfternoon => 'مساء الخير';

  @override
  String get goodEvening => 'مساء الخير';

  @override
  String get nothingToday => 'لا توجد مهام مجدولة اليوم';

  @override
  String doneAndLeft(int done, int left) {
    return 'أُنجز $done، وبقي $left';
  }

  @override
  String get customiseHome => 'تخصيص الرئيسية';

  @override
  String get quickActions => 'إجراءات سريعة';

  @override
  String get nowAndNext => 'الآن وبعده';

  @override
  String get nothingNext => 'لا شيء قادم';

  @override
  String until(String time) {
    return 'حتى $time';
  }

  @override
  String startsIn(String time) {
    return 'يبدأ بعد $time';
  }

  @override
  String get todaySchedule => 'جدول اليوم';

  @override
  String get statistics => 'أرقام اليوم';

  @override
  String get studiedToday => 'دراسة اليوم';

  @override
  String get focusSessions => 'جلسات التركيز';

  @override
  String get tasksFinished => 'مهام منجزة';

  @override
  String get deadlines => 'المواعيد النهائية';

  @override
  String get noDeadlines => 'لا توجد مواعيد نهائية';

  @override
  String get overdue => 'فات موعده';

  @override
  String get nextAlarm => 'التنبيه القادم';

  @override
  String get noAlarms => 'لا توجد تنبيهات';

  @override
  String startMinutes(int m) {
    return 'ابدأ $m د';
  }

  @override
  String get notifyOffTitle => 'الإشعارات متوقفة';

  @override
  String get notifyOffBody =>
      'بدونها لن تصلك التنبيهات ولا المؤقّت عندما يكون التطبيق مغلقًا.';

  @override
  String get exactOffTitle => 'قد تتأخر التنبيهات';

  @override
  String get exactOffBody =>
      'يحتاج أندرويد إذنك حتى يرنّ التنبيه في الدقيقة المحددة.';

  @override
  String get catFirstStudy => 'دراسة أولى';

  @override
  String get catLecture => 'محاضرة';

  @override
  String get catQuestions => 'حل أسئلة';

  @override
  String get catPersonalStudy => 'دراسة ذاتية';

  @override
  String get catRevision => 'مراجعة';

  @override
  String get catExamPractice => 'تدريب على الامتحان';

  @override
  String get catAssignment => 'واجب';

  @override
  String get catPersonal => 'شخصي';

  @override
  String get catAppointment => 'موعد';

  @override
  String get catHousehold => 'أعمال البيت';

  @override
  String get recOnce => 'مرة واحدة';

  @override
  String get recHourly => 'كل ساعة';

  @override
  String get recDaily => 'يوميًا';

  @override
  String get recWeekly => 'أسبوعيًا';

  @override
  String get recMonthly => 'شهريًا';

  @override
  String get addTask => 'إضافة مهمة';

  @override
  String get newTask => 'مهمة جديدة';

  @override
  String get editTask => 'تعديل المهمة';

  @override
  String get title => 'العنوان';

  @override
  String get titleNeeded => 'اكتب اسمًا';

  @override
  String get kind => 'النوع';

  @override
  String get subject => 'المادة';

  @override
  String get lesson => 'الدرس';

  @override
  String get duration => 'المدة';

  @override
  String get breakAfter => 'استراحة بعدها';

  @override
  String get startTime => 'وقت البدء';

  @override
  String get notScheduled => 'بدون وقت';

  @override
  String get findSlot => 'ابحث عن وقت فارغ';

  @override
  String get locked => 'مثبّتة';

  @override
  String get lockedHint => 'لن تتحرك هذه المهمة عند الترتيب أو إعادة الجدولة';

  @override
  String get deadline => 'الموعد النهائي';

  @override
  String get priority => 'الأولوية';

  @override
  String get priorityLow => 'منخفضة';

  @override
  String get priorityNormal => 'عادية';

  @override
  String get priorityHigh => 'عالية';

  @override
  String get steps => 'الخطوات';

  @override
  String get addStep => 'إضافة خطوة';

  @override
  String get notes => 'الملاحظات';

  @override
  String get taskDeleted => 'حُذفت المهمة';

  @override
  String get taskGone => 'هذه المهمة لم تعد موجودة';

  @override
  String get discardTitle => 'تجاهل التغييرات؟';

  @override
  String get discardBody => 'لن يُحفظ ما غيّرته في هذه الصفحة.';

  @override
  String get startTask => 'ابدأ';

  @override
  String get markDone => 'تم';

  @override
  String get snooze => 'غفوة';

  @override
  String get alarmStart => 'حان وقت البدء';

  @override
  String get alarmEnd => 'انتهى الوقت المخطط';

  @override
  String get reschedule => 'إعادة جدولة';

  @override
  String get rescheduleMissed => 'المهام الفائتة';

  @override
  String get rescheduleDay => 'باقي هذا اليوم';

  @override
  String get rescheduleWeek => 'باقي هذا الأسبوع';

  @override
  String get dayIsOver => 'هذه الأيام انتهت';

  @override
  String get emptyDay => 'لا شيء في هذا اليوم';

  @override
  String get emptyDayBody => 'أضف مهمة، أو رتّب المهام التي بلا وقت.';

  @override
  String get free => 'فارغ';

  @override
  String overloaded(String time) {
    return '$time، فوق حدّك اليومي';
  }

  @override
  String taskCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n مهمة',
      many: '$n مهمة',
      few: '$n مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا مهام',
    );
    return '$_temp0';
  }

  @override
  String get monthHint =>
      'كلما زاد لون اليوم زادت الدراسة المخططة فيه. العلم يعني موعدًا نهائيًا.';

  @override
  String get noTasks => 'لا توجد مهام بعد';

  @override
  String get noTasksBody => 'اضغط + لإضافة أول مهمة.';

  @override
  String get reviewChanges => 'راجع التغييرات';

  @override
  String get reviewChangesHint => 'لن يتغير شيء قبل أن تضغط تطبيق.';

  @override
  String get nothingToChange => 'لا يوجد ما يتغير';

  @override
  String get whyTooLong => 'أطول من أي وقت فارغ ضمن ساعات دراستك';

  @override
  String get whyNoRoom => 'لا يوجد متسع في هذه الأيام';

  @override
  String issueOverlap(String a, String b) {
    return '«$a» تتعارض مع «$b»';
  }

  @override
  String issueDuration(String a) {
    return 'مدة «$a» غير صحيحة';
  }

  @override
  String issueHours(String a) {
    return '«$a» خارج ساعات دراستك';
  }

  @override
  String issueDeadline(String a) {
    return '«$a» تنتهي بعد موعدها النهائي';
  }

  @override
  String issueCommitment(String a, String b) {
    return '«$a» تقع أثناء «$b»';
  }

  @override
  String issueOverload(String day) {
    return '$day: الدراسة فوق حدّك اليومي';
  }

  @override
  String get nothingToPlan => 'كل المهام لها وقت';

  @override
  String get nothingToPlanBody => 'المهام التي تضيفها بلا وقت ستظهر هنا.';

  @override
  String previewPlan(int n) {
    return 'معاينة الخطة ($n)';
  }

  @override
  String get planDays => 'الأيام';

  @override
  String get orderBy => 'الترتيب';

  @override
  String get orderMine => 'ترتيبي';

  @override
  String planRules(String max) {
    return 'يلتزم بساعات دراستك ويتجنب انشغالاتك ويحافظ على الاستراحات ولا يتجاوز $max دراسة في اليوم.';
  }

  @override
  String get changeHours => 'تغيير ساعات الدراسة';

  @override
  String due(String day) {
    return 'موعدها $day';
  }

  @override
  String get studyHours => 'ساعات الدراسة';

  @override
  String get studyHoursHint => 'الخطة تستخدم هذه الساعات فقط.';

  @override
  String get dayOff => 'يوم راحة';

  @override
  String get maxDaily => 'حد الدراسة اليومي';

  @override
  String get busyTimes => 'أوقات الانشغال';

  @override
  String get busyTimesHint => 'المدرسة أو العمل أو أي شيء يجب أن تتجنبه الخطة.';

  @override
  String get addCommitment => 'إضافة انشغال';

  @override
  String get commitmentName => 'الاسم';

  @override
  String get pickADay => 'اختر يومًا واحدًا على الأقل';

  @override
  String get endAfterStart => 'يجب أن تكون النهاية بعد البداية';

  @override
  String get breakTime => 'استراحة';

  @override
  String get focusTime => 'تركيز';

  @override
  String get longBreak => 'استراحة طويلة';

  @override
  String get rounds => 'الجولات';

  @override
  String get pomodoro => 'بومودورو';

  @override
  String get mySchedule => 'جدولي';

  @override
  String get manual => 'يدوي';

  @override
  String get scheduleModeHint =>
      'يشغّل مهام اليوم بالترتيب حسب مدة كل مهمة واستراحتها.';

  @override
  String durationAndBreak(String d, String b) {
    return '$d، ثم استراحة $b';
  }

  @override
  String get startFromHere => 'ابدأ من هنا';

  @override
  String get start => 'ابدأ';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get resume => 'متابعة';

  @override
  String get paused => 'متوقف مؤقتًا';

  @override
  String get restart => 'إعادة';

  @override
  String get skip => 'تخطّي';

  @override
  String get skipBreak => 'تخطّي الاستراحة';

  @override
  String get extendSession => '+5 د';

  @override
  String get extendBreak => '+5 د استراحة';

  @override
  String get endSession => 'إنهاء';

  @override
  String get endTitle => 'إنهاء هذه الجلسة؟';

  @override
  String get endBody => 'الوقت الذي أنجزته حتى الآن محفوظ.';

  @override
  String get readyWhenYouAre => 'جاهز متى أردت';

  @override
  String endsAt(String time) {
    return 'ينتهي الساعة $time';
  }

  @override
  String upNext(String name, String time) {
    return 'التالي: $name، $time';
  }

  @override
  String get timerAllDone => 'انتهت كل الجلسات';

  @override
  String get sessionSaved => 'أُضيف وقت دراستك إلى صفحة تقدّمي.';

  @override
  String get newSession => 'جلسة جديدة';

  @override
  String get breakOver => 'انتهت الاستراحة';

  @override
  String get sessionOver => 'انتهت الجلسة';

  @override
  String nowRunning(String name) {
    return 'الآن: $name';
  }

  @override
  String tapToStart(String name) {
    return 'اضغط للبدء: $name';
  }

  @override
  String minutesLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'بقيت $n دقيقة',
      many: 'بقيت $n دقيقة',
      few: 'بقيت $n دقائق',
      two: 'بقيت دقيقتان',
      one: 'بقيت دقيقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get fullScreen => 'ملء الشاشة';

  @override
  String get tapToLeave => 'اضغط للخروج من ملء الشاشة';

  @override
  String get timerSettings => 'إعدادات المؤقّت';

  @override
  String get shapeCircle => 'دائري';

  @override
  String get shapeVertical => 'عمودي';

  @override
  String get shapeHorizontal => 'أفقي';

  @override
  String get focusColour => 'لون التركيز';

  @override
  String get breakColour => 'لون الاستراحة';

  @override
  String get autoBreak => 'ابدأ الاستراحة تلقائيًا';

  @override
  String get autoNext => 'ابدأ الجلسة التالية تلقائيًا';

  @override
  String get autoNextHint => 'يُحسب وقت الدراسة حتى لو ابتعدت عن الجهاز';

  @override
  String get sound => 'الصوت';

  @override
  String get vibration => 'الاهتزاز';

  @override
  String get warnBefore => 'تنبيه قبل النهاية';

  @override
  String get appliesNext =>
      'إعدادات الصوت والبدء التلقائي تسري من الجلسة التالية.';

  @override
  String get conflictTitle => 'هذا يتعارض مع مهمتك التالية';

  @override
  String conflictBody(String name) {
    return 'الوقت الإضافي يصل إلى «$name». ماذا تريد أن يحدث؟';
  }

  @override
  String get conflictKeep => 'إبقاء الجدول كما هو';

  @override
  String get conflictPush => 'تأخير المهام التالية';

  @override
  String get conflictSkipBreak => 'إلغاء الاستراحة القادمة';

  @override
  String get conflictMoveNext => 'نقل المهمة التالية فقط';

  @override
  String get tutorOffTitle => 'المعلّم الذكي غير متاح بعد';

  @override
  String get tutorOffBody =>
      'سيشرح الدروس ويجيب عن أسئلتك بعد ربط خدمة الذكاء الاصطناعي.';

  @override
  String get addSubject => 'إضافة مادة';

  @override
  String get subjectName => 'اسم المادة';

  @override
  String get icon => 'الرمز';

  @override
  String get noSubjects => 'لا توجد مواد بعد';

  @override
  String get noSubjectsBody => 'أضف موادك ثم دروسها، ورتّبها في جدولك.';

  @override
  String get noLessons => 'لا توجد دروس بعد';

  @override
  String get noLessonsBody => 'أضف الدروس التي تحتاج دراستها.';

  @override
  String lessonsDone(int done, int all) {
    return 'أُنجز $done من $all من الدروس';
  }

  @override
  String get addLesson => 'إضافة درس';

  @override
  String get lessonTitle => 'اسم الدرس';

  @override
  String get chapter => 'الفصل أو الوحدة';

  @override
  String get fromPage => 'من صفحة';

  @override
  String get toPage => 'إلى صفحة';

  @override
  String pages(String a, String b) {
    return 'الصفحات $a–$b';
  }

  @override
  String get badPages => 'تحقق من أرقام الصفحات';

  @override
  String get planLesson => 'إضافة كمهمة';

  @override
  String deleteSubjectTitle(String name) {
    return 'حذف «$name»؟';
  }

  @override
  String get deleteSubjectBody =>
      'ستُحذف دروسها أيضًا. تبقى مهامك ووقت الدراسة المسجّل.';

  @override
  String get addReminder => 'إضافة تذكير';

  @override
  String get myReminders => 'تذكيراتي';

  @override
  String get noReminders => 'لا توجد تذكيرات بعد';

  @override
  String get reminderOver => 'انتهى';

  @override
  String get remindMe => 'ذكّرني بـ';

  @override
  String get timePassed => 'هذا الوقت مضى';

  @override
  String monthlySkips(int day) {
    return 'الأشهر التي ليس فيها يوم $day يتم تخطيها.';
  }

  @override
  String get scheduleAlarms => 'تنبيهات الجدول';

  @override
  String get alarmAtStart => 'عند بدء المهمة';

  @override
  String get alarmAtEnd => 'عند انتهاء وقت المهمة';

  @override
  String get alarmAtBreakEnd => 'عند انتهاء الاستراحة';

  @override
  String get snoozeLength => 'مدة الغفوة';

  @override
  String get studyTime => 'وقت الدراسة';

  @override
  String get sameAsBefore => 'نفس الفترة السابقة';

  @override
  String moreThanBefore(String time) {
    return 'أكثر من الفترة السابقة بـ $time';
  }

  @override
  String lessThanBefore(String time) {
    return 'أقل من الفترة السابقة بـ $time';
  }

  @override
  String get noStatsYet => 'أنجز مهمة أو جلسة تركيز لتظهر هنا.';

  @override
  String get tasks => 'المهام';

  @override
  String get plannedAndDone => 'المنجز من المهام المجدولة';

  @override
  String ofTotal(int a, int b) {
    return '$a من $b';
  }

  @override
  String get sessionsCompleted => 'مكتملة';

  @override
  String get sessionsInterrupted => 'انتهت مبكرًا';

  @override
  String get averageSession => 'متوسط الجلسة';

  @override
  String get plannedTime => 'الوقت المخطط';

  @override
  String get actualTime => 'الوقت الفعلي';

  @override
  String get bySubject => 'حسب المادة';

  @override
  String get noSubject => 'بدون مادة';

  @override
  String get languageAndTime => 'اللغة والوقت';

  @override
  String get language => 'اللغة';

  @override
  String get weekStarts => 'بداية الأسبوع';

  @override
  String get clock24 => 'نظام 24 ساعة';

  @override
  String get appearance => 'المظهر';

  @override
  String get theme => 'السمة';

  @override
  String get themeSystem => 'مثل الجهاز';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get colour => 'اللون';

  @override
  String get customColour => 'لون مخصص';

  @override
  String get hue => 'درجة اللون';

  @override
  String get saturation => 'التشبّع';

  @override
  String get lightness => 'الإضاءة';

  @override
  String get font => 'الخط';

  @override
  String get fontSystem => 'خط الجهاز';

  @override
  String get textSize => 'حجم النص';

  @override
  String get roundedCards => 'بطاقات مستديرة';

  @override
  String get compact => 'عرض مضغوط';

  @override
  String get defaultDuration => 'مدة المهمة الجديدة';

  @override
  String get defaultBreak => 'استراحة المهمة الجديدة';

  @override
  String get myData => 'بياناتي';

  @override
  String get myDataBody =>
      'كل شيء محفوظ على هذا الجهاز، ولا يُنسخ إلى السحابة إلا إذا سجّلت الدخول.';

  @override
  String get eraseDevice => 'مسح البيانات من هذا الجهاز';

  @override
  String get eraseTitle => 'مسح كل شيء من هذا الجهاز؟';

  @override
  String get eraseBody =>
      'ستُزال المهام والمواد وسجل الدراسة والإعدادات من هذا الجهاز، ولا يمكن التراجع.';

  @override
  String get erase => 'مسح';

  @override
  String get cloudOffTitle => 'النسخ السحابي غير مُعدّ';

  @override
  String get cloudOffBody =>
      'هذه النسخة تعمل على هذا الجهاز فقط. كل الميزات الأخرى تعمل كالمعتاد.';

  @override
  String get accountWhy =>
      'سجّل الدخول لحفظ نسخة من بياناتك واستخدامها على أكثر من جهاز.';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get badEmail => 'اكتب بريدًا صحيحًا';

  @override
  String get passwordShort => 'استخدم 8 أحرف على الأقل';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get haveAccount => 'لدي حساب';

  @override
  String get noAccount => 'إنشاء حساب جديد';

  @override
  String get confirmEmail =>
      'افتح الرابط الذي أرسلناه إلى بريدك ثم سجّل الدخول.';

  @override
  String get badLogin => 'البريد أو كلمة المرور غير صحيحة';

  @override
  String get emailTaken => 'هذا البريد له حساب بالفعل';

  @override
  String get cloudFailed => 'لم ينجح ذلك. تحقق من الإنترنت وحاول مرة أخرى.';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get syncNow => 'مزامنة الآن';

  @override
  String get syncing => 'جارٍ المزامنة…';

  @override
  String get syncReady => 'لم تتم المزامنة بعد';

  @override
  String syncedAt(String time) {
    return 'تمت المزامنة الساعة $time';
  }

  @override
  String get syncOffline => 'لا يوجد اتصال. ستتم المزامنة عند عودة الإنترنت.';

  @override
  String get syncFailed => 'فشلت المزامنة. بياناتك محفوظة على هذا الجهاز.';

  @override
  String get syncOtherAccount =>
      'على هذا الجهاز بيانات حساب آخر، لذلك لم تتم المزامنة. سجّل الدخول بذلك الحساب، أو امسح بيانات الجهاز أولًا.';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountBody =>
      'سيُحذف حسابك ونسخته السحابية نهائيًا. تبقى البيانات على هذا الجهاز.';

  @override
  String get add => 'إضافة';

  @override
  String get addCard => 'إضافة بطاقة';

  @override
  String addChosen(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'إضافة $n عنصرًا',
      few: 'إضافة $n عناصر',
      two: 'إضافة عنصرين',
      one: 'إضافة عنصر واحد',
    );
    return '$_temp0';
  }

  @override
  String get addColumn => 'إضافة عمود';

  @override
  String get addExam => 'إضافة امتحان';

  @override
  String get addFiles => 'رفع مستند';

  @override
  String get addFirstBox => 'أضف أول مربع';

  @override
  String get addItem => 'إضافة عنصر';

  @override
  String get addNote => 'إضافة ملاحظة';

  @override
  String get addOption => 'إضافة خيار';

  @override
  String get addQuestion => 'إضافة سؤال';

  @override
  String get addRevision => 'إضافة مراجعة';

  @override
  String get addRow => 'إضافة صف';

  @override
  String get aiAnswers => 'إجابات الذكاء الاصطناعي';

  @override
  String get aiBadAnswer =>
      'إجابة الذكاء الاصطناعي ناقصة أو تعذّرت قراءتها. حاول مرة أخرى.';

  @override
  String get aiBusy =>
      'خدمة الذكاء الاصطناعي مشغولة. انتظر دقيقة ثم حاول مرة أخرى.';

  @override
  String get aiDetail => 'مستوى التفصيل';

  @override
  String get aiLength => 'طول الإجابة';

  @override
  String get aiLimit =>
      'وصلت إلى حد استخدام الذكاء الاصطناعي حاليًا. حاول لاحقًا.';

  @override
  String get aiNoCredit =>
      'نفد رصيد حساب الذكاء الاصطناعي. يجب على مسؤول التطبيق إضافة رصيد.';

  @override
  String get aiNotSetUp =>
      'ميزات الذكاء الاصطناعي غير موصولة في هذه النسخة. كل ما عداها يعمل من دونها.';

  @override
  String get aiOffTitle => 'الذكاء الاصطناعي غير متاح';

  @override
  String get aiOffline =>
      'أنت غير متصل. ميزات الذكاء الاصطناعي تحتاج إلى الإنترنت.';

  @override
  String get aiReading => 'جارٍ القراءة…';

  @override
  String get aiRefused => 'رفض الذكاء الاصطناعي هذا الطلب. جرّب صياغة مختلفة.';

  @override
  String get aiServer => 'حدثت مشكلة في خدمة الذكاء الاصطناعي. حاول مرة أخرى.';

  @override
  String get aiSignedOut =>
      'سجّل الدخول لاستخدام ميزات الذكاء الاصطناعي. هذا يحافظ على أمان الوصول.';

  @override
  String get aiSpeak => 'قراءة الإجابات بصوت عالٍ تلقائيًا';

  @override
  String get aiTerms => 'المصطلحات العلمية';

  @override
  String get aiThinking => 'جارٍ التفكير…';

  @override
  String get aiTone => 'الأسلوب';

  @override
  String get aiTooLong => 'النص أطول من أن يُعالج في طلب واحد. اختر صفحات أقل.';

  @override
  String get aiVisual => 'تفضيل الشرح المرئي';

  @override
  String get aiVisualHint => 'جداول وقوائم ومخططات أكثر ونص أقل';

  @override
  String get aiWriting => 'جارٍ الكتابة…';

  @override
  String get alarmDeadline => 'موعد التسليم يقترب';

  @override
  String get alarmExam => 'الامتحان يقترب';

  @override
  String get alarmHabit => 'حان وقت عادتك';

  @override
  String get alarmRevision => 'مراجعة مستحقة اليوم';

  @override
  String get all => 'الكل';

  @override
  String get allLessons => 'كل الدروس';

  @override
  String get answerLanguage => 'لغة الإجابة';

  @override
  String get askAi => 'اسأل الذكاء الاصطناعي';

  @override
  String get askAnything => 'اسأل أي شيء عن دراستك';

  @override
  String get askAnythingBody =>
      'اختر مستندات من «السياق» لتحصل على إجابات من موادك.';

  @override
  String get askTutor => 'اسأل المدرّس';

  @override
  String get assignmentsDone => 'الواجبات المنجزة';

  @override
  String get assistant => 'المساعد الذكي';

  @override
  String get assistantHint => 'ماذا أرتّب لك؟';

  @override
  String get assistantIntro =>
      'قل ما تحتاجه بكلماتك. سترى كل تغيير قبل تنفيذه.';

  @override
  String get assistantTry1 => 'أدرس الفصل الثالث أحياء ساعة غدًا';

  @override
  String get assistantTry2 =>
      'ذكّرني بالاتصال بطبيب الأسنان يوم الأحد الساعة 10';

  @override
  String get assistantTry3 => 'أضف الحليب والخبز إلى قائمة التسوق';

  @override
  String get attach => 'إرفاق';

  @override
  String get attempts => 'المحاولات';

  @override
  String get autoLayout => 'ترتيب تلقائي';

  @override
  String get back => 'السابق';

  @override
  String get back10 => 'رجوع 10 ثوانٍ';

  @override
  String get badChoice => 'اكتب خيارين مختلفين على الأقل وحدّد الصحيح.';

  @override
  String get badQuestion => 'اكتب السؤال وإجابته.';

  @override
  String get before => 'سابقًا';

  @override
  String get bold => 'غامق';

  @override
  String get bothSides => 'املأ الوجهين.';

  @override
  String get bulletList => 'قائمة نقطية';

  @override
  String get calendar => 'التقويم';

  @override
  String get calendarHint => 'عرض اليوم والأسبوع والشهر';

  @override
  String get calendarLook => 'التقويم';

  @override
  String get cantPlay => 'تعذّر تشغيل هذا الملف';

  @override
  String get cantPlayBody => 'جرّب فتحه في تطبيق آخر.';

  @override
  String get cantShow => 'تعذّر عرض هذا الملف';

  @override
  String get cantUndo => 'لا يمكن التراجع عن هذا.';

  @override
  String get cardBack => 'الوجه الخلفي';

  @override
  String cardCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n بطاقة',
      few: '$n بطاقات',
      two: 'بطاقتان',
      one: 'بطاقة واحدة',
      zero: 'لا بطاقات',
    );
    return '$_temp0';
  }

  @override
  String get cardFlat => 'مسطّحة';

  @override
  String get cardFront => 'الوجه الأمامي';

  @override
  String get cardOutlined => 'بإطار';

  @override
  String get cardSoft => 'بظل خفيف';

  @override
  String get cardStyle => 'شكل البطاقات';

  @override
  String cardsDue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n بطاقة مستحقة',
      few: '$n بطاقات مستحقة',
      two: 'بطاقتان مستحقتان',
      one: 'بطاقة واحدة مستحقة',
    );
    return '$_temp0';
  }

  @override
  String get categoryColours => 'ألوان الفئات';

  @override
  String get chatContext => 'السياق';

  @override
  String get chatContextHint => 'المدرّس يرى فقط ما تختاره هنا.';

  @override
  String get checkAiFound => 'وجدها الذكاء الاصطناعي. راجعها قبل الإضافة.';

  @override
  String get checkAnswer => 'تحقق من الإجابة';

  @override
  String get clearDone => 'حذف العناصر المنجزة';

  @override
  String get close => 'إغلاق';

  @override
  String get collectionHint => 'أضف المستندات إلى المجموعة من قائمة المستند.';

  @override
  String get collections => 'المجموعات';

  @override
  String get colorByCategory => 'التلوين حسب الفئة';

  @override
  String get colorByCategoryHint => 'عند الإيقاف: تأخذ المهام لون المادة';

  @override
  String column(Object n) {
    return 'العمود $n';
  }

  @override
  String get comparedWithBefore => 'مقارنة بالفترة السابقة';

  @override
  String get confFair => 'جيد';

  @override
  String get confStrong => 'جيد جدًا';

  @override
  String get confWeak => 'ضعيف';

  @override
  String get connectedFrom => 'متصل من';

  @override
  String get continue_ => 'متابعة';

  @override
  String get copied => 'تم النسخ';

  @override
  String get copy => 'نسخ';

  @override
  String get copyingFiles => 'جارٍ إضافة الملفات…';

  @override
  String get correct => 'صحيح';

  @override
  String get create => 'إنشاء';

  @override
  String days(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n يومًا',
      few: '$n أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get definition => 'تعريف';

  @override
  String get deleteChatBody => 'ستُحذف المحادثة كاملة.';

  @override
  String get deleteExamBody =>
      'ستُحذف مراجعاته غير المنجزة أيضًا، وتبقى المنجزة في تقاريرك.';

  @override
  String get deleteFileBody =>
      'سيُحذف الملف ونصه. تبقى الملاحظات والمواد المأخوذة منه.';

  @override
  String get deleteFolderBody =>
      'تبقى الملفات التي بداخله وتنتقل إلى المستوى الأعلى.';

  @override
  String get deleteHabitBody => 'سيُحذف سجلها أيضًا.';

  @override
  String get deleteListBody => 'سيُحذف كل ما في القائمة.';

  @override
  String deleteNamed(Object name) {
    return 'حذف «$name»؟';
  }

  @override
  String get deleteQuizBody => 'ستُحذف أسئلته ونتائجه أيضًا.';

  @override
  String get details => 'التفاصيل';

  @override
  String doneOf(Object a, Object b) {
    return 'أُنجز $a من $b';
  }

  @override
  String get download => 'تنزيل';

  @override
  String get dueDay => 'الموعد';

  @override
  String get dueNow => 'مستحقة الآن';

  @override
  String get emptyList => 'لا شيء في هذه القائمة بعد';

  @override
  String get eveningRoutine => 'روتين المساء';

  @override
  String get exam => 'امتحان';

  @override
  String get examLessons => 'دروس هذا الامتحان';

  @override
  String get examNoLessons => 'اختر الدروس المشمولة لترى جاهزيتك وتضع خطة.';

  @override
  String get exams => 'الامتحانات';

  @override
  String get explainMistakes => 'اشرح أخطائي';

  @override
  String get explanation => 'الشرح';

  @override
  String get exportFailed => 'لم ينجح التصدير. حاول مرة أخرى.';

  @override
  String get exportImages => 'تصدير كصور';

  @override
  String get exportPdf => 'تصدير PDF';

  @override
  String get falseWord => 'خطأ';

  @override
  String get file => 'ملف';

  @override
  String get fileDetails => 'تفاصيل الملف';

  @override
  String get fileGone => 'هذا الملف لم يعد موجودًا';

  @override
  String get fileTypes => 'PDF، صور، Word، PowerPoint، صوت، فيديو، نص';

  @override
  String get files => 'الملفات';

  @override
  String filesAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'أُضيف $n ملفًا',
      few: 'أُضيفت $n ملفات',
      two: 'أُضيف ملفان',
      one: 'أُضيف ملف واحد',
    );
    return '$_temp0';
  }

  @override
  String filesRefused(Object names) {
    return 'لم تُضف (نوع غير معروف أو فارغة أو كبيرة جدًا): $names';
  }

  @override
  String get findLessons => 'استخراج الدروس';

  @override
  String get findTerms => 'استخراج التعاريف والقوانين';

  @override
  String get finish => 'إنهاء';

  @override
  String get finishExam => 'إنهاء الامتحان؟';

  @override
  String get firstView => 'يفتح على';

  @override
  String get flashcard => 'بطاقة تعليمية';

  @override
  String get flashcards => 'البطاقات التعليمية';

  @override
  String get floatingOff =>
      'تعذّر فتح النافذة العائمة. اسمح بـ«صورة داخل صورة» لهذا التطبيق من إعدادات أندرويد.';

  @override
  String get floatingTimer => 'مؤقت عائم';

  @override
  String get folderCollection => 'مجموعة';

  @override
  String get folderExam => 'مجلد امتحان';

  @override
  String get folderGone => 'هذا المجلد لم يعد موجودًا';

  @override
  String get folderPlain => 'مجلد';

  @override
  String get folderRevision => 'مجلد مراجعة';

  @override
  String get forExam => 'للامتحان';

  @override
  String get formula => 'قانون';

  @override
  String get formulaHint => 'قانون في كل سطر مع معنى كل رمز';

  @override
  String get forward10 => 'تقديم 10 ثوانٍ';

  @override
  String get fromGallery => 'من المعرض';

  @override
  String get fromPhone => 'من الجهاز';

  @override
  String get gradeAgain => 'مجددًا';

  @override
  String get gradeEasy => 'سهل';

  @override
  String get gradeGood => 'جيد';

  @override
  String get gradeHard => 'صعب';

  @override
  String get habit => 'عادة';

  @override
  String get habits => 'العادات';

  @override
  String get heading => 'عنوان';

  @override
  String get heardNothing => 'لم يُسمع شيء. حاول مرة أخرى.';

  @override
  String get high => 'مرتفع';

  @override
  String get highlight => 'تظليل';

  @override
  String get hourHeight => 'ارتفاع الساعة';

  @override
  String get howMany => 'العدد';

  @override
  String get howWell => 'كيف إتقانك له الآن؟';

  @override
  String get iWasRight => 'أجبت صحيحًا';

  @override
  String get iWasWrong => 'أخطأت';

  @override
  String get iconSize => 'حجم الأيقونات';

  @override
  String get image => 'صورة';

  @override
  String inDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'بعد $n يومًا',
      few: 'بعد $n أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
    );
    return '$_temp0';
  }

  @override
  String get incorrect => 'غير صحيح';

  @override
  String get isDecision => 'هذه نقطة قرار';

  @override
  String get itemGone => 'هذا لم يعد موجودًا';

  @override
  String get langAuto => 'مثل لغة سؤالي';

  @override
  String get langEgyptian => 'المصرية';

  @override
  String get langGulf => 'الخليجية';

  @override
  String get langIraqi => 'العراقية';

  @override
  String get langJordanian => 'الأردنية';

  @override
  String get langLevantine => 'الشامية';

  @override
  String get langMaghrebi => 'المغاربية';

  @override
  String get langMixed => 'عربي وإنجليزي معًا';

  @override
  String get langMsa => 'العربية الفصحى';

  @override
  String get large => 'كبير';

  @override
  String get later => 'لاحقًا';

  @override
  String get learningMaterial => 'المادة الدراسية';

  @override
  String lessonCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n درسًا',
      few: '$n دروس',
      two: 'درسان',
      one: 'درس واحد',
      zero: 'لا دروس',
    );
    return '$_temp0';
  }

  @override
  String get lessons => 'الدروس';

  @override
  String lessonsAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'أُضيف $n درسًا',
      few: 'أُضيفت $n دروس',
      two: 'أُضيف درسان',
      one: 'أُضيف درس واحد',
    );
    return '$_temp0';
  }

  @override
  String get lifeOrganizer => 'منظّم الحياة';

  @override
  String get lifeOrganizerHint => 'العادات والروتين والتسوق وقوائم أخرى';

  @override
  String get linkText => 'النص على الخط';

  @override
  String get listOther => 'أخرى';

  @override
  String get listProject => 'مشروع';

  @override
  String get listShopping => 'تسوق';

  @override
  String get lists => 'القوائم';

  @override
  String get low => 'منخفض';

  @override
  String get madeByAi => 'من إنشاء الذكاء الاصطناعي';

  @override
  String get makeFrom => 'المصدر';

  @override
  String get makeMaterial => 'إنشاء مادة دراسية';

  @override
  String get makeMore => 'إنشاء المزيد من هذا';

  @override
  String get makeMyself => 'سأنشئها بنفسي';

  @override
  String get makeQuestions => 'إنشاء أسئلة';

  @override
  String get makeWhat => 'ماذا تريد أن تنشئ';

  @override
  String get makeWithAi => 'إنشاء بالذكاء الاصطناعي';

  @override
  String get mapHint => 'اضغط على مربع لتعديله، واسحبه لنقله، وقرّب بإصبعين.';

  @override
  String get markOpen => 'صحّح إجاباتك';

  @override
  String get markRight => 'تحديد كإجابة صحيحة';

  @override
  String get medium => 'متوسط';

  @override
  String get micFailed => 'لم ينجح التعرّف على الكلام. حاول مرة أخرى.';

  @override
  String get micOff =>
      'الإدخال الصوتي متوقف. اسمح بالميكروفون لهذا التطبيق من إعدادات أندرويد.';

  @override
  String get mockExam => 'امتحان تجريبي';

  @override
  String get mockHint => 'تظهر الإجابات في النهاية فقط';

  @override
  String get morningRoutine => 'روتين الصباح';

  @override
  String get moveTo => 'نقل إلى';

  @override
  String get myText => 'نص من عندي';

  @override
  String get newChat => 'محادثة جديدة';

  @override
  String get newCollection => 'مجموعة جديدة';

  @override
  String get newFolder => 'مجلد جديد';

  @override
  String get newList => 'قائمة جديدة';

  @override
  String get newPlan => 'خطة جديدة';

  @override
  String get noAnswer => 'بلا إجابة';

  @override
  String get noAppToOpen => 'لا يوجد تطبيق على هذا الجهاز يفتح هذا الملف.';

  @override
  String get noCards => 'لا بطاقات بعد';

  @override
  String get noCardsBody => 'اكتبها بنفسك أو أنشئها من مستند.';

  @override
  String get noChats => 'لا محادثات بعد';

  @override
  String get noChatsBody => 'اطرح سؤالًا، أو أرفق مستندًا واسأل عنه.';

  @override
  String get noExams => 'لا امتحانات قادمة';

  @override
  String get noFiles => 'لا ملفات بعد';

  @override
  String get noFilesBody =>
      'أضف مستندات أو صورًا أو تسجيلات. تبقى على هذا الجهاز ويمكن البحث فيها.';

  @override
  String get noHabits => 'لا عادات بعد';

  @override
  String get noLists => 'لا قوائم بعد';

  @override
  String get noNotes => 'لا ملاحظات بعد';

  @override
  String get noNotesBody => 'اكتب هنا الملاحظات والتعاريف والقوانين.';

  @override
  String get noQuestions => 'لا أسئلة بعد';

  @override
  String get noQuestionsBody => 'أضف أسئلتك، أو أنشئها من مستند.';

  @override
  String get noQuizzes => 'لا اختبارات بعد';

  @override
  String get noResults => 'لا نتائج';

  @override
  String get noResultsBody => 'جرّب كلمات أقل أو مختلفة.';

  @override
  String get noRevisions => 'لا مراجعات مخططة';

  @override
  String get noRoutine => 'لا شيء في هذا الروتين بعد';

  @override
  String get noTextBody => 'لم يُعثر على نص في هذه الصفحة.';

  @override
  String get noVoice =>
      'لا يوجد صوت لهذه اللغة على هذا الجهاز. ثبّته من إعدادات تحويل النص إلى كلام في أندرويد.';

  @override
  String get noWeak => 'لا مواضيع ضعيفة';

  @override
  String get notAnswered => 'لم تتم الإجابة';

  @override
  String get notOnPhone => 'هذا الملف ليس على هذا الجهاز';

  @override
  String get notOnPhoneCloud => 'أُضيف من جهاز آخر. نزّله لفتحه.';

  @override
  String get notOnPhoneLost => 'لم يُرفع بعد من الجهاز الذي أُضيف منه.';

  @override
  String get notToday => 'ليس اليوم';

  @override
  String get note => 'ملاحظة';

  @override
  String get noteGone => 'هذه الملاحظة لم تعد موجودة';

  @override
  String get noteText => 'النص';

  @override
  String get nothingDue => 'لا شيء مستحق الآن';

  @override
  String get nothingHere => 'لا شيء هنا بعد';

  @override
  String get nothingMade => 'لم يُنشأ شيء من هذا بعد';

  @override
  String get nothingToRead => 'لا يوجد نص للعمل عليه هنا.';

  @override
  String get numberNeeded => 'أدخل رقمًا.';

  @override
  String get openHint => 'افتح هذا الملف في تطبيق آخر لترى شكله الأصلي.';

  @override
  String get openMaterial => 'فتح المادة';

  @override
  String get openSchedule => 'فتح الجدول';

  @override
  String get openSource => 'فتح المصدر';

  @override
  String get openWith => 'فتح بتطبيق آخر';

  @override
  String optionN(Object n) {
    return 'الخيار $n';
  }

  @override
  String get options => 'الخيارات';

  @override
  String get original => 'الأصل';

  @override
  String pageCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n صفحة',
      few: '$n صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String pageN(Object n) {
    return 'صفحة $n';
  }

  @override
  String get pagesRevised => 'الصفحات المراجعة';

  @override
  String get pagesStudied => 'الصفحات المدروسة';

  @override
  String passCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'رُوجع $n مرة',
      few: 'رُوجع $n مرات',
      two: 'رُوجع مرتين',
      one: 'رُوجع مرة',
      zero: 'لم يُراجع بعد',
    );
    return '$_temp0';
  }

  @override
  String passN(Object n) {
    return 'الجولة $n';
  }

  @override
  String get passes => 'عدد جولات المراجعة';

  @override
  String get past => 'مضى';

  @override
  String get pastExams => 'امتحانات سابقة';

  @override
  String get personalNote => 'ملاحظة شخصية';

  @override
  String get personalise => 'التخصيص';

  @override
  String get personaliseHint =>
      'الألوان والخطوط والبطاقات والتقويم وإجابات الذكاء الاصطناعي';

  @override
  String get pickDays => 'اختر يومًا واحدًا على الأقل.';

  @override
  String get pickFailed => 'تعذّر فتح الملفات.';

  @override
  String get pickFile => 'اختر ملفًا.';

  @override
  String get pickKinds => 'اختر نوعًا واحدًا من الأسئلة على الأقل.';

  @override
  String get pickLesson => 'اختر درسًا.';

  @override
  String get pickSubjectFirst => 'اختر المادة أولًا.';

  @override
  String get place => 'المكان';

  @override
  String get plannerPicks => 'المخطّط يختار الوقت';

  @override
  String get play => 'تشغيل';

  @override
  String get postpone => 'تأجيل';

  @override
  String get practice => 'تدريب';

  @override
  String get prepPlan => 'خطة التحضير';

  @override
  String get prepPlanBody => 'توزّع الدروس على الأيام قبل الامتحان.';

  @override
  String get putInSchedule => 'وضعها في جدولي';

  @override
  String get qkCalculation => 'مسألة حسابية';

  @override
  String get qkChoice => 'اختيار من متعدد';

  @override
  String get qkExam => 'نمط الامتحان';

  @override
  String get qkShort => 'إجابة قصيرة';

  @override
  String get qkTrueFalse => 'صح أو خطأ';

  @override
  String get quantity => 'الكمية';

  @override
  String get question => 'السؤال';

  @override
  String questionCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n سؤالًا',
      few: '$n أسئلة',
      two: 'سؤالان',
      one: 'سؤال واحد',
      zero: 'لا أسئلة',
    );
    return '$_temp0';
  }

  @override
  String get questions => 'الأسئلة';

  @override
  String get quizzes => 'الاختبارات';

  @override
  String get readAgain => 'قراءة من جديد';

  @override
  String get readAloud => 'قراءة بصوت عالٍ';

  @override
  String get readFailed => 'تعذّرت القراءة';

  @override
  String get readFromImage => 'نص مقروء من صورة، وقد يحتوي على أخطاء.';

  @override
  String get readNone => 'لم يُعثر على نص';

  @override
  String readPageWithAi(Object n) {
    return 'ستُرسل الصفحة $n إلى خدمة الذكاء الاصطناعي ويُستبدل نصها على هذا الجهاز.';
  }

  @override
  String get readPartly => 'بعض الصفحات بلا نص';

  @override
  String get readWaiting => 'بانتظار القراءة';

  @override
  String get readWithAi => 'قراءة بالذكاء الاصطناعي';

  @override
  String get readiness => 'الجاهزية';

  @override
  String get readinessHint =>
      'من الدروس المدروسة وجولات المراجعة ونتائج الاختبارات';

  @override
  String readingFile(Object n) {
    return 'جارٍ القراءة… $n%';
  }

  @override
  String get remindAt => 'وقت هذه التذكيرات';

  @override
  String get reminder => 'تذكير';

  @override
  String get removeColumn => 'حذف العمود';

  @override
  String get removeRow => 'حذف الصف';

  @override
  String get rename => 'إعادة تسمية';

  @override
  String get replacePlan => 'سيحل هذا محل مراجعات الامتحان غير المنجزة.';

  @override
  String get result => 'النتيجة';

  @override
  String get resultsShare => 'نتائج الاختبارات';

  @override
  String get reviewAll => 'مراجعة الكل';

  @override
  String get reviewCards => 'مراجعة البطاقات';

  @override
  String get reviewDone => 'انتهت المراجعة';

  @override
  String reviewDoneBody(Object n, Object m) {
    return 'البطاقات المراجعة: $n. للإعادة: $m.';
  }

  @override
  String reviewDue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'مراجعة $n بطاقة مستحقة',
      few: 'مراجعة $n بطاقات مستحقة',
      two: 'مراجعة بطاقتين مستحقتين',
      one: 'مراجعة بطاقة مستحقة',
    );
    return '$_temp0';
  }

  @override
  String reviseTitle(Object name) {
    return 'مراجعة $name';
  }

  @override
  String get revisedShare => 'الدروس المراجعة';

  @override
  String get revisionCenter => 'مركز المراجعة';

  @override
  String get revisionCenterHint =>
      'الامتحانات والمراجعات والمواضيع الضعيفة والبطاقات والاختبارات';

  @override
  String get revisionHint => 'عند إنهاء مراجعة تُقترح التالية.';

  @override
  String get revisions => 'المراجعات';

  @override
  String get revisionsDone => 'المراجعات المنجزة';

  @override
  String get rightAnswer => 'الإجابة الصحيحة';

  @override
  String get saveAndNext => 'حفظ وإضافة أخرى';

  @override
  String get saveAsNote => 'حفظ كملاحظة';

  @override
  String get savedIt => 'تم الحفظ';

  @override
  String scoreOf(Object a, Object b) {
    return '$a من $b صحيحة';
  }

  @override
  String get search => 'بحث';

  @override
  String get searchBody =>
      'يبحث في الملفات ونصوصها والدروس والملاحظات والتعاريف والقوانين والبطاقات.';

  @override
  String get searchChats => 'البحث في المحادثات';

  @override
  String get searchHint => 'ابحث في كل شيء';

  @override
  String get seeResult => 'عرض النتيجة';

  @override
  String get send => 'إرسال';

  @override
  String get sessionLength => 'مدة الجلسة';

  @override
  String get share => 'مشاركة';

  @override
  String get shareReport => 'مشاركة التقرير';

  @override
  String get showAnswer => 'عرض الإجابة';

  @override
  String get skChapter => 'ملخص فصل';

  @override
  String get skChart => 'مخطط مقارنة';

  @override
  String get skConceptMap => 'خريطة مفاهيم';

  @override
  String get skDefinitions => 'تعاريف';

  @override
  String get skDetailed => 'ملخص مفصّل';

  @override
  String get skDiagram => 'رسم توضيحي';

  @override
  String get skExam => 'ملخص للامتحان';

  @override
  String get skFlowchart => 'مخطط انسيابي';

  @override
  String get skFormulas => 'ورقة قوانين';

  @override
  String get skIllustrated => 'شرح مصوّر';

  @override
  String get skInfographic => 'إنفوغرافيك';

  @override
  String get skMindMap => 'خريطة ذهنية';

  @override
  String get skPages => 'صفحة بصفحة';

  @override
  String get skQa => 'أسئلة وأجوبة';

  @override
  String get skShort => 'ملخص قصير';

  @override
  String get skTable => 'جدول مقارنة';

  @override
  String get skTimeline => 'خط زمني';

  @override
  String get small => 'صغير';

  @override
  String get speak => 'تحدّث';

  @override
  String get stop => 'إيقاف';

  @override
  String get stopListening => 'إيقاف الاستماع';

  @override
  String get studiedShare => 'الدروس المدروسة';

  @override
  String get studio => 'استوديو الدراسة';

  @override
  String get studioEmpty => 'لم يُنشأ شيء بعد';

  @override
  String get studioEmptyBody =>
      'أنشئ ملخصات وخرائط وبطاقات وأسئلة بنفسك أو من ملفاتك.';

  @override
  String get studyReminders => 'تذكيرات الدراسة';

  @override
  String get studyRemindersHint => 'الامتحانات ومواعيد التسليم والمراجعات';

  @override
  String get studyReport => 'تقرير الدراسة';

  @override
  String get studyTab => 'الدراسة';

  @override
  String get styleBrief => 'مختصر';

  @override
  String get styleDetailed => 'مفصّل';

  @override
  String get styleExam => 'للامتحان';

  @override
  String get styleExamples => 'بالأمثلة';

  @override
  String get styleSimple => 'مبسّط';

  @override
  String get styleSocratic => 'يوجّه بالأسئلة';

  @override
  String get styleSteps => 'خطوة بخطوة';

  @override
  String get styleVisual => 'مرئي';

  @override
  String get subjectColours => 'ألوان المواد';

  @override
  String get subjectProgress => 'الدروس المنجزة حسب المادة';

  @override
  String get subjects => 'المواد';

  @override
  String get summaries => 'الملخصات';

  @override
  String get takePhoto => 'التقاط صورة';

  @override
  String get teachingStyle => 'أسلوب الشرح';

  @override
  String get term => 'المصطلح';

  @override
  String get termsBoth => 'كلاهما';

  @override
  String get termsEnglish => 'بالإنجليزية';

  @override
  String get termsTranslated => 'مترجمة';

  @override
  String get textTab => 'النص';

  @override
  String get timeLimit => 'الوقت المحدد';

  @override
  String get timeUp => 'انتهى الوقت';

  @override
  String get titleOptional => 'العنوان (اختياري)';

  @override
  String get toneEncouraging => 'مشجّع';

  @override
  String get toneFormal => 'رسمي';

  @override
  String get toneFriendly => 'ودود';

  @override
  String get topLevel => 'المستوى الأعلى';

  @override
  String get transcribe => 'تحويل الكلام إلى نص';

  @override
  String get translate => 'ترجمة';

  @override
  String get translateTo => 'ترجمة إلى';

  @override
  String get trueWord => 'صح';

  @override
  String get tryAgain => 'حاول مجددًا';

  @override
  String get typeQuestion => 'اكتب سؤالًا';

  @override
  String unanswered(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n سؤالًا بلا إجابة.',
      few: '$n أسئلة بلا إجابة.',
      two: 'سؤالان بلا إجابة.',
      one: 'سؤال واحد بلا إجابة.',
    );
    return '$_temp0';
  }

  @override
  String get useMyNotes => 'استخدام ملاحظاتي';

  @override
  String get useMyNotesHint => 'تُرسل معه المقاطع المناسبة لسؤالك';

  @override
  String get value => 'القيمة';

  @override
  String get visuals => 'المرئيات';

  @override
  String get voiceLanguage => 'لغة الكلام';

  @override
  String get weak => 'ضعيف';

  @override
  String get weakTopics => 'المواضيع الضعيفة';

  @override
  String get wereYouRight => 'هل كانت إجابتك صحيحة؟';

  @override
  String get wish => 'أي طلب خاص؟ (اختياري)';

  @override
  String get yourAnswer => 'إجابتك';

  @override
  String get lessonsFinished => 'الدروس المنجزة';

  @override
  String get suggestTasks => 'اقتراح مهام دراسية';

  @override
  String get suggestTasksRequest => 'اقترح مهام دراسية لهذا المستند';

  @override
  String get aiNotAllowed => 'الذكاء الاصطناعي غير مفعّل لهذا الحساب';

  @override
  String get emptyCell => 'خانة فارغة';

  @override
  String get importSchedule => 'استيراد جدولي';

  @override
  String get importScheduleHint => 'استخدم الجدول الموجود عندك';

  @override
  String get importIntro =>
      'أضف الجدول الموجود عندك. ستراجع كل شيء قبل إضافته.';

  @override
  String get importChooseFile => 'اختيار ملف';

  @override
  String get importFileHint =>
      'ملفات Excel وCSV والتقويم تُقرأ على هذا الجهاز. أما PDF وWord والصور فيقرؤها الذكاء الاصطناعي.';

  @override
  String get importPhotoHint =>
      'تُرسل صورة الجدول أو لقطة الشاشة إلى الذكاء الاصطناعي. أخفِ الأسماء أو الأرقام الجامعية أولًا إذا كنت لا تريد مشاركتها.';

  @override
  String get importReading => 'جارٍ قراءة جدولك…';

  @override
  String get importNothing => 'لم يُعثر على حصص';

  @override
  String get importNothingBody => 'لم يتعرف التطبيق على جدول في هذا الملف.';

  @override
  String get importOldExcel =>
      'هذا ملف Excel قديم (.xls). افتحه في Excel أو Google Sheets واحفظه بصيغة .xlsx ثم اختره من جديد.';

  @override
  String get importTooBig => 'حجم هذا الملف أكبر من 10 ميغابايت.';

  @override
  String get importUnreadable =>
      'لا يمكن قراءة هذا الملف. استخدم Excel ‏(.xlsx) أو CSV أو ملف تقويم (.ics) أو PDF أو Word ‏(.docx) أو صورة (JPG أو PNG).';

  @override
  String importFound(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'عُثر على $n موعدًا',
      few: 'عُثر على $n مواعيد',
      two: 'عُثر على موعدين',
      one: 'عُثر على موعد واحد',
    );
    return '$_temp0';
  }

  @override
  String importPast(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'تُرك $n موعدًا لأنها انتهت.',
      few: 'تُركت $n مواعيد لأنها انتهت.',
      two: 'تُرك موعدان لأنهما انتهيا.',
      one: 'تُرك موعد واحد لأنه انتهى.',
    );
    return '$_temp0';
  }

  @override
  String get importCheck => 'اضغط على الموعد لتصحيحه، وأزل علامة ما لا تريده.';

  @override
  String get importSlots =>
      'بعض المواعيد بلا وقت. حدّد وقت واحد منها، فتأخذ بقية مواعيد الصف نفسه الوقت ذاته.';

  @override
  String importSlotFilled(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'حُدّد الوقت لـ $n موعدًا آخر أيضًا.',
      few: 'حُدّد الوقت لـ $n مواعيد أخرى أيضًا.',
      two: 'حُدّد الوقت لموعدين آخرين أيضًا.',
      one: 'حُدّد الوقت لموعد آخر أيضًا.',
    );
    return '$_temp0';
  }

  @override
  String get importColumns => 'اختيار الأعمدة';

  @override
  String get importColumnsHint =>
      'للجداول التي فيها حصة واحدة في كل صف. حدّد محتوى كل عمود.';

  @override
  String get importReadAi => 'القراءة بالذكاء الاصطناعي';

  @override
  String get importOther => 'اختيار شيء آخر';

  @override
  String get importApply => 'القراءة من جديد';

  @override
  String importAddN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'إضافة $n موعدًا',
      few: 'إضافة $n مواعيد',
      two: 'إضافة موعدين',
      one: 'إضافة موعد واحد',
      zero: 'إضافة',
    );
    return '$_temp0';
  }

  @override
  String importAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'أُضيف $n موعدًا إلى جدولك',
      few: 'أُضيفت $n مواعيد إلى جدولك',
      two: 'أُضيف موعدان إلى جدولك',
      one: 'أُضيف موعد واحد إلى جدولك',
    );
    return '$_temp0';
  }

  @override
  String importLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n موعدًا ما زالت ناقصة. أزل علاماتها لتركها.',
      few: '$n مواعيد ما زالت ناقصة. أزل علاماتها لتركها.',
      two: 'موعدان ما زالا ناقصين. أزل علامتيهما لتركهما.',
      one: 'موعد واحد ما زال ناقصًا. أزل علامته لتركه.',
    );
    return '$_temp0';
  }

  @override
  String get importKnown => 'موجود في جدولك';

  @override
  String get importGuessedEnd => 'لا يوجد وقت انتهاء في الملف. تأكد منه.';

  @override
  String get importEveryOther =>
      'كل أسبوعين في الملف، والتطبيق يكرره كل أسبوع.';

  @override
  String get importNoDay => 'حدّد اليوم';

  @override
  String get importNoTime => 'حدّد الوقت';

  @override
  String get weeklyClass => 'حصة أسبوعية';

  @override
  String get oneTimeTask => 'مهمة لمرة واحدة';

  @override
  String get wholeDay => 'بلا وقت محدد';

  @override
  String get clearTime => 'إزالة الوقت';

  @override
  String get endTime => 'النهاية';

  @override
  String get classAlarm => 'ذكّرني قبل الحصص والأوقات المشغولة';

  @override
  String get classLead => 'الدقائق قبلها';

  @override
  String get room => 'القاعة';

  @override
  String get entryEdit => 'تعديل الموعد';

  @override
  String get importSaveFailed => 'تعذر حفظ المواعيد. لم يُضف شيء.';

  @override
  String get handoffTitle => 'اسأل ChatGPT';

  @override
  String get handoffStep1 =>
      '1. أرسل الطلب إلى ChatGPT. كل ما يحتاجه مكتوب مسبقًا، بما في ذلك النص من ملفاتك.';

  @override
  String handoffPicture(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'تُرسل معه الصور ($n). إذا وصلت الصور وحدها، ألصق الطلب بجانبها.',
      one: 'تُرسل معه صورة. إذا وصلت الصورة وحدها، ألصق الطلب بجانبها.',
    );
    return '$_temp0';
  }

  @override
  String get handoffLong =>
      'هذا نص طويل وقد يتجاوز ChatGPT أجزاء منه. صفحات أقل في كل مرة تعطي إجابات أفضل.';

  @override
  String get handoffSend => 'إرسال إلى ChatGPT';

  @override
  String get handoffCopy => 'نسخ الطلب';

  @override
  String get handoffCopied =>
      'تم نسخ الطلب. يمكنك أيضًا لصقه في ChatGPT بنفسك.';

  @override
  String get handoffStep2 =>
      '2. عندما ينتهي ChatGPT، اضغط نسخ تحت إجابته، ثم ارجع إلى هنا وألصقها.';

  @override
  String get handoffPaste => 'لصق الإجابة';

  @override
  String get handoffPreparing => 'لحظة…';

  @override
  String get handoffEmpty => 'لم يُنسخ شيء بعد. انسخ إجابة ChatGPT أولًا.';

  @override
  String get handoffStillRequest =>
      'هذا ما زال الطلب نفسه. انسخ إجابة ChatGPT ثم ألصقها هنا.';

  @override
  String get handoffCutOff =>
      'نهاية الإجابة ناقصة. اطلب من ChatGPT إرسال الإجابة كاملة مرة أخرى، ثم انسخها كلها.';

  @override
  String get handoffUnreadable =>
      'لا يبدو أن هذه إجابة هذا الطلب. انسخ إجابة ChatGPT كاملة، أو اطلب منه الالتزام بالشكل المذكور في الطلب.';

  @override
  String get handoffCantShare =>
      'لم تنجح المشاركة. انسخ الطلب وألصقه في ChatGPT بنفسك.';

  @override
  String get handoffCancelled => 'أُغلق دون إجابة.';

  @override
  String get micNone =>
      'لا يوجد على هذا الجهاز تعرّف على الكلام. استخدم الميكروفون الموجود في لوحة المفاتيح بدلاً منه.';

  @override
  String get handoffWebsite => 'افتح موقع ChatGPT';

  @override
  String get handoffWebsiteHint =>
      'لا يوجد تطبيق ChatGPT؟ يُنسخ الطلب عند فتح الموقع، فما عليك إلا لصقه هناك.';

  @override
  String get handoffWebsitePictures =>
      'لا يوجد تطبيق ChatGPT؟ يُنسخ الطلب عند فتح الموقع. أما الصور فتُضاف هناك يدويًا.';

  @override
  String get handoffNoBrowser =>
      'تعذّر فتح المتصفح. الطلب منسوخ: الصقه في ChatGPT بنفسك.';

  @override
  String get huaweiTitle => 'اسمح للمنبهات بالعمل على هواوي';

  @override
  String get huaweiBody =>
      'قد يغلق جهاز هواوي هذا التطبيق في الخلفية فتتوقف منبهاته. في الإعدادات ابحث عن \"تشغيل التطبيقات\"، ثم اختر هذا التطبيق وأوقف الإدارة التلقائية واترك المفاتيح الثلاثة مفعّلة.';

  @override
  String get huaweiDone => 'تم ذلك';

  @override
  String get huaweiCantOpen => 'تعذّر فتح الإعدادات. افتحها بنفسك.';

  @override
  String get openSettings => 'افتح الإعدادات';

  @override
  String get importOverHint =>
      'أوقات الدراسة التي مضت غير محدّدة. حدّد ما لم يُنجز منها بعد.';

  @override
  String get updateTitle => 'يتوفر تحديث';

  @override
  String updateBody(Object version, Object size) {
    return 'الإصدار $version جاهز ($size م.ب). يبقى جدولك وملفاتك على هذا الجهاز.';
  }

  @override
  String get updateNow => 'تحديث';

  @override
  String updateDownloading(Object percent) {
    return 'جارٍ التنزيل… $percent%';
  }

  @override
  String get updateOpened =>
      'أكمل التحديث في نافذة أندرويد. إذا طُلب منك، فاسمح بالتثبيت من هذا التطبيق ثم حاول مجددًا.';

  @override
  String get updateFailed =>
      'تعذّر تنزيل التحديث أو فتحه. تحقق من الإنترنت وحاول مجددًا.';
}
