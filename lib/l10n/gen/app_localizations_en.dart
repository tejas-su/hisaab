// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'hisaab';

  @override
  String get navHome => 'Home';

  @override
  String get navSpends => 'Spends';

  @override
  String get settings => 'Settings';

  @override
  String get safeToSpendToday => 'Safe to spend today';

  @override
  String get earlierCycle => 'Earlier';

  @override
  String get laterCycle => 'Later';

  @override
  String get spentSoFar => 'Spent so far';

  @override
  String ofAmount(String amount) {
    return 'of $amount';
  }

  @override
  String get wordGap => ' ';

  @override
  String spentSoFarSpoken(String amount) {
    return 'Spent so far: $amount';
  }

  @override
  String categoryRowSpoken(String category, String amount, int percent) {
    return '$category: $amount, $percent%';
  }

  @override
  String get paceYou => 'You';

  @override
  String get paceSteady => 'Steady pace';

  @override
  String get belowPace => 'Spending slower';

  @override
  String get abovePace => 'Spending faster';

  @override
  String paceSpoken(String spent, String budget, String verdict) {
    return '$spent spent so far of $budget. $verdict.';
  }

  @override
  String get paceAtThisPace => 'At this pace';

  @override
  String get paceToday => 'Today';

  @override
  String paceGapUnder(String amount) {
    return '$amount under steady pace.';
  }

  @override
  String paceGapOver(String amount) {
    return '$amount over steady pace.';
  }

  @override
  String paceSpare(String amount) {
    return 'At this pace about $amount spare.';
  }

  @override
  String paceRunsOut(String date) {
    return 'At this pace it runs out on $date.';
  }

  @override
  String get whereItWent => 'Where it went';

  @override
  String percentShare(int percent) {
    return '$percent%';
  }

  @override
  String pastLimit(String amount) {
    return '$amount over limit';
  }

  @override
  String limitLeft(String amount) {
    return '$amount left';
  }

  @override
  String get hatchKey => 'Striped part is over the limit.';

  @override
  String limitOf(String amount) {
    return 'limit $amount';
  }

  @override
  String nothingSpentIn(String cycle, String when) {
    String _temp0 = intl.Intl.selectLogic(when, {
      'past': 'Nothing was spent in $cycle.',
      'other': 'Nothing spent in $cycle yet.',
    });
    return '$_temp0';
  }

  @override
  String get tipsTitle => 'Worth knowing';

  @override
  String insightCategoryUp(String category, String amount, String cycle) {
    return '$category spending is $amount more than in $cycle.';
  }

  @override
  String insightBiggestSpend(String category, String amount, String date) {
    return 'Your biggest $category spend was $amount on $date.';
  }

  @override
  String insightSteadiest(String category) {
    return '$category spending stays about the same every week.';
  }

  @override
  String insightLimitOffer(String cycle, String step) {
    return 'Set limits from $cycle\'s spending? Each one is rounded up to the next $step.';
  }

  @override
  String seeEntries(String category) {
    return 'See $category entries';
  }

  @override
  String get useTheseLimits => 'Use these limits';

  @override
  String get seeAll => 'See all';

  @override
  String get everyEntry => 'Every entry';

  @override
  String everyEntryIn(String cycle) {
    return 'Every entry in $cycle';
  }

  @override
  String get allCategories => 'All';

  @override
  String noEntriesIn(String cycle) {
    return 'No entries in $cycle.';
  }

  @override
  String noCategoryEntriesIn(String category, String cycle) {
    return 'No $category entries in $cycle.';
  }

  @override
  String filteredBy(String category) {
    return '· $category';
  }

  @override
  String get seeWhereItWent => 'See where it went';

  @override
  String overTodayCard(String amount, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'It happens. The $amount is spread across the next $days days, so each one is a little smaller.',
      one:
          'It happens. The $amount comes out of tomorrow, so it\'s a little smaller.',
    );
    return '$_temp0';
  }

  @override
  String overCycleCard(String date) {
    return 'It happens. This month\'s money is used up. From payday, $date, each day is smaller to cover it.';
  }

  @override
  String overCycleCardMonthEnd(String date) {
    return 'It happens. This month\'s money is used up. From the new month, $date, each day is smaller to cover it.';
  }

  @override
  String overCycleCardWeek(String date) {
    return 'It happens. This week\'s money is used up. From payday, $date, each day is smaller to cover it.';
  }

  @override
  String get safeToSpendThisWeek => 'Safe to spend this week';

  @override
  String todayBarSpent(String amount) {
    return '$amount spent';
  }

  @override
  String todayBarOfShare(String amount) {
    return 'of $amount for today';
  }

  @override
  String weekSpent(String amount) {
    return 'Spent $amount this week';
  }

  @override
  String get weekAllWithin => 'every day within its share';

  @override
  String weekDayOver(String day, String amount) {
    return '$day was $amount over its share';
  }

  @override
  String weekTodayOver(String amount) {
    return 'Today is $amount over its share';
  }

  @override
  String weekMoreDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more days',
      one: 'and 1 more day',
    );
    return '$_temp0';
  }

  @override
  String overShare(String amount) {
    return '$amount over its share';
  }

  @override
  String weekDaySpoken(String day, String amount) {
    return '$day, $amount';
  }

  @override
  String weekTodaySpoken(String amount) {
    return 'Today, $amount so far';
  }

  @override
  String spokenSentences(String first, String second) {
    return '$first. $second';
  }

  @override
  String get showThisWeek => 'show this week';

  @override
  String get showToday => 'show today';

  @override
  String amountOverThisWeek(String amount) {
    return '$amount over this week';
  }

  @override
  String savedYesterday(String amount, String more) {
    return 'Yesterday was $amount under its share, so every day got $more more.';
  }

  @override
  String savedYesterdayOnly(String amount) {
    return 'Yesterday was $amount under its share.';
  }

  @override
  String daysToPayday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days to payday',
      one: '1 day to payday',
    );
    return '$_temp0';
  }

  @override
  String daysLeftInMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left this month',
      one: 'Last day of the month',
    );
    return '$_temp0';
  }

  @override
  String spokenAmount(String amount) {
    return '$amount rupees';
  }

  @override
  String get startupFailed =>
      'hisaab couldn\'t open your data. Close the app and open it again.';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get done => 'Done';

  @override
  String get skip => 'Skip';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get tryAgain => 'Try again';

  @override
  String get couldntSave => 'Couldn\'t save. Try again.';

  @override
  String get separator => ' · ';

  @override
  String spokenPair(String first, String second) {
    return '$first, $second';
  }

  @override
  String get deleteLastDigit =>
      'Delete last digit. Touch and hold to clear all';

  @override
  String get amountCap => 'That\'s the most you can type.';

  @override
  String categoryName(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'food': 'Food',
      'travel': 'Travel',
      'shopping': 'Shopping',
      'bills': 'Bills',
      'fun': 'Fun',
      'health': 'Health',
      'home': 'Home',
      'salary': 'Money in',
      'other_income': 'Other income',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String onboardingProgress(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get incomeQuestion => 'How much money comes in each month?';

  @override
  String get incomeHint =>
      'Pay, business, pension or family money. If it changes, a low month is a safe guess. Paid weekly? Add up a month.';

  @override
  String get startingGuessNote => 'Starting guess';

  @override
  String get incomePrivacy =>
      'What you type stays on this phone. The app never uses the internet.';

  @override
  String dailyPreview(String amount) {
    return 'That\'s about $amount a day';
  }

  @override
  String get dailyPreviewCaption => 'Every day gets its own share';

  @override
  String get paydayQuestion => 'When does it come?';

  @override
  String get paydayHint =>
      'Your month runs from one payday to the next. No fixed day? Pick \"It changes\".';

  @override
  String get payFirstOfMonth => '1st of the month';

  @override
  String get payLastDay => 'Last day of the month';

  @override
  String get payPickDate => 'Pick a date';

  @override
  String get payEveryWeek => 'Every week';

  @override
  String get payItChanges => 'It changes';

  @override
  String get pickPaydayQuestion => 'Which day of the month?';

  @override
  String get pickWeekdayQuestion => 'Which day of the week?';

  @override
  String get billsQuestion => 'Any fixed bills?';

  @override
  String get billsHint =>
      'Same amount, same day, every month. You can add more later in Settings.';

  @override
  String billName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'rent': 'Rent',
      'emi': 'EMI',
      'phone': 'Phone',
      'internet': 'Internet',
      'schoolFees': 'School fees',
      'subscriptions': 'Subscriptions',
      'creditCard': 'Credit card',
      'electricity': 'Electricity',
      'other': 'Bill',
    });
    return '$_temp0';
  }

  @override
  String billAmountQuestion(String bill) {
    return 'How much for $bill each month?';
  }

  @override
  String billDayQuestion(String bill) {
    return 'Which day of the month for $bill?';
  }

  @override
  String billDetail(String amount, int day) {
    return '$amount on day $day';
  }

  @override
  String removeBill(String bill) {
    return 'Delete $bill';
  }

  @override
  String get todayTitle => 'Today';

  @override
  String get todayList => 'Today';

  @override
  String get entryFixedBill => 'Bill';

  @override
  String get lastsTillPayday => 'Lasts till payday';

  @override
  String get lastsTillMonthEnd => 'Lasts till month end';

  @override
  String aboutSpare(String amount) {
    return 'about $amount spare';
  }

  @override
  String runsOutOn(String date) {
    return 'At this pace it runs out on $date';
  }

  @override
  String runsOutOnLower(String date) {
    return 'at this pace it runs out on $date';
  }

  @override
  String get slowDown => 'Slow down';

  @override
  String get shareAlmostUsed => 'today\'s share is almost used';

  @override
  String get overToday => 'Over today';

  @override
  String get stillLasts => 'still lasts till payday';

  @override
  String get stillLastsMonthEnd => 'still lasts till month end';

  @override
  String overBy(String amount) {
    return 'Over by $amount';
  }

  @override
  String newMonthIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'new month in $count days',
      one: 'new month tomorrow',
    );
    return '$_temp0';
  }

  @override
  String paydayIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'payday in $count days',
      one: 'payday tomorrow',
    );
    return '$_temp0';
  }

  @override
  String amountOverToday(String amount) {
    return '$amount over today';
  }

  @override
  String amountOver(String amount) {
    return '$amount over';
  }

  @override
  String eachDayAfter(String amount) {
    return 'From tomorrow: $amount a day';
  }

  @override
  String moreDays(int count) {
    return '+$count';
  }

  @override
  String heroSpoken(String label, String amount, String days, String line) {
    return '$label: $amount. $days. $line.';
  }

  @override
  String get noIncomeTitle => 'Add the money that came in';

  @override
  String get noIncomeBody =>
      'Your daily share starts once there\'s money to share.';

  @override
  String get addMoney => 'Add money';

  @override
  String get emptyToday => 'Nothing spent today. Tap Add when you do.';

  @override
  String entryDeleted(String amount) {
    return '$amount deleted';
  }

  @override
  String get loadFailed => 'Couldn\'t open this.';

  @override
  String gotAmount(String amount) {
    return '+$amount';
  }

  @override
  String get add => 'Add';

  @override
  String get spent => 'Spent';

  @override
  String get got => 'Got';

  @override
  String get moneyOutOrIn => 'Money out or in';

  @override
  String quickAdd(String amount) {
    return '+$amount';
  }

  @override
  String quickAddSpoken(String amount) {
    return 'Add $amount';
  }

  @override
  String leavesForToday(String amount) {
    return 'Leaves $amount for today';
  }

  @override
  String overTodayShare(String amount) {
    return '$amount over today\'s share';
  }

  @override
  String tomorrowShare(String amount) {
    return 'tomorrow\'s share $amount';
  }

  @override
  String get whatWasItFor => 'What was it for?';

  @override
  String get whereFrom => 'Where did it come from?';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get addNote => 'Add a note';

  @override
  String get noteHint => 'A few words';

  @override
  String saveToCategory(String category) {
    return '$category. Save';
  }

  @override
  String get backToAmount => 'Back to amount';

  @override
  String billGoesOut(String bill, String amount, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'tomorrow',
    );
    return '$bill, $amount, due $_temp0';
  }

  @override
  String get dueSoonOpensBill => 'Opens the bill.';

  @override
  String get settingsMoney => 'Money';

  @override
  String get settingsLook => 'Look';

  @override
  String get lookTile => 'Light or dark';

  @override
  String get lookMatchPhone => 'Match phone';

  @override
  String get lookMatchPhoneSemantics =>
      'Match phone, light or dark like your phone';

  @override
  String get lookLight => 'Light';

  @override
  String get lookDark => 'Dark';

  @override
  String get fixedBills => 'Bills';

  @override
  String get fixedBillsHint =>
      'hisaab adds most bills to your spends on their day. If the amount changes, Home asks how much.';

  @override
  String get addBill => 'Add a bill';

  @override
  String get noBills =>
      'No bills added yet. Add rent, EMI or anything that goes out every month.';

  @override
  String get savings => 'Savings';

  @override
  String get savingsHint =>
      'Money you put in on the same day every month, like an RD. hisaab adds it on its day for you. Today\'s share already leaves room for it.';

  @override
  String get addSaving => 'Add a saving';

  @override
  String get noSavings =>
      'No savings added yet. Add an RD, SIP or anything you put in every month.';

  @override
  String savingName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'rd': 'RD',
      'sip': 'SIP',
      'goldScheme': 'Gold scheme',
      'chit': 'Chit',
      'insurance': 'Insurance',
      'schoolFees': 'School fees',
      'festival': 'Festival',
      'other': 'Saving',
    });
    return '$_temp0';
  }

  @override
  String get savingNameQuestion => 'What do you save in?';

  @override
  String get savingNameHint => 'RD, SIP, gold scheme…';

  @override
  String savingAmountQuestion(String saving) {
    return 'How much do you put in $saving each month?';
  }

  @override
  String savingDayQuestion(String saving) {
    return 'Which day of the month for $saving?';
  }

  @override
  String get savingSheetEyebrow => 'Saving';

  @override
  String get deleteSaving => 'Delete saving';

  @override
  String savingSkipped(String saving) {
    return '$saving skipped this month';
  }

  @override
  String savingDeleted(String saving) {
    return '$saving deleted';
  }

  @override
  String savingStampDue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Due in $days days',
      one: 'Due tomorrow',
    );
    return '$_temp0';
  }

  @override
  String savingStampCounted(String date) {
    return 'Put in $date';
  }

  @override
  String get savingStampCountedToday => 'Put in today';

  @override
  String savingNextGoesIn(String date) {
    return 'Next due on $date';
  }

  @override
  String savingSlipSpoken(String saving, String amount, int day) {
    return '$saving, $amount, every month on day $day';
  }

  @override
  String savingGoesIn(String saving, String amount, int days, String weekday) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'on $weekday',
      one: 'tomorrow',
    );
    return '$saving, $amount, due $_temp0';
  }

  @override
  String get dueSoonOpensSaving => 'Opens the saving.';

  @override
  String get entrySaved => 'Saved';

  @override
  String get entryPutInExtra => 'Put in extra';

  @override
  String savedSince(String amount, String month) {
    return '$amount put in since $month';
  }

  @override
  String get putInExtra => 'Put in extra';

  @override
  String get putInQuestion => 'How much extra are you putting in?';

  @override
  String putInEachDayLess(String end, String amount) {
    String _temp0 = intl.Intl.selectLogic(end, {
      'monthEnd': 'Each day till month end gets $amount less',
      'other': 'Each day till payday gets $amount less',
    });
    return '$_temp0';
  }

  @override
  String putInLastDay(String end) {
    String _temp0 = intl.Intl.selectLogic(end, {
      'monthEnd': 'The month ends today.',
      'other': 'Payday\'s tomorrow.',
    });
    return '$_temp0';
  }

  @override
  String get putInNothingLeft => 'Nothing left to put in for now.';

  @override
  String billEveryMonth(int day) {
    return 'Every month on day $day';
  }

  @override
  String billAmountAbout(String amount) {
    return 'about $amount';
  }

  @override
  String billRowSpoken(String bill, String amount, String when) {
    return '$bill, $amount, $when';
  }

  @override
  String get billNameQuestion => 'What\'s the bill called?';

  @override
  String get billNameLabel => 'Name';

  @override
  String get billNameHint => 'Electricity, water, tuition…';

  @override
  String billDeleted(String bill) {
    return '$bill deleted';
  }

  @override
  String get billSheetEyebrow => 'Bill';

  @override
  String billStampDue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Due in $days days',
      one: 'Due tomorrow',
    );
    return '$_temp0';
  }

  @override
  String billStampCounted(String date) {
    return 'Went out $date';
  }

  @override
  String billStampPaid(String date) {
    return 'Paid $date';
  }

  @override
  String get billStampPaidToday => 'Paid today';

  @override
  String get billStampWaiting => 'Waiting';

  @override
  String billWaitingVaries(String date) {
    return 'Went out on $date. Home asks how much.';
  }

  @override
  String billWaitingCard(String date) {
    return 'Was due on $date. Home asks what you paid.';
  }

  @override
  String get billStampCountedToday => 'Went out today';

  @override
  String get billAnswerAmount => 'Amount';

  @override
  String get billAnswerDay => 'Day of the month';

  @override
  String get billAnswerName => 'Name';

  @override
  String get billAnswerIcon => 'Icon';

  @override
  String billChangeSpoken(String answer, String value) {
    return 'Change $answer, $value';
  }

  @override
  String billNextGoesOut(String date) {
    return 'Next due on $date';
  }

  @override
  String get billSaved => 'Changed.';

  @override
  String get deleteBill => 'Delete bill';

  @override
  String get save => 'Save';

  @override
  String billWas(String amount) {
    return 'Was $amount';
  }

  @override
  String billIconQuestion(String bill) {
    return 'Pick an icon for $bill';
  }

  @override
  String billIconFromName(String icon) {
    return 'From the name: $icon';
  }

  @override
  String get billIconNoMatch => 'No icon matches the name';

  @override
  String billNameIconFollows(String icon) {
    return 'Icon from the name: $icon';
  }

  @override
  String billNameIconKept(String icon) {
    return 'Icon stays $icon. Change it on the bill.';
  }

  @override
  String billIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'home': 'Home',
      'power': 'Power',
      'phone': 'Phone',
      'internet': 'Internet',
      'loan': 'Loan',
      'card': 'Card',
      'tv': 'TV & apps',
      'school': 'School',
      'water': 'Water',
      'gas': 'Gas',
      'insurance': 'Insurance',
      'help': 'House help',
      'milk': 'Milk',
      'society': 'Society',
      'car': 'Car',
      'other': 'Bill',
    });
    return '$_temp0';
  }

  @override
  String billSlipSpoken(String bill, String icon, String amount, int day) {
    return '$bill, $icon, $amount, every month on day $day';
  }

  @override
  String get askAiTitle => 'Ask AI';

  @override
  String get askAiQuestion => 'What do you want to know?';

  @override
  String get askGoalReview => 'How did I do?';

  @override
  String get askGoalSave => 'Where can I save?';

  @override
  String get askGoalBudget => 'What should my limits be?';

  @override
  String get askGoalOnTrack => 'Will my money last till payday?';

  @override
  String get askGoalLastsMonth => 'Will my money last the month?';

  @override
  String get askGoalOwn => 'Ask something else';

  @override
  String get askOwnHint => 'Like: can I afford a new phone this month?';

  @override
  String askPeriodThis(String cycle) {
    return '$cycle';
  }

  @override
  String askPeriodThree(String from, String to) {
    return '$from – $to';
  }

  @override
  String askPreviewTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return 'What the AI will see · $_temp0';
  }

  @override
  String get askPrivacyNote => 'Nothing leaves your phone until you share it.';

  @override
  String get askPreviewGrouped =>
      'Older weeks are shown as totals to keep it short.';

  @override
  String get askShowFull => 'Show full text';

  @override
  String get askShowLess => 'Show less';

  @override
  String get askHideNotes => 'Leave out my notes';

  @override
  String get askOpenChatGpt => 'Copy & open ChatGPT';

  @override
  String get askOtherAi => 'Other apps';

  @override
  String get askCopyOnly => 'Copy only';

  @override
  String get askCopiedToast => 'Copied. In the chat, long-press and tap Paste.';

  @override
  String get askPasteNeeded =>
      'ChatGPT will open empty. Long-press the message box and tap Paste.';

  @override
  String askAiCardTitle(String cycle) {
    return 'Ask an AI about $cycle';
  }

  @override
  String get askAiCardNote => 'You\'ll see exactly what it gets.';

  @override
  String billAmountQuestionVaries(String bill) {
    return 'About how much for $bill each month?';
  }

  @override
  String billAmountQuestionCard(String bill) {
    return 'About how much for $bill each month?';
  }

  @override
  String get billCardHint =>
      'Add what you buy on the card on the day you buy it. This bill only reminds you to pay. It isn\'t counted again.';

  @override
  String get billModeRow => 'Kind of bill';

  @override
  String get billModeQuestion => 'What kind of bill is it?';

  @override
  String get billModeFixed => 'Same every month';

  @override
  String get billModeVaries => 'Changes every month';

  @override
  String get billModeCard => 'Credit card';

  @override
  String waitingVariesToday(String bill) {
    return '$bill went out today. How much?';
  }

  @override
  String waitingVariesOn(String bill, String date) {
    return '$bill went out on $date. How much?';
  }

  @override
  String waitingCardToday(String bill) {
    return '$bill bill is due today. How much did you pay?';
  }

  @override
  String waitingCardOn(String bill, String date) {
    return '$bill bill was due on $date. How much did you pay?';
  }

  @override
  String get waitingOpensHint => 'Opens the keypad.';

  @override
  String billGoesOutAbout(String bill, String amount, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'tomorrow',
    );
    return '$bill, about $amount, due $_temp0';
  }

  @override
  String billAmountTitle(String bill, String date) {
    return '$bill · $date';
  }

  @override
  String billAmountLastTime(String amount) {
    return 'Last time $amount';
  }

  @override
  String billAmountYourGuess(String amount) {
    return 'You said about $amount';
  }

  @override
  String get billDidntGoOut => 'Didn\'t go out this month';

  @override
  String billAmountAdded(String bill, String amount) {
    return '$bill $amount added';
  }

  @override
  String billSkipped(String bill) {
    return '$bill skipped this month';
  }

  @override
  String get entryCardPaid => 'Paid, not counted again';

  @override
  String reminderTitleVaries(String bill) {
    return '$bill went out today';
  }

  @override
  String reminderTitleCard(String bill) {
    return '$bill bill is due today';
  }

  @override
  String get reminderText => 'Tap to add how much';

  @override
  String get reminderChannel => 'Bill reminders';

  @override
  String get reminderChannelDescription =>
      'On the day a changing bill or card bill is due';

  @override
  String get nudgeChannel => 'Daily nudge';

  @override
  String get nudgeChannelDescription =>
      'A gentle reminder to add what you usually spend';

  @override
  String nudgeTitle1(String category) {
    return '$category today?';
  }

  @override
  String get nudgeBody1 => 'Tap to add it';

  @override
  String nudgeTitle2(String category) {
    return 'Anything for $category?';
  }

  @override
  String get nudgeBody2 => 'Add it here, it takes a moment';

  @override
  String nudgeTitle3(String category) {
    return 'Did $category come up today?';
  }

  @override
  String get nudgeBody3 => 'Tap to add what you spent';

  @override
  String get nudgeGeneralTitle1 => 'Anything to add today?';

  @override
  String get nudgeGeneralBody1 => 'Tap to add it';

  @override
  String get nudgeGeneralTitle2 => 'Spent anything today?';

  @override
  String get nudgeGeneralBody2 => 'Add it here, it takes a moment';

  @override
  String get nudgeGeneralTitle3 => 'How did today go?';

  @override
  String get nudgeGeneralBody3 => 'Tap to add what you spent';

  @override
  String get remindAskTitle => 'Remind you on the day it\'s due?';

  @override
  String get remindAskYes => 'Remind me';

  @override
  String get remindAskNo => 'Not now';

  @override
  String get remindRefused =>
      'Reminders are off. Home still shows bills that need an amount.';

  @override
  String get nudgeAskTitle => 'Remind you about this each day?';

  @override
  String get nudgeAskYes => 'Remind me';

  @override
  String get nudgeAskNo => 'Not now';

  @override
  String get nudgeRefused =>
      'Allow notifications in your phone\'s settings to turn this on.';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get settingsNudge => 'Daily nudge';

  @override
  String get settingsNudgeHint => 'A gentle reminder when you usually spend';

  @override
  String get settingsNudgeSwitchLabel => 'Daily nudge';

  @override
  String get moneyComingIn => 'Money coming in';

  @override
  String incomeRowMonthly(String amount, int day) {
    return '$amount · on day $day';
  }

  @override
  String incomeRowLastDay(String amount) {
    return '$amount · last day of the month';
  }

  @override
  String incomeRowWeekly(String amount, String weekday) {
    return '$amount · every $weekday';
  }

  @override
  String get incomeRowIrregular => 'Changes each month';

  @override
  String incomeComesOnDay(int day) {
    return 'Comes every month on day $day';
  }

  @override
  String get incomeComesLastDay => 'Comes on the last day of the month';

  @override
  String incomeComesWeekly(String weekday, String amount) {
    return 'Comes every $weekday, about $amount a week';
  }

  @override
  String get incomeAnswerWhen => 'When it comes';

  @override
  String incomeWhenDay(int day) {
    return 'Day $day';
  }

  @override
  String get incomeWhenLastDay => 'Last day';

  @override
  String incomeStampCame(String date) {
    return 'Came $date';
  }

  @override
  String incomeNextPayday(String date) {
    return 'Next payday $date';
  }

  @override
  String incomeFromPayday(String date) {
    return 'From payday, $date.';
  }

  @override
  String incomeStays(String period, String amount) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'This week\'s',
      'other': 'This month\'s',
    });
    return '$_temp0 $amount stays as it came.';
  }

  @override
  String incomeChangeThisToo(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'Change this week too',
      'other': 'Change this month too',
    });
    return '$_temp0';
  }

  @override
  String incomeNowIs(String period, String amount) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'This week\'s',
      'other': 'This month\'s',
    });
    return '$_temp0 pay is now $amount.';
  }

  @override
  String get incomeIrregularEvery => 'Each month runs from the 1st';

  @override
  String get incomeIrregularFoot =>
      'Add money when it comes. Tap Add, then Got.';

  @override
  String incomeSlipSpoken(String amount, String when) {
    return 'Money coming in, $amount, $when';
  }

  @override
  String incomeLastsTill(String date) {
    return 'This money lasts till $date.';
  }

  @override
  String incomeLastsDays(int days, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'That\'s $days days, about $amount a day.',
      one: 'That\'s 1 day, about $amount a day.',
    );
    return '$_temp0';
  }

  @override
  String incomeWhenSpoken(String value) {
    return 'Change When it comes, $value';
  }

  @override
  String incomeComesEvery(String weekday) {
    return 'Comes every $weekday';
  }

  @override
  String get settingsYourHisaab => 'Your hisaab';

  @override
  String get backUpRow => 'Back up';

  @override
  String backUpLast(String date) {
    return 'Last backed up $date';
  }

  @override
  String get backUpToday => 'Backed up today';

  @override
  String get backUpNever => 'Not backed up yet';

  @override
  String get backUpBusy => 'Backing up…';

  @override
  String get backUpNoLock =>
      'The backup file has no password. Anyone who has it can read your entries and notes, so keep it safe.';

  @override
  String backUpDone(String fileName) {
    return 'Backed up as $fileName';
  }

  @override
  String get backUpDoneNoName => 'Backed up';

  @override
  String get backUpFailed => 'Couldn\'t back up there. Try another folder.';

  @override
  String get backUpReadFailed =>
      'Couldn\'t make the backup. Nothing changed. Try again.';

  @override
  String get restoreRow => 'Restore';

  @override
  String get restoreRowHint => 'Bring back from a backup file';

  @override
  String get restoreChecking => 'Checking the backup…';

  @override
  String get restoreRevertRow => 'Undo restore';

  @override
  String restoreRevertHint(String date) {
    return 'Go back to what you had before $date';
  }

  @override
  String restoreRevertLoses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count entries added since will go.',
      one: 'The 1 entry added since will go.',
    );
    return '$_temp0';
  }

  @override
  String get restoreNotBackup =>
      'That\'s not a hisaab backup. Pick a file whose name starts with hisaab-backup.';

  @override
  String get restoreBroken =>
      'This backup can\'t be opened. It may be cut short. Try another copy.';

  @override
  String get restoreNewer =>
      'This backup is from a newer hisaab. Update hisaab from Play Store, then try again.';

  @override
  String get restoreOpenFailed =>
      'Couldn\'t open that file. Try again or pick another.';

  @override
  String get restoreConfirmTitle => 'Replace with this backup?';

  @override
  String restoreConfirmFrom(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Made on $date, with $count entries.',
      one: 'Made on $date, with 1 entry.',
      zero: 'Made on $date, with no entries.',
    );
    return '$_temp0';
  }

  @override
  String restoreConfirmReplaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'It replaces everything on this phone now, including $count entries. You can undo right after.',
      one: 'It replaces everything on this phone now, including 1 entry. You can undo right after.',
      zero:
          'It replaces everything on this phone now. You can undo right after.',
    );
    return '$_temp0';
  }

  @override
  String get restoreConfirmYes => 'Replace';

  @override
  String get restoreConfirmNo => 'Keep what\'s here';

  @override
  String get restoreWorking => 'Bringing back your hisaab…';

  @override
  String restoreDone(String date) {
    return 'Backup from $date restored';
  }

  @override
  String get restoreUndone => 'Back to what you had before';

  @override
  String get restoreFailed => 'Couldn\'t restore. Nothing changed. Try again.';

  @override
  String get restoreUndoFailed =>
      'Couldn\'t go back. The backup is still in use.';

  @override
  String get restoreLink => 'Restore a backup';

  @override
  String get restoreLinkSpoken => 'Restore a backup from another phone';

  @override
  String get startedFreshNote =>
      'hisaab couldn\'t read the data saved on this phone, so it has started fresh. Have a backup? Restore it to get everything back.';

  @override
  String get deleteAllRow => 'Delete everything';

  @override
  String get deleteAllRowHint => 'Clear it all and start again';

  @override
  String get deleteAllTitle => 'Delete everything';

  @override
  String get deleteAllLead =>
      'This clears hisaab on this phone. It opens again at the first step, like new.';

  @override
  String get deleteAllListTitle => 'This goes:';

  @override
  String get deleteAllItemEntries => 'Every entry you added';

  @override
  String get deleteAllItemIncome => 'Money coming in';

  @override
  String get deleteAllItemBills => 'Bills and their reminders';

  @override
  String get deleteAllItemSavings => 'Savings';

  @override
  String get deleteAllItemCategories => 'Categories you added or changed';

  @override
  String get deleteAllItemSettings => 'Look and your other settings';

  @override
  String get deleteAllNoUndo =>
      'Once it\'s deleted, there\'s no getting it back.';

  @override
  String get deleteAllStays => 'Backup files you made stay where you put them.';

  @override
  String get deleteAllPhoneSafe =>
      'Only hisaab is cleared. Your phone and other apps stay as they are.';

  @override
  String get deleteAllNoBackup =>
      'Not backed up yet. Back up first to keep a copy.';

  @override
  String get deleteAllBackUpFirst => 'Back up first';

  @override
  String get deleteAllHold => 'Hold to delete everything';

  @override
  String get deleteAllHoldFull => 'Let go to delete';

  @override
  String get deleteAllHoldCaption => 'Press and hold to delete.';

  @override
  String get deleteAllHoldShort => 'Keep holding till it fills up.';

  @override
  String get deleteAllHoldSpoken => 'Delete everything in hisaab';

  @override
  String get deleteAllHoldArmed => 'Double-tap again to delete everything';

  @override
  String get deleteAllHoldHint => 'Double-tap twice to delete';

  @override
  String get deleteAllUndo => 'Undo';

  @override
  String deleteAllUndoCaption(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Deleting in $seconds seconds. Tap Undo to stop.',
      one: 'Deleting in 1 second. Tap Undo to stop.',
    );
    return '$_temp0';
  }

  @override
  String get deleteAllUndoSpoken => 'Undo. Keep everything';

  @override
  String deleteAllUndoAnnounced(int seconds) {
    return 'Deleting everything in $seconds seconds. Double-tap to undo.';
  }

  @override
  String get deleteAllUndone => 'Stopped. Nothing was deleted.';

  @override
  String get deleteAllWorking => 'Deleting…';

  @override
  String get deleteAllDoneSpoken =>
      'Everything deleted. hisaab is starting again.';

  @override
  String get deleteAllFailed => 'Couldn\'t delete. Nothing changed. Try again.';

  @override
  String get newCategory => 'New category';

  @override
  String get ownCategoriesRule => 'Your own';

  @override
  String ownCategoriesFull(int max) {
    return '$max of your own is the most. Hide one in Settings to make room.';
  }

  @override
  String get moreCategoriesTile => 'More';

  @override
  String moreCategoriesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'More categories, $count more',
      zero: 'More categories',
    );
    return '$_temp0';
  }

  @override
  String get backToCategories => 'Back to categories';

  @override
  String get moreNameHint => 'Type a name';

  @override
  String get moreNameLabel => 'Type a name to find or make a category';

  @override
  String wordIsInCategory(String word, String category) {
    return '$word is in $category';
  }

  @override
  String get newCategoryQuestion => 'What\'s it called?';

  @override
  String get newCategoryHint => 'Petrol, kids, gym…';

  @override
  String get newCategoryFieldLabel => 'Name for the new category';

  @override
  String categoryIconFromName(String icon) {
    return 'Icon from the name: $icon';
  }

  @override
  String categoryIconPicked(String icon) {
    return 'Icon: $icon';
  }

  @override
  String get categoryIconNoMatch => 'Icon: Tag. No match yet';

  @override
  String get categoryIconWaiting => 'The name picks an icon';

  @override
  String get changeIcon => 'Change';

  @override
  String categoryIconSemantics(String icon) {
    return 'Icon, $icon. Double tap to change';
  }

  @override
  String categoryExists(String name) {
    return 'You have $name already. It saves there.';
  }

  @override
  String categoryComesBack(String name) {
    return 'You hid $name. Saving brings it back.';
  }

  @override
  String saveInCategory(String name) {
    return 'Save in $name';
  }

  @override
  String pickIconFor(String name) {
    return 'Pick an icon for $name';
  }

  @override
  String categoryIconFromNameShort(String icon) {
    return 'From the name: $icon';
  }

  @override
  String categoryIconName(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'groceries': 'Groceries',
      'vegetables': 'Vegetables',
      'fruit': 'Fruit',
      'milk': 'Milk',
      'chai': 'Chai',
      'coffee': 'Coffee',
      'snacks': 'Snacks',
      'eating_out': 'Eating out',
      'cigarettes': 'Cigarettes',
      'beer': 'Beer',
      'cold_drink': 'Cold drink',
      'drinks': 'Drinks',
      'sweets': 'Sweets',
      'gaming': 'Gaming',
      'cards': 'Cards',
      'lottery': 'Lottery',
      'paan': 'Paan',
      'hookah': 'Hookah',
      'fuel': 'Fuel',
      'auto': 'Auto',
      'cab': 'Cab',
      'bike': 'Bike',
      'car': 'Car',
      'metro': 'Metro',
      'train': 'Train',
      'parking': 'Parking',
      'trip': 'Trip',
      'kids': 'Kids',
      'school': 'School',
      'family': 'Family',
      'pet': 'Pet',
      'cleaning': 'Cleaning',
      'laundry': 'Laundry',
      'repair': 'Repair',
      'plants': 'Plants',
      'medicine': 'Medicine',
      'gym': 'Gym',
      'yoga': 'Yoga',
      'salon': 'Salon',
      'prayer': 'Prayer',
      'giving': 'Giving',
      'gift': 'Gift',
      'wedding': 'Wedding',
      'clothes': 'Clothes',
      'shoes': 'Shoes',
      'jewellery': 'Jewellery',
      'phone': 'Phone',
      'recharge': 'Recharge',
      'movies': 'Movies',
      'books': 'Books',
      'other': 'Tag',
    });
    return '$_temp0';
  }

  @override
  String categoryIconGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'food': 'Food and drink',
      'habits': 'Treats and habits',
      'around': 'Getting around',
      'home': 'Home and family',
      'care': 'Care and giving',
      'other': 'Things and fun',
    });
    return '$_temp0';
  }

  @override
  String get settingsCategories => 'Categories';

  @override
  String categoriesOwnCount(int count, int max) {
    return '$count of $max';
  }

  @override
  String get addCategory => 'Add a category';

  @override
  String get categoriesSpending => 'Spending';

  @override
  String get categoriesSpendingHint =>
      'These 8 keep their places. Rename one or change its icon.';

  @override
  String get categoriesMoneyIn => 'Money in';

  @override
  String get categoryBuiltIn => 'Built in';

  @override
  String get categoryNameRow => 'Name';

  @override
  String get categoryIconRow => 'Icon';

  @override
  String hideCategory(String name) {
    return 'Hide $name';
  }

  @override
  String get hideCategoryNote =>
      'Its entries stay in Spends. It leaves the Add tray.';

  @override
  String builtInRenamedNote(String name) {
    return 'Built in as $name. The new name shows on its past entries too.';
  }

  @override
  String get builtInNote =>
      'Built in. You can rename it or change its icon. It always keeps its place.';

  @override
  String categoryHidden(String name) {
    return '$name hidden';
  }

  @override
  String get renameCategoryQuestion => 'What should it be called?';

  @override
  String addCategoryKey(String name) {
    return 'Add $name';
  }

  @override
  String bringBackCategory(String name) {
    return 'Bring back $name';
  }

  @override
  String get categoryNameTaken => 'Another category is already called that.';

  @override
  String get categoryNameInvalid =>
      'Use 1 to 16 letters, and not Savings or Card bill.';

  @override
  String builtInAs(String name) {
    return 'Built in as $name';
  }

  @override
  String get usualTag => 'your usual';

  @override
  String usualSuggestionSpoken(String category, String amount) {
    return 'Add $category, $amount, your usual';
  }

  @override
  String usualAdded(String amount, String category) {
    return 'Added $amount to $category';
  }

  @override
  String get usualRowTitle => 'Your usual';

  @override
  String usualRowDetail(String amount, String days, String time) {
    String _temp0 = intl.Intl.selectLogic(days, {
      'weekdays': 'weekdays around',
      'weekends': 'weekends around',
      'other': 'around',
    });
    return '$amount, $_temp0 $time';
  }

  @override
  String get usualForget => 'Forget';

  @override
  String usualForgetSpoken(String category) {
    return 'Forget your usual $category';
  }

  @override
  String get usualForgotten => 'Forgotten';

  @override
  String get usualHow => 'Worked out on this phone from what you add.';

  @override
  String get widgetLeftToday => 'left today';

  @override
  String get widgetAddSpoken => 'Add a spend';

  @override
  String get widgetSetUp => 'Set up';

  @override
  String get widgetSetUpBody =>
      'Set up hisaab to see what\'s safe to spend today.';

  @override
  String get widgetStale => 'Open hisaab to update';

  @override
  String widgetDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String widgetDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get widgetName => 'hisaab';

  @override
  String get widgetDescription => 'What\'s safe to spend today, and an Add key';

  @override
  String get tileAddSpend => 'Add a spend';

  @override
  String get shortcutAddSpend => 'Add a spend';

  @override
  String get shortcutAfford => 'Can I afford it?';

  @override
  String get settingsShortcuts => 'Shortcuts';

  @override
  String get settingsAddWidget => 'Add a widget';

  @override
  String get settingsAddWidgetHint =>
      'See what\'s safe to spend from your home screen';

  @override
  String get settingsAddTile => 'Add to quick settings';

  @override
  String get settingsAddTileHint => 'Add a spend from the pull-down';

  @override
  String savingSetAside(String amount) {
    return '$amount set aside';
  }

  @override
  String savingsStillSetAside(int left, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$amount still set aside',
      zero: 'Nothing is set aside now.',
    );
    return '$_temp0';
  }

  @override
  String get savingUsedAction => 'Used some of it';

  @override
  String get savingUsedHint => 'Paid the cost from this? Tap Used some of it.';

  @override
  String savingUsedQuestion(String saving) {
    return 'How much did you use from $saving?';
  }

  @override
  String get savingUsedAll => 'All of it';

  @override
  String savingUsedSetAside(String amount) {
    return '$amount is set aside.';
  }

  @override
  String savingUsedLeft(int left, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$amount will still be set aside.',
      zero: 'Nothing will be set aside.',
    );
    return '$_temp0';
  }

  @override
  String get savingUsedSame => 'Your daily number doesn\'t change.';

  @override
  String get savingUsedCap =>
      'That\'s all you have set aside. Add the rest as a spend.';

  @override
  String get savingUsedNothing => 'Nothing is set aside to use.';

  @override
  String get typeAmountFirst => 'Type an amount first.';

  @override
  String get savingYearlyCaption =>
      'Paid once a year? Each month, put in the cost divided by 12.';

  @override
  String get savingYearlyUsedHint => 'When you pay it, tap Used some of it.';

  @override
  String savingUsedDone(String saving, String amount) {
    return '$saving: $amount used';
  }

  @override
  String savingDeletedKeeps(String saving) {
    return '$saving deleted. What you put in stays in your history.';
  }

  @override
  String get entryUsed => 'Used from savings';

  @override
  String entryUsedSpoken(String saving, String amount) {
    return '$saving. Used from savings $amount.';
  }

  @override
  String get entryUsedDetail => 'Paid from what you set aside.';

  @override
  String missedLogTitle(String category) {
    return 'Spent on $category today?';
  }

  @override
  String missedLogBody(String time) {
    return 'Usually around $time.';
  }

  @override
  String get fixMyNumber => 'Fix my number';

  @override
  String get fixSettingsDetail => 'When the number on Home looks wrong.';

  @override
  String fixInstallTitle(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'this week',
      'other': 'this month',
    });
    return 'Already spent some $_temp0?';
  }

  @override
  String get fixTitle => 'How much money do you have left?';

  @override
  String get fixHelper =>
      'Bank and cash together. Leave out money you set aside.';

  @override
  String fixPreviewBase(String amount) {
    return 'hisaab thought $amount.';
  }

  @override
  String get fixPreviewBaseNothing => 'hisaab thought nothing was left.';

  @override
  String fixPreviewBaseShort(String amount) {
    return 'hisaab thought you were $amount short.';
  }

  @override
  String fixPreviewLess(String gap, int perDay, String perDayAmount) {
    String _temp0 = intl.Intl.pluralLogic(
      perDay,
      locale: localeName,
      other: 'Each day gets about $perDayAmount less.',
      zero: 'Each day stays about the same.',
    );
    return 'That\'s $gap less. $_temp0';
  }

  @override
  String fixPreviewMore(String gap, int perDay, String perDayAmount) {
    String _temp0 = intl.Intl.pluralLogic(
      perDay,
      locale: localeName,
      other: 'Each day gets about $perDayAmount more.',
      zero: 'Each day stays about the same.',
    );
    return 'That\'s $gap more. $_temp0';
  }

  @override
  String fixPreviewLessShort(String gap, String short) {
    return 'That\'s $gap less, and $short short of what\'s still due.';
  }

  @override
  String fixPreviewLessLastDay(String gap) {
    return 'That\'s $gap less. Today takes all of it.';
  }

  @override
  String fixPreviewMoreLastDay(String gap) {
    return 'That\'s $gap more. Today gets all of it.';
  }

  @override
  String fixPreviewLessOverToday(String gap, String over) {
    return 'That\'s $gap less. Today is $over over its share.';
  }

  @override
  String get fixPreviewEqual => 'That matches. Nothing to fix.';

  @override
  String get fixPreviewClose => 'That\'s close enough. Nothing to fix.';

  @override
  String fixPreviewBig(String gap) {
    return 'That\'s $gap more. One question first.';
  }

  @override
  String fixLiveLess(String gap) {
    return '$gap less.';
  }

  @override
  String fixLiveMore(String gap) {
    return '$gap more.';
  }

  @override
  String get fixAction => 'Fix it';

  @override
  String get fixActionHintNothing => 'Nothing to fix.';

  @override
  String get fixSavingSpoken => 'Saving';

  @override
  String get fixLoadFailed => 'Couldn\'t check your number.';

  @override
  String get fixNoticeChanged => 'Things changed. Check the new amount.';

  @override
  String fixGuardQuestion(String gap) {
    return 'That\'s $gap more. Is all of it money you can spend?';
  }

  @override
  String get fixGuardNo => 'No, some is set aside';

  @override
  String fixGuardYes(String gap) {
    return 'Yes, add $gap';
  }

  @override
  String get fixNoticeCountOnly => 'Type it again without money you set aside.';

  @override
  String fixDone(String amount) {
    return 'Fixed. Safe to spend today: $amount.';
  }

  @override
  String get undone => 'Undone.';

  @override
  String get entryNotLogged => 'Not logged';

  @override
  String notLoggedRow(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'got': 'Got',
      'other': 'Spent',
    });
    return '$_temp0';
  }

  @override
  String notLoggedRowSpoken(String direction, String amount) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'got': 'Got',
      'other': 'Spent',
    });
    return 'Not logged. $_temp0 $amount.';
  }

  @override
  String get notLoggedDetail => 'Added when you fixed your number.';

  @override
  String spendsPartSpent(String amount) {
    return 'Spent $amount';
  }

  @override
  String spendsPartSaved(String amount) {
    return 'Saved $amount';
  }

  @override
  String spendsPartNotLogged(String amount) {
    return 'Not logged $amount';
  }

  @override
  String spendsPartNotLoggedSpoken(String amount) {
    return 'Not logged, spent $amount';
  }

  @override
  String get storyCardEyebrow => 'Your month';

  @override
  String storyLeftOver(String amount) {
    return '$amount left over';
  }

  @override
  String storyMoreThanCameIn(String amount) {
    return '$amount more than came in';
  }

  @override
  String storySpentOnly(String amount) {
    return '$amount spent';
  }

  @override
  String get storyCardAction => 'See the story';

  @override
  String storyCardSpoken(String cycle, String headline) {
    return 'Your $cycle story. $headline.';
  }

  @override
  String storyRowDone(String cycle) {
    return '$cycle is done.';
  }

  @override
  String get storyRowAction => 'See your month';

  @override
  String storyProgress(String cycle, int page, int total) {
    return '$cycle · $page of $total';
  }

  @override
  String get storyNextPage => 'Next page';

  @override
  String get storyPreviousPage => 'Previous page';

  @override
  String storyMonthSpan(String first, String last, int days) {
    return '$first – $last · $days days';
  }

  @override
  String storyMonthEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get storyTapHint => 'Tap to go on';

  @override
  String get storyKeptEyebrow => 'You spent';

  @override
  String storyKeptOf(String amount) {
    return 'of $amount that came in';
  }

  @override
  String storySavedLine(String amount) {
    return 'and $amount saved';
  }

  @override
  String get storyKeyBills => 'Bills';

  @override
  String get storyKeyEveryday => 'Everyday';

  @override
  String get storyKeyNotLogged => 'Not logged';

  @override
  String get storyKeySaved => 'Saved';

  @override
  String get storyKeyLeftOver => 'Left over';

  @override
  String get storyKeyMoreThanCameIn => 'More than came in';

  @override
  String get storyWhereEyebrow => 'Where it went';

  @override
  String storyMostWent(String category) {
    return 'The most went on $category';
  }

  @override
  String get storyDaysEyebrow => 'Your days';

  @override
  String storyBiggestDay(String date) {
    return 'Biggest day: $date';
  }

  @override
  String storyBiggestDayDetail(String amount, String what) {
    return '$amount · $what';
  }

  @override
  String storyQuietDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days with nothing spent.',
      one: '1 day with nothing spent.',
      zero: 'No day went without spending.',
    );
    return '$_temp0';
  }

  @override
  String storyWeekday(int count, String weekday, String amount) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      'monday': 'Mondays',
      'tuesday': 'Tuesdays',
      'wednesday': 'Wednesdays',
      'thursday': 'Thursdays',
      'friday': 'Fridays',
      'saturday': 'Saturdays',
      'other': 'Sundays',
    });
    return 'Your $count $_temp0 came to $amount.';
  }

  @override
  String storyDaysKeyShare(String amount) {
    return 'Bills aren\'t in the days. The dotted line is a day\'s share ($amount); dark bars went past it.';
  }

  @override
  String get storyDaysKeyNoShare => 'Bills aren\'t in the days.';

  @override
  String storyAgainstEyebrow(String cycle) {
    return 'Against $cycle';
  }

  @override
  String storyChangeLess(String amount, String cycle) {
    return '$amount less than $cycle';
  }

  @override
  String storyChangeMore(String amount, String cycle) {
    return '$amount more than $cycle';
  }

  @override
  String storyChangeSame(String cycle) {
    return 'The same as $cycle';
  }

  @override
  String storyPreviousSpent(String cycle, String amount) {
    return '$cycle spent $amount';
  }

  @override
  String storyMoveLess(String amount) {
    return '$amount less';
  }

  @override
  String storyMoveMore(String amount) {
    return '$amount more';
  }

  @override
  String storyEndEyebrow(String cycle) {
    return 'That was $cycle';
  }

  @override
  String get storyKeySpent => 'Spent';

  @override
  String spendsCompareInCycle(String cycle) {
    return 'in $cycle';
  }

  @override
  String get spendsCompareWeekBefore => 'the week before';

  @override
  String spendsCompareNow(String dir, String amount, String previous) {
    String _temp0 = intl.Intl.selectLogic(dir, {
      'less': '$amount less than by this day $previous.',
      'more': '$amount more than by this day $previous.',
      'other': 'Same as by this day $previous.',
    });
    return '$_temp0';
  }

  @override
  String spendsCompareDone(String dir, String amount, String previous) {
    String _temp0 = intl.Intl.selectLogic(dir, {
      'less': '$amount less than $previous.',
      'more': '$amount more than $previous.',
      'other': 'Same as $previous.',
    });
    return '$_temp0';
  }

  @override
  String spendsSplitTitle(String amount) {
    return 'Money in $amount';
  }

  @override
  String spendsSplitNotSpentYet(String amount) {
    return '$amount not spent yet';
  }

  @override
  String get spendsSplitNoneNow => 'All of it is spent or saved.';

  @override
  String get spendsSplitNoneDone => 'Nothing left over.';

  @override
  String spendsSplitSaved(String amount) {
    return 'And $amount saved.';
  }

  @override
  String spendsSplitIncludesSaved(String amount) {
    return 'That includes $amount saved.';
  }

  @override
  String spendsCarriedIn(String amount, String cycle) {
    return '$amount carried in from $cycle.';
  }

  @override
  String spendsCarriedShort(String amount, String cycle) {
    return '$amount short, carried in from $cycle.';
  }

  @override
  String get spendsSplitNote => 'Everyday is all spending except bills.';

  @override
  String spendsSplitNoteNotLogged(String amount) {
    return 'Everyday is all spending except bills, including $amount not logged.';
  }

  @override
  String spendsSplitNoIncomeTitle(String when, String unit, String cycle) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'week': 'week',
      'other': 'month',
    });
    String _temp1 = intl.Intl.selectLogic(when, {
      'now': 'Spending this $_temp0',
      'other': 'Spending in $cycle',
    });
    return '$_temp1';
  }

  @override
  String get spendsSplitNoIncomeBody =>
      'Add the money coming in to see how it splits.';

  @override
  String get spendsSplitNoIncomeAction => 'Add money coming in';

  @override
  String spendsSplitSpokenOf(String answer, String amount) {
    return '$answer of $amount.';
  }

  @override
  String spendsSpokenPart(String label, String amount) {
    return '$label $amount.';
  }

  @override
  String spendsWhereHeadline(String category) {
    return 'The most went on $category.';
  }

  @override
  String spendsWhereHeadlineAll(String category) {
    return 'All of it went on $category.';
  }

  @override
  String spendsRowChange(String dir, String amount, String previous) {
    String _temp0 = intl.Intl.selectLogic(dir, {
      'less': '$amount less than $previous',
      'more': '$amount more than $previous',
      'other': 'Same as $previous',
    });
    return '$_temp0';
  }

  @override
  String spendsTopCaption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Biggest 3 of $count',
      two: 'Both entries',
      one: 'Only entry',
    );
    return '$_temp0';
  }

  @override
  String get spendsTopCaptionAllThree => 'All 3 entries';

  @override
  String get spendsTopNoNote => 'No note';

  @override
  String spendsTopEntrySpoken(String label, String date, String amount) {
    return '$label, $date, $amount';
  }

  @override
  String get spendsRowOpenHint => 'Show biggest entries';

  @override
  String get spendsRowCloseHint => 'Hide biggest entries';

  @override
  String spendsStripTitle(String unit, int count) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'week': 'Last $count weeks',
      'other': 'Last $count months',
    });
    return '$_temp0';
  }

  @override
  String spendsStripLeftSome(String unit, int left, int count) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'week': 'Money was left over in $left of the last $count weeks.',
      'other': 'Money was left over in $left of the last $count months.',
    });
    return '$_temp0';
  }

  @override
  String spendsStripLeftNone(String unit, int count) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'week': 'Nothing was left over in the last $count weeks.',
      'other': 'Nothing was left over in the last $count months.',
    });
    return '$_temp0';
  }

  @override
  String spendsStripLeftAll(String unit, int count) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'week': 'Money was left over in all $count weeks.',
      'other': 'Money was left over in all $count months.',
    });
    return '$_temp0';
  }

  @override
  String spendsStripLeftBoth(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'week': 'Money was left over in both weeks.',
      'other': 'Money was left over in both months.',
    });
    return '$_temp0';
  }

  @override
  String get spendsStripKey => 'Dark is spent. Outline is saved.';

  @override
  String spendsStripMoneyIn(String amount) {
    return 'Money in $amount';
  }

  @override
  String spendsStripSoFar(String cycle) {
    return '$cycle so far';
  }

  @override
  String spendsStripReadSpentSaved(String cycle, String spent, String saved) {
    return '$cycle: spent $spent, saved $saved.';
  }

  @override
  String spendsStripReadSpent(String cycle, String spent) {
    return '$cycle: spent $spent.';
  }

  @override
  String spendsStripReadNone(String cycle) {
    return '$cycle: nothing spent or saved.';
  }

  @override
  String spendsStripDaysToGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days to go.',
      one: '1 day to go.',
      zero: 'Last day.',
    );
    return '$_temp0';
  }

  @override
  String get spendsStripOpen => 'Open';

  @override
  String get savingTargetLabel => 'Saving up to';

  @override
  String get savingTargetNotSet => 'Not set';

  @override
  String savingTargetRowSet(String amount) {
    return 'Change saving up to, $amount';
  }

  @override
  String get savingTargetRowNotSet => 'Set saving up to. Not set yet.';

  @override
  String get savingTargetQuestion => 'How much are you saving up to?';

  @override
  String get savingTargetBlank => 'Type the amount you want to reach.';

  @override
  String savingTargetLive(String monthly, String month) {
    return 'At $monthly a month, done by $month.';
  }

  @override
  String savingTargetLiveSpoken(String monthly, String month) {
    return 'At $monthly a month, done by $month.';
  }

  @override
  String savingTargetLiveFar(String monthly) {
    return 'At $monthly a month, that is over 10 years to go.';
  }

  @override
  String savingTargetLiveFarSpoken(String monthly) {
    return 'At $monthly a month, that is over 10 years to go.';
  }

  @override
  String get savingTargetLiveReached => 'You\'ve already set aside that much.';

  @override
  String savingTargetDayUp(String amount) {
    return 'Your daily number goes up by $amount.';
  }

  @override
  String savingTargetDayUpSpoken(String amount) {
    return 'Your daily number goes up by $amount.';
  }

  @override
  String savingTargetDayDown(String amount) {
    return 'Your daily number goes down by $amount.';
  }

  @override
  String savingTargetDayDownSpoken(String amount) {
    return 'Your daily number goes down by $amount.';
  }

  @override
  String get savingTargetClear => 'Clear';

  @override
  String get savingTargetClearSpoken => 'Clear saving up to';

  @override
  String savingTargetEstimate(String amount, String month) {
    return '$amount set aside · done by $month';
  }

  @override
  String savingTargetEstimateNone(String target, String month) {
    return 'Up to $target · done by $month';
  }

  @override
  String savingTargetReached(String amount, String target) {
    return '$amount set aside · reached $target';
  }

  @override
  String savingTargetFar(String amount) {
    return '$amount set aside · over 10 years to go';
  }

  @override
  String savingTargetFarNone(String target) {
    return 'Up to $target · over 10 years to go';
  }

  @override
  String savingTargetEstimateSpoken(String amount, String month) {
    return '$amount set aside, done by $month';
  }

  @override
  String savingTargetEstimateNoneSpoken(String target, String month) {
    return 'Up to $target, done by $month';
  }

  @override
  String savingTargetReachedSpoken(String amount, String target) {
    return '$amount set aside, reached $target';
  }

  @override
  String savingTargetFarSpoken(String amount) {
    return '$amount set aside, over 10 years to go';
  }

  @override
  String savingTargetFarNoneSpoken(String target) {
    return 'Up to $target, over 10 years to go';
  }

  @override
  String get savingBoughtIt => 'I bought it';

  @override
  String get savingKeepSaving => 'Keep saving';

  @override
  String savingBoughtSnack(String amount, String saving) {
    return 'Used $amount from $saving';
  }

  @override
  String savingReachedLine(String saving, String target) {
    return '$saving reached $target.';
  }

  @override
  String savingReachedLineSpoken(String saving, String target) {
    return '$saving reached $target.';
  }

  @override
  String get affordTitle => 'Can I afford it?';

  @override
  String get affordCardNote => 'Check a big buy';

  @override
  String affordHeading(String name, String price) {
    return '$name · $price';
  }

  @override
  String affordHeadingSpoken(String name, String price) {
    return '$name, $price';
  }

  @override
  String get affordItemQuestion => 'What do you want to buy?';

  @override
  String get affordNameLabel => 'What is it called?';

  @override
  String get affordPriceLabel => 'How much it costs';

  @override
  String get affordHaveQuestion => 'Saved anything for it already?';

  @override
  String get affordNothingYet => 'Nothing yet';

  @override
  String get affordHaveYes => 'Yes';

  @override
  String get affordHaveHint =>
      'Money set aside for this. hisaab counts what\'s spare at payday.';

  @override
  String get affordSeeAnswer => 'See the answer';

  @override
  String get affordFromSavingsVerdict => 'Yes, you can.';

  @override
  String affordFromSavingsLine(String have) {
    return 'Pay it from the $have you\'ve saved.';
  }

  @override
  String affordFromCarryLine(String kind, String have, String rest) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'none': 'Pay it from what\'s spare at payday, at this pace.',
      'other':
          'Use your $have and $rest from what\'s spare at payday, at this pace.',
    });
    return '$_temp0';
  }

  @override
  String get affordWithCardVerdict => 'Yes, without a loan.';

  @override
  String affordWithCardLine(
    String spare,
    String have,
    String rest,
    String need,
  ) {
    String _temp0 = intl.Intl.selectLogic(spare, {
      'yes':
          'Use your $have and $rest from what\'s spare at payday, and put $need on the card.',
      'other': 'Use your $have and put $need on the card.',
    });
    return '$_temp0 Add $need when you pay the card bill.';
  }

  @override
  String affordCardOnlyLine(String spare, String rest, String need) {
    String _temp0 = intl.Intl.selectLogic(spare, {
      'yes':
          'Use $rest from what\'s spare at payday and put $need on the card.',
      'other': 'Put $need on the card.',
    });
    return '$_temp0 Add $need when you pay the card bill.';
  }

  @override
  String affordWithCardDays(String perDay) {
    return 'Your days stay at about $perDay.';
  }

  @override
  String get affordNotYetVerdict => 'Not yet.';

  @override
  String affordSaveUpLine(String spare, String month) {
    return 'Save $spare a month and it\'s yours by $month.';
  }

  @override
  String affordSaveUpFarLine(String spare) {
    return 'Save $spare a month. It would take over 10 years.';
  }

  @override
  String affordSaveUpDays(String saving, String usually) {
    return 'That\'s about $saving a day for now, instead of $usually.';
  }

  @override
  String get affordDaysFullLine =>
      'Your usual days already use your monthly money.';

  @override
  String get affordTooEarlyVerdict => 'Ask again after payday.';

  @override
  String affordStartSaving(String amount) {
    return 'Start saving $amount a month';
  }

  @override
  String get affordOkay => 'Okay';

  @override
  String affordBreathingSpace(String usual) {
    return 'The line is your breathing space: usual $usual a day + 20%.';
  }

  @override
  String get affordBarUsually => 'Usually';

  @override
  String get affordBarWithThis => 'With this buy';

  @override
  String affordBarSpoken(String label, String perDay) {
    return '$label, $perDay a day';
  }

  @override
  String get affordOtherWays => 'Other ways';

  @override
  String get affordWayFromSavings => 'From savings';

  @override
  String get affordWayCard => 'Savings, then the card';

  @override
  String get affordWaySaveUp => 'Save up';

  @override
  String affordWaySuggested(String way) {
    return '$way · suggested';
  }

  @override
  String affordWayCovered(String have) {
    return 'Covered. $have saved for it.';
  }

  @override
  String affordWayCoveredWithSpare(String rest) {
    return 'Covered, with $rest spare at payday.';
  }

  @override
  String affordWayShort(String have, String need, String spare) {
    String _temp0 = intl.Intl.selectLogic(spare, {
      'yes': ', after what\'s spare at payday',
      'other': '',
    });
    return '$have saved. Short by $need$_temp0.';
  }

  @override
  String affordWayNothingSaved(String need, String spare) {
    String _temp0 = intl.Intl.selectLogic(spare, {
      'yes': ', after what\'s spare at payday',
      'other': '',
    });
    return 'Nothing saved yet. Short by $need$_temp0.';
  }

  @override
  String affordWayCardFits(String need, String perDay) {
    return '$need on the card. After payday about $perDay a day.';
  }

  @override
  String affordWayCardBelow(String need, String floor) {
    return '$need on the card would leave less than your $floor a day.';
  }

  @override
  String affordWaySaveFits(String spare, String month) {
    return '$spare a month, ready by $month.';
  }

  @override
  String affordWaySaveFar(String spare) {
    return '$spare a month, over 10 years to go.';
  }

  @override
  String get affordWayNothingSpare => 'Nothing spare after your usual days.';

  @override
  String get affordWayNotNeeded => 'Not needed.';

  @override
  String get affordWayNotYet => 'Not available yet.';

  @override
  String affordSavingStarted(String amount, String name) {
    return 'Saving $amount a month for $name';
  }

  @override
  String savedTo(String amount, String category) {
    return 'Saved $amount to $category';
  }

  @override
  String savedToSpoken(String amount, String category) {
    return 'Saved $amount to $category';
  }

  @override
  String get split => 'Split';

  @override
  String get someForOthers => 'Some was for others';

  @override
  String splitWith(int count) {
    return 'Split with $count';
  }

  @override
  String get splitTitle => 'Who was it for?';

  @override
  String get splitYou => 'You';

  @override
  String get splitYourShare => 'Your share';

  @override
  String get splitTakesDifference => 'Takes the difference';

  @override
  String comesBackToYou(String amount) {
    return '$amount comes back to you';
  }

  @override
  String comesBackToYouSpoken(String amount) {
    return '$amount comes back to you';
  }

  @override
  String get addName => 'Name';

  @override
  String get theirName => 'Their name';

  @override
  String get addNameSpoken => 'Add a name';

  @override
  String splitSlipEyebrow(String category, String date) {
    return '$category · $date';
  }

  @override
  String splitSlipSpoken(String category, String date, String amount) {
    return '$category, $date, $amount paid';
  }

  @override
  String get splitShareHint => 'Type their share';

  @override
  String get allOfIt => 'All of it';

  @override
  String paidSplitDetail(String category, String paid, int count) {
    return '$category · $paid paid · split with $count';
  }

  @override
  String paidSplitDetailSpoken(String category, String paid, int count) {
    return '$category · $paid paid · split with $count';
  }

  @override
  String comingBackLine(String amount, int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$name',
    );
    return '$amount to come back from $_temp0';
  }

  @override
  String comingBackLineSpoken(String amount, int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$name',
    );
    return '$amount to come back from $_temp0';
  }

  @override
  String get comingBackTitle => 'Coming back';

  @override
  String get comingBackTotalLabel => 'To come back to you';

  @override
  String comingBackFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return 'from $_temp0 · not counted as your spending';
  }

  @override
  String comingBackRowDetail(String names, String date) {
    return '$names · since $date';
  }

  @override
  String get comingBackHint => 'Tap a name when they pay you back.';

  @override
  String get comingBackEmpty => 'Nobody owes you anything right now.';

  @override
  String comingBackEyebrow(String name) {
    return 'COMING BACK FROM $name';
  }

  @override
  String partOf(String amount, String total) {
    return '$amount of $total';
  }

  @override
  String partOfSpoken(String amount, String total) {
    return '$amount of $total';
  }

  @override
  String get gotItBack => 'Got it back';

  @override
  String get wontPay => 'Won\'t pay';

  @override
  String get renamePerson => 'Rename';

  @override
  String renamePersonSpoken(String name) {
    return 'Rename $name';
  }

  @override
  String get renamePersonQuestion => 'What\'s their name?';

  @override
  String personNameTaken(String name) {
    return 'Someone is already called $name.';
  }

  @override
  String gotBackQuestion(String name) {
    return 'How much did $name give?';
  }

  @override
  String stillToComeBack(String amount) {
    return '$amount still to come back';
  }

  @override
  String stillToComeBackSpoken(String amount) {
    return '$amount still to come back';
  }

  @override
  String get allBack => 'All back';

  @override
  String gotFrom(String amount, String name) {
    return 'Got $amount from $name';
  }

  @override
  String gotFromSpoken(String amount, String name) {
    return 'Got $amount from $name';
  }

  @override
  String wontPayTitle(String name) {
    return '$name won\'t pay?';
  }

  @override
  String wontPayBody(String amount) {
    return 'The $amount becomes your own spending.';
  }

  @override
  String wontPayBodySpoken(String amount) {
    return 'The $amount becomes your own spending.';
  }

  @override
  String get countAsMine => 'Count it as mine';

  @override
  String get keepWaiting => 'Keep waiting';

  @override
  String countedAsYours(String amount) {
    return '$amount counted as yours';
  }

  @override
  String countedAsYoursSpoken(String amount) {
    return '$amount counted as yours';
  }

  @override
  String get paidForOthersRow => 'Paid for others';

  @override
  String toComeBack(String amount) {
    return '$amount to come back';
  }

  @override
  String toComeBackSpoken(String amount) {
    return '$amount to come back';
  }

  @override
  String get nothingToComeBack => 'Nothing to come back';

  @override
  String get comingBackOpensHint => 'Opens Coming back.';

  @override
  String owedLineClearedSpoken(String item, String amount) {
    return '$item, $amount, paid back';
  }

  @override
  String get updateReady => 'A new version is ready.';

  @override
  String get updateRestart => 'Restart';

  @override
  String get billPaidAll => 'Paid it all';

  @override
  String get billPaidPart => 'Paid part of it';

  @override
  String billPaidByQuestion(String date) {
    return 'Paid by $date?';
  }

  @override
  String billPaidLateHint(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'It was due $days days ago. Your bank counts the day it got the money.',
      one: 'It was due yesterday. Your bank counts the day it got the money.',
    );
    return '$_temp0';
  }

  @override
  String billPaidByYes(String date) {
    return 'Yes, by $date';
  }

  @override
  String billPaidByNo(String date) {
    return 'No, after $date';
  }

  @override
  String get cardCheckTitle => 'How the card is going';

  @override
  String cardCheckWindow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your last $count bills',
      one: 'Your last bill',
    );
    return '$_temp0';
  }

  @override
  String get cardCheckOnTime => 'Paid on time';

  @override
  String cardCheckCount(int count, int total) {
    return '$count of $total';
  }

  @override
  String get cardCheckLimitUsed => 'Limit used';

  @override
  String cardCheckPercent(int percent) {
    return '$percent%';
  }

  @override
  String get cardCheckGoodMark => '30%';

  @override
  String cardCheckLimitBill(String bill, String limit) {
    return 'Last bill paid in full: $bill of $limit';
  }

  @override
  String get cardCheckNoLimit =>
      'Add the card limit to see how much of it you use.';

  @override
  String get cardCheckNoFullBill => 'Shown after a bill paid in full.';

  @override
  String cardCheckSpoken(String window, int full, int onTime, int total) {
    return 'How the card is going, $window. Paid it all for $full of $total. Paid on time for $onTime of $total.';
  }

  @override
  String cardCheckSpokenLimit(int percent) {
    return 'Limit used $percent percent.';
  }

  @override
  String get cardTipLate =>
      'Paying after the due day can add a late fee and lower your credit score.';

  @override
  String cardTipPartRate(String rate) {
    return 'You pay interest on what\'s left, $rate a month on this card. Paying it all avoids it.';
  }

  @override
  String get cardTipPart =>
      'You pay interest on what\'s left, often over 3% a month. Paying it all avoids it.';

  @override
  String get cardTipHighUse =>
      'Using under 30% of the limit is better for your credit score.';

  @override
  String get cardTipAllGood =>
      'Paid it all, on time. That is what helps a credit score most.';

  @override
  String get cardLimitLabel => 'Card limit';

  @override
  String get cardInterestLabel => 'Interest';

  @override
  String cardInterestValue(String rate) {
    return '$rate a month';
  }

  @override
  String get cardLimitQuestion => 'What is the card\'s limit?';

  @override
  String get cardLimitHint =>
      'It\'s on your card statement or in your bank\'s app.';

  @override
  String get cardInterestQuestion => 'How much interest a month?';

  @override
  String get cardInterestHint =>
      'It\'s on your statement, like 3.75% a month. Type 3, 7, 5.';

  @override
  String get cardLimitClearSpoken => 'Clear card limit';

  @override
  String get cardInterestClearSpoken => 'Clear interest';
}

/// The translations for English, as used in India (`en_IN`).
class AppLocalizationsEnIn extends AppLocalizationsEn {
  AppLocalizationsEnIn() : super('en_IN');
}
