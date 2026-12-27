// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navCatalog => 'Catalog';

  @override
  String get navProgress => 'Progress';

  @override
  String get navSettings => 'Settings';

  @override
  String get restoring => 'Restoring…';

  @override
  String get appNotReady => 'The app is not ready. Try again.';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get remove => 'Remove';

  @override
  String get change => 'Change';

  @override
  String get understood => 'Got it';

  @override
  String get camera => 'Camera';

  @override
  String get gallery => 'Gallery';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get name => 'Name';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get yourProfile => 'Your profile';

  @override
  String get editNameAndPhoto => 'Edit name and photo';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHint => 'Changes exercise names, muscles, and equipment.';

  @override
  String get preferredUnitLabel => 'Preferred unit';

  @override
  String get unitKilograms => 'Kilograms (kg)';

  @override
  String get unitPounds => 'Pounds (lb)';

  @override
  String get preferredUnitHint =>
      'Used for Progress and Report. Each gym also keeps its own unit for logging.';

  @override
  String get myGyms => 'My gyms';

  @override
  String get howShouldWeCallYou => 'What should we call you?';

  @override
  String get profilePrivacyHint =>
      'Your name and photo stay on this phone. If you back up to Drive, they are included in the backup.';

  @override
  String get profilePhotoSemantic => 'Profile photo';

  @override
  String get profileNoNameSemantic => 'Unnamed profile';

  @override
  String profileInitialSemantic(String initial) {
    return 'Profile initial: $initial';
  }

  @override
  String get backupTitle => 'Google Drive backup';

  @override
  String get backupDescription =>
      'Your data lives on this phone. Back up to your own Drive without creating an app account.';

  @override
  String get backupNever => 'You haven\'t backed up yet';

  @override
  String backupLast(String date) {
    return 'Last backup: $date';
  }

  @override
  String get backupNow => 'Back up now';

  @override
  String get restoreFromDrive => 'Restore from Drive';

  @override
  String get backupUploading => 'Uploading backup…';

  @override
  String get backupDone => 'Backup completed';

  @override
  String get backupSearching => 'Searching for backups…';

  @override
  String get backupNoneInDrive => 'No backups found in your Drive.';

  @override
  String get backupChooseTitle => 'Choose a backup';

  @override
  String get backupRestoreDialogTitle => 'Restore this backup?';

  @override
  String backupRestoreDialogBody(String date) {
    return 'All current GymLog data will be replaced by the backup from $date. This action cannot be undone.';
  }

  @override
  String get restore => 'Restore';

  @override
  String get backupRestored => 'Data restored';

  @override
  String get backupErrNotConfigured => 'Google Drive is not configured';

  @override
  String get backupErrAuthCancelled => 'Sign-in cancelled';

  @override
  String get backupErrNoInternet =>
      'No connection. Check your internet and try again.';

  @override
  String backupErrAction(String action) {
    return 'Could not $action. Try again.';
  }

  @override
  String get backupActionBackup => 'back up';

  @override
  String get backupActionSearch => 'search backups';

  @override
  String get backupActionRestore => 'restore';

  @override
  String get gymsTitle => 'Gyms';

  @override
  String get gymsHint =>
      'Each gym keeps its own unit. If you change the unit, your logs convert automatically.';

  @override
  String get gymsEmpty =>
      'You don\'t have any gyms yet. Create your first one.';

  @override
  String get newGymButton => '+ New gym';

  @override
  String get cannotDeleteOnlyGym => 'You can\'t delete your only gym.';

  @override
  String deleteGymTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String deleteGymWithWorkouts(int count, String target) {
    return 'It has $count workout(s). They will move to \"$target\". Your logs are kept and converted to the unit you use.';
  }

  @override
  String get actionCannotBeUndone => 'This action cannot be undone.';

  @override
  String gymActiveSemantic(String name) {
    return '$name, active gym';
  }

  @override
  String gymUseSemantic(String name) {
    return 'Use $name';
  }

  @override
  String get gymActive => 'Active';

  @override
  String get gymUseThis => 'Use this';

  @override
  String gymOptionsTooltip(String name) {
    return 'Options for $name';
  }

  @override
  String get newGymTitle => 'New gym';

  @override
  String get editGymTitle => 'Edit gym';

  @override
  String get gymUnitChangeHint =>
      'Your logs are kept and converted to the unit you use.';

  @override
  String get defaultGymName => 'My gym';

  @override
  String get catalogTitle => 'Catalog';

  @override
  String get chooseExerciseTitle => 'Choose exercise';

  @override
  String get searchExerciseHint => 'Search exercise, muscle, or machine';

  @override
  String get filtersTooltip => 'Filters';

  @override
  String filtersActiveTooltip(int count) {
    return 'Filters ($count active)';
  }

  @override
  String get createCustomExerciseTooltip => 'Create custom exercise';

  @override
  String get noResults => 'No results';

  @override
  String get filterType => 'Type';

  @override
  String get filterAll => 'All';

  @override
  String get filterFreeWeightShort => 'Dumbbell/barbell';

  @override
  String get filterMuscle => 'Muscle';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String addExerciseTooltip(String name) {
    return 'Add $name';
  }

  @override
  String get editExerciseTooltip => 'Edit exercise';

  @override
  String get photosLabel => 'Photos';

  @override
  String photoIndexOfTotal(int index, int total) {
    return 'Photo $index of $total';
  }

  @override
  String get addPhotosSemantic => 'Add photos';

  @override
  String get musclesLabel => 'Muscles';

  @override
  String get howToDoIt => 'How to do it';

  @override
  String lastRecordHeader(String when) {
    return 'Last log · $when';
  }

  @override
  String get addToWorkout => 'Add to workout';

  @override
  String get editExerciseTitle => 'Edit exercise';

  @override
  String get customExerciseTitle => 'Custom exercise';

  @override
  String photosCountOfMax(int count, int max) {
    return '$count of $max';
  }

  @override
  String get photosHelpHint =>
      'You can pick multiple photos from the gallery.\nPress and hold a photo to drag and reorder; the first one is the cover.';

  @override
  String get bodyweightNoWeight => 'Bodyweight (no weight)';

  @override
  String get musclesWorked => 'Muscles worked';

  @override
  String get chooseAtLeastOneMuscle => 'Choose at least one muscle';

  @override
  String get saveExercise => 'Save exercise';

  @override
  String get deleteExercise => 'Delete exercise';

  @override
  String get cannotDeleteTitle => 'Cannot delete';

  @override
  String get cannotDeleteExerciseBody =>
      'This exercise already has logged sets in your workouts. Deleting it would leave those workouts incomplete.';

  @override
  String get deleteExerciseDialogTitle => 'Delete exercise?';

  @override
  String deleteExerciseDialogBody(String name) {
    return '\"$name\" will be deleted.';
  }

  @override
  String get coverBadge => 'Cover';

  @override
  String get exerciseNameEmptyError => 'Enter a name';

  @override
  String get exerciseNameDuplicateError =>
      'An exercise with that name already exists';

  @override
  String get hello => 'Hello';

  @override
  String helloName(String name) {
    return 'Hello, $name';
  }

  @override
  String workoutInProgress(String day) {
    return 'Workout in progress · $day';
  }

  @override
  String get continueAction => 'Continue';

  @override
  String get logWorkout => 'Log workout';

  @override
  String get logWorkoutSubtitle => 'Pick day and time slot to start';

  @override
  String get recentWorkouts => 'Recent workouts';

  @override
  String get noWorkoutsYet => 'No workouts yet';

  @override
  String exerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
    );
    return '$_temp0';
  }

  @override
  String setCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
    );
    return '$_temp0';
  }

  @override
  String get profileSemantic => 'Profile';

  @override
  String workoutsThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts this week',
      one: '1 workout this week',
    );
    return '$_temp0';
  }

  @override
  String get viewReportArrow => 'View report ›';

  @override
  String daySetsSemantic(String day, int count) {
    return '$day: $count sets';
  }

  @override
  String get newWorkoutTitle => 'New workout';

  @override
  String get dayLabel => 'Day';

  @override
  String get changeDaySemantic => 'Change day';

  @override
  String get timeSlotLabel => 'Time slot';

  @override
  String get gymLabel => 'Gym';

  @override
  String get changeGymSemantic => 'Change gym';

  @override
  String get startAction => 'Start';

  @override
  String get workoutTitle => 'Workout';

  @override
  String get addFirstExercise => 'Add your first exercise';

  @override
  String get addExerciseButton => '+ Add exercise';

  @override
  String get finishWorkoutButton => 'Finish workout';

  @override
  String get finishWorkoutDialogTitle => 'Finish workout?';

  @override
  String get finishWorkoutEmptyBody =>
      'It has no exercises: it will be discarded.';

  @override
  String finishWorkoutSummaryBody(String exercises, String sets) {
    return 'Will be saved with $exercises and $sets.';
  }

  @override
  String get discard => 'Discard';

  @override
  String get finish => 'Finish';

  @override
  String removeExerciseTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get removeExerciseBody => 'Its sets will be deleted.';

  @override
  String removeExerciseTooltip(String name) {
    return 'Remove $name';
  }

  @override
  String reorderExerciseSemantic(String name) {
    return 'Reorder $name';
  }

  @override
  String get modePerSet => 'Set by set';

  @override
  String get modeSameForAll => 'Same for all';

  @override
  String get setColumnHeader => 'Set';

  @override
  String get repsColumnHeader => 'Reps';

  @override
  String weightColumnHeader(String unit) {
    return 'Weight ($unit)';
  }

  @override
  String get addSetButton => '+ Add set';

  @override
  String get sameForAllTip =>
      'Tip: use \"Same for all\" to fill every set with the same reps and weight in one step.';

  @override
  String repsOfSetLabel(int index) {
    return 'Reps for set $index';
  }

  @override
  String weightOfSetLabel(int index) {
    return 'Weight for set $index';
  }

  @override
  String removeSetTooltip(int index) {
    return 'Remove set $index';
  }

  @override
  String get setsLabel => 'Sets';

  @override
  String get repsLabel => 'Reps';

  @override
  String lessLabel(String label) {
    return 'Less $label';
  }

  @override
  String moreLabel(String label) {
    return 'More $label';
  }

  @override
  String limitsText(int maxReps, String maxWeight, String unit) {
    return 'sets and reps between 1 and $maxReps, weight greater than 0 and up to $maxWeight $unit.';
  }

  @override
  String checkValuesError(String limits) {
    return 'Check the values: $limits';
  }

  @override
  String checkRedSetsError(String limits) {
    return 'Check the sets in red: $limits';
  }

  @override
  String get checkRepsWeightBeforeAdd =>
      'Check reps and weight before adding the set';

  @override
  String fixSetBeforeAdd(int index) {
    return 'Fix set $index before adding another';
  }

  @override
  String sameModeSummaryWithWeight(
    String sets,
    String reps,
    String weight,
    String unit,
  ) {
    return '$sets of $reps at $weight $unit will be logged. You can edit each set later.';
  }

  @override
  String sameModeSummaryNoWeight(String sets, String reps) {
    return '$sets of $reps will be logged. You can edit each set later.';
  }

  @override
  String repCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reps',
      one: '1 rep',
    );
    return '$_temp0';
  }

  @override
  String get reportTitle => 'Report';

  @override
  String get shareAction => 'Share';

  @override
  String get statWorkouts => 'Workouts';

  @override
  String get statCurrentStreak => 'Current streak';

  @override
  String get statStreakShort => 'Streak';

  @override
  String get statSets => 'Sets';

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get mostWorkedMuscles => 'Most worked muscles';

  @override
  String get noSetsThisMonth =>
      'No sets this month. Log a workout to see it here.';

  @override
  String musclePercentSemantic(String name, int percent) {
    return '$name: $percent percent of sets';
  }

  @override
  String get prevMonthTooltip => 'Previous month';

  @override
  String get nextMonthTooltip => 'Next month';

  @override
  String get heatLess => 'Less ';

  @override
  String get heatMoreSets => ' More sets';

  @override
  String heatDayFutureSemantic(int day, String month) {
    return '$month $day: future day';
  }

  @override
  String heatDayNoSetsSemantic(int day, String month) {
    return '$month $day: no sets';
  }

  @override
  String heatDaySetsSemantic(int day, String month, int sets) {
    return '$month $day: $sets sets';
  }

  @override
  String get progressTitle => 'Progress';

  @override
  String get viewReport => 'View report';

  @override
  String changeExerciseSemantic(String name) {
    return 'Change exercise, current: $name';
  }

  @override
  String get maxWeight => 'Max weight';

  @override
  String get lastVolume => 'Last volume';

  @override
  String get volume => 'Volume';

  @override
  String get noWeightsLogged => 'This exercise has no logged weights.';

  @override
  String get weightsUnitHint =>
      'Weights are shown in your chosen unit, even if you logged them at another gym.';

  @override
  String get shareProgress => 'Share progress';

  @override
  String get progressEmpty =>
      'No data yet. Log a workout and you\'ll see your progress for each exercise here.';

  @override
  String singleLogChart(String value, String unit, String date) {
    return 'Single log: $value $unit on $date';
  }

  @override
  String chartSemantic(int count, String first, String last, String unit) {
    return 'Progress chart with $count logs, from $first to $last $unit';
  }

  @override
  String get shareLocalNotice =>
      'An image is generated on your phone. Nothing is uploaded to any server.';

  @override
  String get shareLoadError => 'Could not load your data.';

  @override
  String get shareWhatToInclude => 'What to include';

  @override
  String get sharePrivacyNotice =>
      'Your body weight and notes are never included.';

  @override
  String get saveImage => 'Save image';

  @override
  String get imageSaved => 'Image saved to your gallery.';

  @override
  String get imageSaveNoPermission => 'No permission to save the image.';

  @override
  String get actionFailed => 'Could not complete the action.';

  @override
  String get formatLabel => 'Format';

  @override
  String get formatSquare => 'Square';

  @override
  String get formatStory => 'Story';

  @override
  String get periodThisWeek => 'This week';

  @override
  String get periodThisMonth => 'This month';

  @override
  String get periodLast90Days => 'Last 90 days';

  @override
  String get toggleHeatCalendar => 'Heat calendar';

  @override
  String get toggleStreakAndWorkouts => 'Streak and workouts';

  @override
  String get toggleMaxWeight => 'Max weight per exercise';

  @override
  String get toggleMostWorkedMuscles => 'Most worked muscles';

  @override
  String get toggleProfile => 'My name and photo';

  @override
  String get toggleGymName => 'Gym name';

  @override
  String get shareEmptyTitle => 'Nothing to share yet';

  @override
  String get shareEmptyBody =>
      'Log a workout in this period and your progress will appear here.';

  @override
  String get recordsTitle => 'Records';

  @override
  String get catalogTabStrength => 'Strength';

  @override
  String get catalogTabCardio => 'Cardio';

  @override
  String get catalogTabFlexibility => 'Flexibility';

  @override
  String get catalogTabCustom => 'Custom';

  @override
  String get cardioActivitiesTitle => 'Cardio activities';

  @override
  String get searchExerciseOrActivityHint => 'Search exercise or activity';

  @override
  String get logActivityTodayTitle => 'Today\'s log';

  @override
  String get activityDurationLabel => 'Duration';

  @override
  String get activityDistanceLabel => 'Distance';

  @override
  String get activityLapsLabel => 'Laps';

  @override
  String get activityPaceLabel => 'Pace';

  @override
  String get activityStepsLabel => 'Steps';

  @override
  String get activityJumpsLabel => 'Jumps';

  @override
  String get activityCaloriesLabel => 'Estimated calories';

  @override
  String get activityCaloriesHint => 'based on duration';

  @override
  String get activityCountsAsWorkout =>
      'Counts as today\'s workout, just like sets.';

  @override
  String get saveActivityAction => 'Save activity';

  @override
  String get activitySavedMessage => 'Activity saved';

  @override
  String get activityDurationError => 'Enter a duration greater than 0';

  @override
  String logActivityTooltip(String name) {
    return 'Log $name';
  }

  @override
  String heatDayActivitySemantic(int day, String month) {
    return '$month $day, cardio activity';
  }

  @override
  String get cardioHistoryTitle => 'Cardio activities';

  @override
  String get cardioEmptyCustom => 'You don\'t have custom exercises yet.';

  @override
  String get bodyMeasurementsUnitLabel => 'Body measurements';

  @override
  String get unitCentimeters => 'Centimeters (cm)';

  @override
  String get unitInches => 'Inches (in)';

  @override
  String get bodyMeasurementsUnitHint =>
      'Used to log and display your body measurements.';

  @override
  String get progressTabExercises => 'Exercises';

  @override
  String get progressTabMeasurements => 'Measurements';

  @override
  String get measurementsTitle => 'Measurements';

  @override
  String get measurementsSubtitle => 'Your body, week by week';

  @override
  String get measurementsWeightLabel => 'Weight';

  @override
  String measurementsDeltaSince(String delta, String date) {
    return '$delta since $date';
  }

  @override
  String get measurementsRange1m => '1 m';

  @override
  String get measurementsRange3m => '3 m';

  @override
  String get measurementsRange6m => '6 m';

  @override
  String get measurementsRangeAll => 'All';

  @override
  String get measurementsNoWeight => 'No weight logged in this range.';

  @override
  String get measurementsBodyModelTitle => 'Body model';

  @override
  String get measurementsTapToLogHint =>
      'Tap a point on the model to log that measurement';

  @override
  String get measurementsLogAction => 'Log measurements';

  @override
  String get measurementsCompareAction => 'Compare & animate';

  @override
  String get measurementsEmpty =>
      'No measurements logged yet. Log your weight or circumferences to track your evolution.';

  @override
  String get measurementsNewTitle => 'New measurement';

  @override
  String measurementsDateToday(String date) {
    return 'Today · $date';
  }

  @override
  String get measurementsFieldWeight => 'Weight';

  @override
  String get measurementsFieldWaist => 'Waist';

  @override
  String get measurementsFieldChest => 'Chest';

  @override
  String get measurementsFieldArm => 'Arm';

  @override
  String get measurementsFieldStomach => 'Stomach';

  @override
  String get measurementsFieldHip => 'Hip';

  @override
  String get measurementsFieldThigh => 'Thigh';

  @override
  String get measurementsFieldCalf => 'Calf';

  @override
  String measurementsUnitHint(String weightUnit, String lengthUnit) {
    return 'Unit: $weightUnit and $lengthUnit (change in Settings)';
  }

  @override
  String get measurementsSaveButton => 'Save measurements';

  @override
  String get measurementsSavedMessage => 'Measurements saved';

  @override
  String get measurementsValidationEmpty =>
      'Enter at least one valid measurement.';

  @override
  String get measurementsCompareTitle => 'My body progress';

  @override
  String measurementsCompareSubtitle(String start, String end) {
    return '$start · $end';
  }

  @override
  String get measurementsTimelineLabel => 'Timeline';

  @override
  String get measurementsCompareHint =>
      'The model morphs between dates while playing.';

  @override
  String get measurementsCompareNeedTwo =>
      'Log at least two different dates to compare and animate your progress.';

  @override
  String get measurementsTodayShort => 'Today';

  @override
  String get measurementsPlaySemantic => 'Play animation';

  @override
  String get measurementsPauseSemantic => 'Pause animation';

  @override
  String exerciseMenuTooltip(String name) {
    return 'Options for $name';
  }

  @override
  String get changeExerciseAction => 'Change exercise';

  @override
  String changeExerciseKeepSetsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Keeps your $count sets',
      one: 'Keeps your 1 set',
      zero: 'No sets logged',
    );
    return '$_temp0';
  }

  @override
  String get addExerciseNoteAction => 'Add note';

  @override
  String get editExerciseNoteAction => 'Edit note';

  @override
  String get exerciseNoteDialogTitle => 'Exercise note';

  @override
  String get exerciseNoteHint => 'E.g. Seat at 4, close grip...';

  @override
  String get removeExerciseAndSetsAction => 'Remove exercise and its sets';

  @override
  String get changeExerciseTitle => 'Change exercise';

  @override
  String get changeExerciseNowLabel => 'Now';

  @override
  String get changeExerciseEquivalentsTitle => 'Recommended (same muscle)';

  @override
  String get equivalentBadge => 'Equivalent';

  @override
  String get changeExerciseNoEquivalents =>
      'No similar exercises for this muscle.';

  @override
  String get changeExerciseOthersTitle => 'Other exercises';

  @override
  String get searchFullCatalogButton => 'Search full catalog';

  @override
  String get nonEquivalentHint =>
      'If you pick a non-equivalent exercise, your sets still transfer, with a notice that the muscle changes.';

  @override
  String get sameExerciseSelectedMessage =>
      'That is already the current exercise.';

  @override
  String get confirmChangeTitle => 'Confirm change';

  @override
  String get changeFromLabel => 'From';

  @override
  String get changeToLabel => 'To';

  @override
  String nonEquivalentMuscleWarning(String fromMuscle, String toMuscle) {
    return 'This exercise is not equivalent: the primary muscle changes ($fromMuscle → $toMuscle). Sets still transfer.';
  }

  @override
  String nonEquivalentKindWarning(String fromKind, String toKind) {
    return 'Different equipment ($fromKind → $toKind): check the weight.';
  }

  @override
  String mergeIntoExistingNotice(String name) {
    return '$name is already in this session: sets will be merged at the end.';
  }

  @override
  String get setsToTransferTitle => 'Sets to transfer';

  @override
  String setNumberLabel(int index) {
    return 'Set $index';
  }

  @override
  String get setValuesToFillLabel => 'To fill';

  @override
  String get noSetsToTransferLabel => 'No sets logged yet';

  @override
  String get keepWeightAndRepsLabel => 'Keep weight and reps';

  @override
  String get keepWeightAndRepsHint => 'You can adjust them later';

  @override
  String get clearWeightAndRepsHint =>
      'They will transfer empty so you can re-enter them';

  @override
  String progressPerExerciseNotice(String toName, String fromName) {
    return 'Chart progress is saved per exercise: these sets count for $toName and no longer count for $fromName.';
  }

  @override
  String get confirmChangeButton => 'Change and keep sets';

  @override
  String get exportCsvTitle => 'Export workouts (CSV)';

  @override
  String get exportCsvDescription =>
      'One row per set, to open in Excel or Sheets.';

  @override
  String get exportCsvError => 'Could not export.';

  @override
  String get newRecord => '🏆 New weight record!';

  @override
  String get restTimerTitle => 'Rest';

  @override
  String get restTimerDone => 'Go!';

  @override
  String get restTimerStop => 'Stop';

  @override
  String get repeatLastWorkout => 'Repeat last workout';

  @override
  String get routineLabel => 'Routine';

  @override
  String get noRoutine => 'No routine';

  @override
  String get newRoutine => 'New routine';

  @override
  String get editRoutine => 'Edit routine';

  @override
  String editRoutineTooltip(String name) {
    return 'Edit $name';
  }

  @override
  String get changeRoutineSemantic => 'Change routine';

  @override
  String get routineNameLabel => 'Routine name';

  @override
  String get saveRoutine => 'Save routine';

  @override
  String get saveAsRoutine => 'Save as routine';

  @override
  String get deleteRoutine => 'Delete routine';

  @override
  String deleteRoutineTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get routineNameTaken => 'A routine with that name already exists.';

  @override
  String removeFromRoutine(String name) {
    return 'Remove $name';
  }
}
