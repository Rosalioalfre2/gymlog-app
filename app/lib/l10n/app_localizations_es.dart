// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navHome => 'Inicio';

  @override
  String get navCatalog => 'Catálogo';

  @override
  String get navProgress => 'Progreso';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get restoring => 'Restaurando…';

  @override
  String get appNotReady => 'La app no está lista. Intenta de nuevo.';

  @override
  String get back => 'Volver';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Borrar';

  @override
  String get edit => 'Editar';

  @override
  String get remove => 'Quitar';

  @override
  String get change => 'Cambiar';

  @override
  String get understood => 'Entendido';

  @override
  String get camera => 'Cámara';

  @override
  String get gallery => 'Galería';

  @override
  String get removePhoto => 'Quitar foto';

  @override
  String get name => 'Nombre';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get yourProfile => 'Tu perfil';

  @override
  String get editNameAndPhoto => 'Editar nombre y foto';

  @override
  String get languageLabel => 'Idioma';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHint => 'Cambia nombres de ejercicios, músculos y equipo.';

  @override
  String get preferredUnitLabel => 'Unidad preferida';

  @override
  String get unitKilograms => 'Kilogramos (kg)';

  @override
  String get unitPounds => 'Libras (lb)';

  @override
  String get preferredUnitHint =>
      'Se usa para Progreso y Reporte. Cada gimnasio guarda además su propia unidad para registrar.';

  @override
  String get myGyms => 'Mis gimnasios';

  @override
  String get howShouldWeCallYou => '¿Cómo te llamamos?';

  @override
  String get profilePrivacyHint =>
      'Tu nombre y foto se quedan en este teléfono. Si respaldas en Drive, también van en el respaldo.';

  @override
  String get profilePhotoSemantic => 'Foto de perfil';

  @override
  String get profileNoNameSemantic => 'Perfil sin nombre';

  @override
  String profileInitialSemantic(String initial) {
    return 'Inicial del perfil: $initial';
  }

  @override
  String get backupTitle => 'Respaldo en Google Drive';

  @override
  String get backupDescription =>
      'Tus datos viven en este teléfono. Respalda en tu propio Drive, sin crear cuenta en la app.';

  @override
  String get backupNever => 'Aún no has respaldado';

  @override
  String backupLast(String date) {
    return 'Último respaldo: $date';
  }

  @override
  String get backupNow => 'Respaldar ahora';

  @override
  String get restoreFromDrive => 'Restaurar desde Drive';

  @override
  String get backupUploading => 'Subiendo respaldo…';

  @override
  String get backupDone => 'Respaldo completado';

  @override
  String get backupSearching => 'Buscando respaldos…';

  @override
  String get backupNoneInDrive => 'No hay respaldos en tu Drive.';

  @override
  String get backupChooseTitle => 'Elige un respaldo';

  @override
  String get backupRestoreDialogTitle => '¿Restaurar este respaldo?';

  @override
  String backupRestoreDialogBody(String date) {
    return 'Se reemplazarán todos los datos actuales de GymLog por los del respaldo del $date. Esta acción no se puede deshacer.';
  }

  @override
  String get restore => 'Restaurar';

  @override
  String get backupRestored => 'Datos restaurados';

  @override
  String get backupErrNotConfigured => 'Falta configurar Google Drive';

  @override
  String get backupErrAuthCancelled => 'Inicio de sesión cancelado';

  @override
  String get backupErrNoInternet =>
      'Sin conexión. Revisa tu internet e intenta de nuevo.';

  @override
  String backupErrAction(String action) {
    return 'No se pudo $action. Intenta de nuevo.';
  }

  @override
  String get backupActionBackup => 'respaldar';

  @override
  String get backupActionSearch => 'buscar respaldos';

  @override
  String get backupActionRestore => 'restaurar';

  @override
  String get gymsTitle => 'Gimnasios';

  @override
  String get gymsHint =>
      'Cada gimnasio guarda su unidad. Si cambias de unidad, tus registros se convierten solos.';

  @override
  String get gymsEmpty => 'Aún no tienes gimnasios. Crea el primero.';

  @override
  String get newGymButton => '+ Nuevo gimnasio';

  @override
  String get cannotDeleteOnlyGym => 'No puedes borrar tu único gimnasio.';

  @override
  String deleteGymTitle(String name) {
    return '¿Borrar \"$name\"?';
  }

  @override
  String deleteGymWithWorkouts(int count, String target) {
    return 'Tiene $count entrenamiento(s). Pasarán a \"$target\". Tus registros se conservan y se muestran convertidos a la unidad que uses.';
  }

  @override
  String get actionCannotBeUndone => 'Esta acción no se puede deshacer.';

  @override
  String gymActiveSemantic(String name) {
    return '$name, gimnasio activo';
  }

  @override
  String gymUseSemantic(String name) {
    return 'Usar $name';
  }

  @override
  String get gymActive => 'Activo';

  @override
  String get gymUseThis => 'Usar este';

  @override
  String gymOptionsTooltip(String name) {
    return 'Opciones de $name';
  }

  @override
  String get newGymTitle => 'Nuevo gimnasio';

  @override
  String get editGymTitle => 'Editar gimnasio';

  @override
  String get gymUnitChangeHint =>
      'Tus registros se conservan y se muestran convertidos a la unidad que uses.';

  @override
  String get defaultGymName => 'Mi gimnasio';

  @override
  String get catalogTitle => 'Catálogo';

  @override
  String get chooseExerciseTitle => 'Elegir ejercicio';

  @override
  String get searchExerciseHint => 'Buscar ejercicio, músculo o máquina';

  @override
  String get filtersTooltip => 'Filtros';

  @override
  String filtersActiveTooltip(int count) {
    return 'Filtros ($count activos)';
  }

  @override
  String get createCustomExerciseTooltip => 'Crear ejercicio propio';

  @override
  String get noResults => 'Sin resultados';

  @override
  String get filterType => 'Tipo';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterFreeWeightShort => 'Mancuerna/barra';

  @override
  String get filterMuscle => 'Músculo';

  @override
  String get clearFilters => 'Limpiar filtros';

  @override
  String addExerciseTooltip(String name) {
    return 'Agregar $name';
  }

  @override
  String get editExerciseTooltip => 'Editar ejercicio';

  @override
  String get photosLabel => 'Fotos';

  @override
  String photoIndexOfTotal(int index, int total) {
    return 'Foto $index de $total';
  }

  @override
  String get addPhotosSemantic => 'Agregar fotos';

  @override
  String get musclesLabel => 'Músculos';

  @override
  String get howToDoIt => 'Cómo hacerlo';

  @override
  String lastRecordHeader(String when) {
    return 'Último registro · $when';
  }

  @override
  String get addToWorkout => 'Agregar al entrenamiento';

  @override
  String get editExerciseTitle => 'Editar ejercicio';

  @override
  String get customExerciseTitle => 'Ejercicio propio';

  @override
  String photosCountOfMax(int count, int max) {
    return '$count de $max';
  }

  @override
  String get photosHelpHint =>
      'En la galería puedes elegir varias fotos.\nMantén presionada una foto y arrástrala para cambiar el orden; la primera es la portada.';

  @override
  String get bodyweightNoWeight => 'Peso corporal (sin peso)';

  @override
  String get musclesWorked => 'Músculos trabajados';

  @override
  String get chooseAtLeastOneMuscle => 'Elige al menos un músculo';

  @override
  String get saveExercise => 'Guardar ejercicio';

  @override
  String get deleteExercise => 'Borrar ejercicio';

  @override
  String get cannotDeleteTitle => 'No se puede borrar';

  @override
  String get cannotDeleteExerciseBody =>
      'Este ejercicio ya tiene series registradas en tus entrenamientos. Borrarlo dejaría esos entrenamientos incompletos.';

  @override
  String get deleteExerciseDialogTitle => '¿Borrar ejercicio?';

  @override
  String deleteExerciseDialogBody(String name) {
    return 'Se borrará \"$name\".';
  }

  @override
  String get coverBadge => 'Portada';

  @override
  String get exerciseNameEmptyError => 'Escribe un nombre';

  @override
  String get exerciseNameDuplicateError =>
      'Ya existe un ejercicio con ese nombre';

  @override
  String get hello => 'Hola';

  @override
  String helloName(String name) {
    return 'Hola, $name';
  }

  @override
  String workoutInProgress(String day) {
    return 'Entrenamiento en curso · $day';
  }

  @override
  String get continueAction => 'Continuar';

  @override
  String get logWorkout => 'Registrar entrenamiento';

  @override
  String get logWorkoutSubtitle => 'Elige día y horario para empezar';

  @override
  String get recentWorkouts => 'Últimos entrenamientos';

  @override
  String get noWorkoutsYet => 'Aún no hay entrenamientos';

  @override
  String exerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ejercicios',
      one: '1 ejercicio',
    );
    return '$_temp0';
  }

  @override
  String setCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count series',
      one: '1 serie',
    );
    return '$_temp0';
  }

  @override
  String get profileSemantic => 'Perfil';

  @override
  String workoutsThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrenos esta semana',
      one: '1 entreno esta semana',
    );
    return '$_temp0';
  }

  @override
  String get viewReportArrow => 'Ver reporte ›';

  @override
  String daySetsSemantic(String day, int count) {
    return '$day: $count series';
  }

  @override
  String get newWorkoutTitle => 'Nuevo entrenamiento';

  @override
  String get dayLabel => 'Día';

  @override
  String get changeDaySemantic => 'Cambiar día';

  @override
  String get timeSlotLabel => 'Horario';

  @override
  String get gymLabel => 'Gimnasio';

  @override
  String get changeGymSemantic => 'Cambiar gimnasio';

  @override
  String get startAction => 'Empezar';

  @override
  String get workoutTitle => 'Entrenamiento';

  @override
  String get addFirstExercise => 'Agrega tu primer ejercicio';

  @override
  String get addExerciseButton => '+ Agregar ejercicio';

  @override
  String get finishWorkoutButton => 'Terminar entrenamiento';

  @override
  String get finishWorkoutDialogTitle => '¿Terminar entrenamiento?';

  @override
  String get finishWorkoutEmptyBody => 'No tiene ejercicios: se descartará.';

  @override
  String finishWorkoutSummaryBody(String exercises, String sets) {
    return 'Se guardará con $exercises y $sets.';
  }

  @override
  String get discard => 'Descartar';

  @override
  String get finish => 'Terminar';

  @override
  String removeExerciseTitle(String name) {
    return '¿Quitar $name?';
  }

  @override
  String get removeExerciseBody => 'Se borrarán sus series.';

  @override
  String removeExerciseTooltip(String name) {
    return 'Quitar $name';
  }

  @override
  String reorderExerciseSemantic(String name) {
    return 'Reordenar $name';
  }

  @override
  String get modePerSet => 'Serie por serie';

  @override
  String get modeSameForAll => 'Igual para todas';

  @override
  String get setColumnHeader => 'Serie';

  @override
  String get repsColumnHeader => 'Reps';

  @override
  String weightColumnHeader(String unit) {
    return 'Peso ($unit)';
  }

  @override
  String get addSetButton => '+ Agregar serie';

  @override
  String get sameForAllTip =>
      'Tip: usa \"Igual para todas\" para llenar todas las series con las mismas reps y peso en un paso.';

  @override
  String repsOfSetLabel(int index) {
    return 'Repeticiones de la serie $index';
  }

  @override
  String weightOfSetLabel(int index) {
    return 'Peso de la serie $index';
  }

  @override
  String removeSetTooltip(int index) {
    return 'Quitar serie $index';
  }

  @override
  String get setsLabel => 'Series';

  @override
  String get repsLabel => 'Repeticiones';

  @override
  String lessLabel(String label) {
    return 'Menos $label';
  }

  @override
  String moreLabel(String label) {
    return 'Más $label';
  }

  @override
  String limitsText(int maxReps, String maxWeight, String unit) {
    return 'series y repeticiones entre 1 y $maxReps, peso mayor que 0 y hasta $maxWeight $unit.';
  }

  @override
  String checkValuesError(String limits) {
    return 'Revisa los valores: $limits';
  }

  @override
  String checkRedSetsError(String limits) {
    return 'Revisa las series en rojo: $limits';
  }

  @override
  String get checkRepsWeightBeforeAdd =>
      'Revisa repeticiones y peso antes de agregar la serie';

  @override
  String fixSetBeforeAdd(int index) {
    return 'Corrige la serie $index antes de agregar otra';
  }

  @override
  String sameModeSummaryWithWeight(
    String sets,
    String reps,
    String weight,
    String unit,
  ) {
    return 'Se registrarán $sets de $reps con $weight $unit. Después puedes editar cada serie.';
  }

  @override
  String sameModeSummaryNoWeight(String sets, String reps) {
    return 'Se registrarán $sets de $reps. Después puedes editar cada serie.';
  }

  @override
  String repCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repeticiones',
      one: '1 repetición',
    );
    return '$_temp0';
  }

  @override
  String get reportTitle => 'Reporte';

  @override
  String get shareAction => 'Compartir';

  @override
  String get statWorkouts => 'Entrenos';

  @override
  String get statCurrentStreak => 'Racha actual';

  @override
  String get statStreakShort => 'Racha';

  @override
  String get statSets => 'Series';

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get mostWorkedMuscles => 'Músculos más trabajados';

  @override
  String get noSetsThisMonth =>
      'Sin series este mes. Registra un entrenamiento para verlo aquí.';

  @override
  String musclePercentSemantic(String name, int percent) {
    return '$name: $percent por ciento de las series';
  }

  @override
  String get prevMonthTooltip => 'Mes anterior';

  @override
  String get nextMonthTooltip => 'Mes siguiente';

  @override
  String get heatLess => 'Menos ';

  @override
  String get heatMoreSets => ' Más series';

  @override
  String heatDayFutureSemantic(int day, String month) {
    return '$day de $month: día futuro';
  }

  @override
  String heatDayNoSetsSemantic(int day, String month) {
    return '$day de $month: sin series';
  }

  @override
  String heatDaySetsSemantic(int day, String month, int sets) {
    return '$day de $month: $sets series';
  }

  @override
  String get progressTitle => 'Progreso';

  @override
  String get viewReport => 'Ver reporte';

  @override
  String changeExerciseSemantic(String name) {
    return 'Cambiar ejercicio, actual: $name';
  }

  @override
  String get maxWeight => 'Peso máximo';

  @override
  String get lastVolume => 'Volumen último';

  @override
  String get volume => 'Volumen';

  @override
  String get noWeightsLogged => 'Este ejercicio no tiene pesos registrados.';

  @override
  String get weightsUnitHint =>
      'Los pesos se muestran en la unidad que elijas, aunque los hayas registrado en otro gimnasio.';

  @override
  String get shareProgress => 'Compartir progreso';

  @override
  String get progressEmpty =>
      'Aún no hay datos. Registra un entrenamiento y aquí verás cómo avanzas en cada ejercicio.';

  @override
  String singleLogChart(String value, String unit, String date) {
    return 'Un solo registro: $value $unit el $date';
  }

  @override
  String chartSemantic(int count, String first, String last, String unit) {
    return 'Gráfica de progreso con $count registros, de $first a $last $unit';
  }

  @override
  String get shareLocalNotice =>
      'Se genera una imagen en tu teléfono. No se sube nada a ningún servidor.';

  @override
  String get shareLoadError => 'No se pudieron cargar tus datos.';

  @override
  String get shareWhatToInclude => 'Qué incluir';

  @override
  String get sharePrivacyNotice =>
      'Tu peso corporal y notas nunca se incluyen.';

  @override
  String get saveImage => 'Guardar imagen';

  @override
  String get imageSaved => 'Imagen guardada en tu galería.';

  @override
  String get imageSaveNoPermission => 'Sin permiso para guardar la imagen.';

  @override
  String get actionFailed => 'No se pudo completar la acción.';

  @override
  String get formatLabel => 'Formato';

  @override
  String get formatSquare => 'Cuadrada';

  @override
  String get formatStory => 'Historia';

  @override
  String get periodThisWeek => 'Esta semana';

  @override
  String get periodThisMonth => 'Este mes';

  @override
  String get periodLast90Days => 'Últimos 90 días';

  @override
  String get toggleHeatCalendar => 'Calendario de calor';

  @override
  String get toggleStreakAndWorkouts => 'Racha y entrenos';

  @override
  String get toggleMaxWeight => 'Peso máximo por ejercicio';

  @override
  String get toggleMostWorkedMuscles => 'Músculos más trabajados';

  @override
  String get toggleProfile => 'Mi nombre y foto';

  @override
  String get toggleGymName => 'Nombre del gimnasio';

  @override
  String get shareEmptyTitle => 'Aún no hay nada que compartir';

  @override
  String get shareEmptyBody =>
      'Registra un entrenamiento en este periodo y aquí aparecerá tu progreso.';

  @override
  String get recordsTitle => 'Récords';

  @override
  String get catalogTabStrength => 'Fuerza';

  @override
  String get catalogTabCardio => 'Cardio';

  @override
  String get catalogTabFlexibility => 'Flexibilidad';

  @override
  String get catalogTabCustom => 'Propios';

  @override
  String get cardioActivitiesTitle => 'Actividades de cardio';

  @override
  String get searchExerciseOrActivityHint => 'Buscar ejercicio o actividad';

  @override
  String get logActivityTodayTitle => 'Registro de hoy';

  @override
  String get activityDurationLabel => 'Duración';

  @override
  String get activityDistanceLabel => 'Distancia';

  @override
  String get activityLapsLabel => 'Largos';

  @override
  String get activityPaceLabel => 'Ritmo';

  @override
  String get activityStepsLabel => 'Pasos';

  @override
  String get activityJumpsLabel => 'Saltos';

  @override
  String get activityCaloriesLabel => 'Calorías estimadas';

  @override
  String get activityCaloriesHint => 'según duración';

  @override
  String get activityCountsAsWorkout =>
      'Cuenta como entreno del día, igual que las series.';

  @override
  String get saveActivityAction => 'Guardar actividad';

  @override
  String get activitySavedMessage => 'Actividad guardada';

  @override
  String get activityDurationError => 'Ingresa una duración mayor a 0';

  @override
  String logActivityTooltip(String name) {
    return 'Registrar $name';
  }

  @override
  String heatDayActivitySemantic(int day, String month) {
    return '$day de $month, actividad de cardio';
  }

  @override
  String get cardioHistoryTitle => 'Actividades de cardio';

  @override
  String get cardioEmptyCustom => 'Aún no tienes ejercicios propios.';

  @override
  String get bodyMeasurementsUnitLabel => 'Medidas del cuerpo';

  @override
  String get unitCentimeters => 'Centímetros (cm)';

  @override
  String get unitInches => 'Pulgadas (in)';

  @override
  String get bodyMeasurementsUnitHint =>
      'Se usa para registrar y mostrar tus medidas corporales.';

  @override
  String get progressTabExercises => 'Ejercicios';

  @override
  String get progressTabMeasurements => 'Medidas';

  @override
  String get measurementsTitle => 'Medidas';

  @override
  String get measurementsSubtitle => 'Tu cuerpo, semana a semana';

  @override
  String get measurementsWeightLabel => 'Peso';

  @override
  String measurementsDeltaSince(String delta, String date) {
    return '$delta desde $date';
  }

  @override
  String get measurementsRange1m => '1 m';

  @override
  String get measurementsRange3m => '3 m';

  @override
  String get measurementsRange6m => '6 m';

  @override
  String get measurementsRangeAll => 'Todo';

  @override
  String get measurementsNoWeight => 'Sin peso registrado en este rango.';

  @override
  String get measurementsBodyModelTitle => 'Modelo corporal';

  @override
  String get measurementsTapToLogHint =>
      'Toca un punto del modelo para registrar esa medida';

  @override
  String get measurementsLogAction => 'Registrar medidas';

  @override
  String get measurementsCompareAction => 'Comparar y animar';

  @override
  String get measurementsEmpty =>
      'Aún no tienes medidas registradas. Registra tu peso o circunferencias para ver tu evolución.';

  @override
  String get measurementsNewTitle => 'Nueva medida';

  @override
  String measurementsDateToday(String date) {
    return 'Hoy · $date';
  }

  @override
  String get measurementsFieldWeight => 'Peso';

  @override
  String get measurementsFieldWaist => 'Cintura';

  @override
  String get measurementsFieldChest => 'Pecho';

  @override
  String get measurementsFieldArm => 'Brazo';

  @override
  String get measurementsFieldStomach => 'Estómago';

  @override
  String get measurementsFieldHip => 'Cadera';

  @override
  String get measurementsFieldThigh => 'Muslo';

  @override
  String get measurementsFieldCalf => 'Pantorrilla';

  @override
  String measurementsUnitHint(String weightUnit, String lengthUnit) {
    return 'Unidad: $weightUnit y $lengthUnit (cambia en Ajustes)';
  }

  @override
  String get measurementsSaveButton => 'Guardar medidas';

  @override
  String get measurementsSavedMessage => 'Medidas guardadas';

  @override
  String get measurementsValidationEmpty =>
      'Ingresa al menos una medida válida.';

  @override
  String get measurementsCompareTitle => 'Mi progreso corporal';

  @override
  String measurementsCompareSubtitle(String start, String end) {
    return '$start · $end';
  }

  @override
  String get measurementsTimelineLabel => 'Línea de tiempo';

  @override
  String get measurementsCompareHint =>
      'El modelo se transforma entre fechas al reproducir.';

  @override
  String get measurementsCompareNeedTwo =>
      'Registra al menos dos fechas distintas para comparar y animar tu progreso.';

  @override
  String get measurementsTodayShort => 'Hoy';

  @override
  String get measurementsPlaySemantic => 'Reproducir animación';

  @override
  String get measurementsPauseSemantic => 'Pausar animación';

  @override
  String exerciseMenuTooltip(String name) {
    return 'Opciones de $name';
  }

  @override
  String get changeExerciseAction => 'Cambiar ejercicio';

  @override
  String changeExerciseKeepSetsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Conserva tus $count series',
      one: 'Conserva tu 1 serie',
      zero: 'Sin series registradas',
    );
    return '$_temp0';
  }

  @override
  String get addExerciseNoteAction => 'Agregar nota';

  @override
  String get editExerciseNoteAction => 'Editar nota';

  @override
  String get exerciseNoteDialogTitle => 'Nota del ejercicio';

  @override
  String get exerciseNoteHint => 'Ej. Asiento en 4, agarre cerrado...';

  @override
  String get removeExerciseAndSetsAction => 'Quitar ejercicio y sus series';

  @override
  String get changeExerciseTitle => 'Cambiar ejercicio';

  @override
  String get changeExerciseNowLabel => 'Ahora';

  @override
  String get changeExerciseEquivalentsTitle => 'Recomendados (mismo músculo)';

  @override
  String get equivalentBadge => 'Equivalente';

  @override
  String get changeExerciseNoEquivalents =>
      'No hay ejercicios parecidos para este músculo.';

  @override
  String get changeExerciseOthersTitle => 'Otros ejercicios';

  @override
  String get searchFullCatalogButton => 'Buscar en todo el catálogo';

  @override
  String get nonEquivalentHint =>
      'Si eliges uno no equivalente, las series se pasan igual pero te avisamos que cambia el músculo.';

  @override
  String get sameExerciseSelectedMessage => 'Ya es el ejercicio actual.';

  @override
  String get confirmChangeTitle => 'Confirmar cambio';

  @override
  String get changeFromLabel => 'De';

  @override
  String get changeToLabel => 'A';

  @override
  String nonEquivalentMuscleWarning(String fromMuscle, String toMuscle) {
    return 'Este ejercicio no es equivalente: cambia el músculo primario ($fromMuscle → $toMuscle). Las series se pasan igual.';
  }

  @override
  String nonEquivalentKindWarning(String fromKind, String toKind) {
    return 'Cambia el equipo ($fromKind → $toKind): revisa el peso.';
  }

  @override
  String mergeIntoExistingNotice(String name) {
    return '$name ya está en esta sesión: las series se fusionarán al final.';
  }

  @override
  String get setsToTransferTitle => 'Series que se pasan';

  @override
  String setNumberLabel(int index) {
    return 'Serie $index';
  }

  @override
  String get setValuesToFillLabel => 'Por capturar';

  @override
  String get noSetsToTransferLabel => 'Aún sin series registradas';

  @override
  String get keepWeightAndRepsLabel => 'Conservar peso y repeticiones';

  @override
  String get keepWeightAndRepsHint => 'Puedes ajustarlos después';

  @override
  String get clearWeightAndRepsHint =>
      'Pasarán vacías para volver a capturarlas';

  @override
  String progressPerExerciseNotice(String toName, String fromName) {
    return 'El progreso del gráfico se guarda por ejercicio: estas series cuentan para $toName y dejan de contar para $fromName.';
  }

  @override
  String get confirmChangeButton => 'Cambiar y conservar series';

  @override
  String get exportCsvTitle => 'Exportar entrenos (CSV)';

  @override
  String get exportCsvDescription =>
      'Una fila por serie, para abrir en Excel o Sheets.';

  @override
  String get exportCsvError => 'No se pudo exportar.';

  @override
  String get newRecord => '🏆 ¡Nuevo récord de peso!';

  @override
  String get restTimerTitle => 'Descanso';

  @override
  String get restTimerDone => '¡Listo!';

  @override
  String get restTimerStop => 'Detener';

  @override
  String get repeatLastWorkout => 'Repetir el último entreno';

  @override
  String get routineLabel => 'Rutina';

  @override
  String get noRoutine => 'Sin rutina';

  @override
  String get newRoutine => 'Nueva rutina';

  @override
  String get editRoutine => 'Editar rutina';

  @override
  String editRoutineTooltip(String name) {
    return 'Editar $name';
  }

  @override
  String get changeRoutineSemantic => 'Cambiar rutina';

  @override
  String get routineNameLabel => 'Nombre de la rutina';

  @override
  String get saveRoutine => 'Guardar rutina';

  @override
  String get saveAsRoutine => 'Guardar como rutina';

  @override
  String get deleteRoutine => 'Eliminar rutina';

  @override
  String deleteRoutineTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get routineNameTaken => 'Ya hay una rutina con ese nombre.';

  @override
  String removeFromRoutine(String name) {
    return 'Quitar $name';
  }
}
