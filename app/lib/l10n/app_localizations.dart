import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @navHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navCatalog.
  ///
  /// In es, this message translates to:
  /// **'Catálogo'**
  String get navCatalog;

  /// No description provided for @navProgress.
  ///
  /// In es, this message translates to:
  /// **'Progreso'**
  String get navProgress;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @restoring.
  ///
  /// In es, this message translates to:
  /// **'Restaurando…'**
  String get restoring;

  /// No description provided for @appNotReady.
  ///
  /// In es, this message translates to:
  /// **'La app no está lista. Intenta de nuevo.'**
  String get appNotReady;

  /// No description provided for @back.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get edit;

  /// No description provided for @remove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get remove;

  /// No description provided for @change.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get change;

  /// No description provided for @understood.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get understood;

  /// No description provided for @camera.
  ///
  /// In es, this message translates to:
  /// **'Cámara'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In es, this message translates to:
  /// **'Galería'**
  String get gallery;

  /// No description provided for @removePhoto.
  ///
  /// In es, this message translates to:
  /// **'Quitar foto'**
  String get removePhoto;

  /// No description provided for @name.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get name;

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @yourProfile.
  ///
  /// In es, this message translates to:
  /// **'Tu perfil'**
  String get yourProfile;

  /// No description provided for @editNameAndPhoto.
  ///
  /// In es, this message translates to:
  /// **'Editar nombre y foto'**
  String get editNameAndPhoto;

  /// No description provided for @languageLabel.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get languageLabel;

  /// No description provided for @languageSpanish.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languageEnglish.
  ///
  /// In es, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHint.
  ///
  /// In es, this message translates to:
  /// **'Cambia nombres de ejercicios, músculos y equipo.'**
  String get languageHint;

  /// No description provided for @preferredUnitLabel.
  ///
  /// In es, this message translates to:
  /// **'Unidad preferida'**
  String get preferredUnitLabel;

  /// No description provided for @unitKilograms.
  ///
  /// In es, this message translates to:
  /// **'Kilogramos (kg)'**
  String get unitKilograms;

  /// No description provided for @unitPounds.
  ///
  /// In es, this message translates to:
  /// **'Libras (lb)'**
  String get unitPounds;

  /// No description provided for @preferredUnitHint.
  ///
  /// In es, this message translates to:
  /// **'Se usa para Progreso y Reporte. Cada gimnasio guarda además su propia unidad para registrar.'**
  String get preferredUnitHint;

  /// No description provided for @myGyms.
  ///
  /// In es, this message translates to:
  /// **'Mis gimnasios'**
  String get myGyms;

  /// No description provided for @howShouldWeCallYou.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo te llamamos?'**
  String get howShouldWeCallYou;

  /// No description provided for @profilePrivacyHint.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre y foto se quedan en este teléfono. Si respaldas en Drive, también van en el respaldo.'**
  String get profilePrivacyHint;

  /// No description provided for @profilePhotoSemantic.
  ///
  /// In es, this message translates to:
  /// **'Foto de perfil'**
  String get profilePhotoSemantic;

  /// No description provided for @profileNoNameSemantic.
  ///
  /// In es, this message translates to:
  /// **'Perfil sin nombre'**
  String get profileNoNameSemantic;

  /// No description provided for @profileInitialSemantic.
  ///
  /// In es, this message translates to:
  /// **'Inicial del perfil: {initial}'**
  String profileInitialSemantic(String initial);

  /// No description provided for @backupTitle.
  ///
  /// In es, this message translates to:
  /// **'Respaldo en Google Drive'**
  String get backupTitle;

  /// No description provided for @backupDescription.
  ///
  /// In es, this message translates to:
  /// **'Tus datos viven en este teléfono. Respalda en tu propio Drive, sin crear cuenta en la app.'**
  String get backupDescription;

  /// No description provided for @backupNever.
  ///
  /// In es, this message translates to:
  /// **'Aún no has respaldado'**
  String get backupNever;

  /// No description provided for @backupLast.
  ///
  /// In es, this message translates to:
  /// **'Último respaldo: {date}'**
  String backupLast(String date);

  /// No description provided for @backupNow.
  ///
  /// In es, this message translates to:
  /// **'Respaldar ahora'**
  String get backupNow;

  /// No description provided for @restoreFromDrive.
  ///
  /// In es, this message translates to:
  /// **'Restaurar desde Drive'**
  String get restoreFromDrive;

  /// No description provided for @backupUploading.
  ///
  /// In es, this message translates to:
  /// **'Subiendo respaldo…'**
  String get backupUploading;

  /// No description provided for @backupDone.
  ///
  /// In es, this message translates to:
  /// **'Respaldo completado'**
  String get backupDone;

  /// No description provided for @backupSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando respaldos…'**
  String get backupSearching;

  /// No description provided for @backupNoneInDrive.
  ///
  /// In es, this message translates to:
  /// **'No hay respaldos en tu Drive.'**
  String get backupNoneInDrive;

  /// No description provided for @backupChooseTitle.
  ///
  /// In es, this message translates to:
  /// **'Elige un respaldo'**
  String get backupChooseTitle;

  /// No description provided for @backupRestoreDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Restaurar este respaldo?'**
  String get backupRestoreDialogTitle;

  /// No description provided for @backupRestoreDialogBody.
  ///
  /// In es, this message translates to:
  /// **'Se reemplazarán todos los datos actuales de GymLog por los del respaldo del {date}. Esta acción no se puede deshacer.'**
  String backupRestoreDialogBody(String date);

  /// No description provided for @restore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar'**
  String get restore;

  /// No description provided for @backupRestored.
  ///
  /// In es, this message translates to:
  /// **'Datos restaurados'**
  String get backupRestored;

  /// No description provided for @backupErrNotConfigured.
  ///
  /// In es, this message translates to:
  /// **'Falta configurar Google Drive'**
  String get backupErrNotConfigured;

  /// No description provided for @backupErrAuthCancelled.
  ///
  /// In es, this message translates to:
  /// **'Inicio de sesión cancelado'**
  String get backupErrAuthCancelled;

  /// No description provided for @backupErrNoInternet.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Revisa tu internet e intenta de nuevo.'**
  String get backupErrNoInternet;

  /// No description provided for @backupErrAction.
  ///
  /// In es, this message translates to:
  /// **'No se pudo {action}. Intenta de nuevo.'**
  String backupErrAction(String action);

  /// No description provided for @backupActionBackup.
  ///
  /// In es, this message translates to:
  /// **'respaldar'**
  String get backupActionBackup;

  /// No description provided for @backupActionSearch.
  ///
  /// In es, this message translates to:
  /// **'buscar respaldos'**
  String get backupActionSearch;

  /// No description provided for @backupActionRestore.
  ///
  /// In es, this message translates to:
  /// **'restaurar'**
  String get backupActionRestore;

  /// No description provided for @gymsTitle.
  ///
  /// In es, this message translates to:
  /// **'Gimnasios'**
  String get gymsTitle;

  /// No description provided for @gymsHint.
  ///
  /// In es, this message translates to:
  /// **'Cada gimnasio guarda su unidad. Si cambias de unidad, tus registros se convierten solos.'**
  String get gymsHint;

  /// No description provided for @gymsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes gimnasios. Crea el primero.'**
  String get gymsEmpty;

  /// No description provided for @newGymButton.
  ///
  /// In es, this message translates to:
  /// **'+ Nuevo gimnasio'**
  String get newGymButton;

  /// No description provided for @cannotDeleteOnlyGym.
  ///
  /// In es, this message translates to:
  /// **'No puedes borrar tu único gimnasio.'**
  String get cannotDeleteOnlyGym;

  /// No description provided for @deleteGymTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar \"{name}\"?'**
  String deleteGymTitle(String name);

  /// No description provided for @deleteGymWithWorkouts.
  ///
  /// In es, this message translates to:
  /// **'Tiene {count} entrenamiento(s). Pasarán a \"{target}\". Tus registros se conservan y se muestran convertidos a la unidad que uses.'**
  String deleteGymWithWorkouts(int count, String target);

  /// No description provided for @actionCannotBeUndone.
  ///
  /// In es, this message translates to:
  /// **'Esta acción no se puede deshacer.'**
  String get actionCannotBeUndone;

  /// No description provided for @gymActiveSemantic.
  ///
  /// In es, this message translates to:
  /// **'{name}, gimnasio activo'**
  String gymActiveSemantic(String name);

  /// No description provided for @gymUseSemantic.
  ///
  /// In es, this message translates to:
  /// **'Usar {name}'**
  String gymUseSemantic(String name);

  /// No description provided for @gymActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get gymActive;

  /// No description provided for @gymUseThis.
  ///
  /// In es, this message translates to:
  /// **'Usar este'**
  String get gymUseThis;

  /// No description provided for @gymOptionsTooltip.
  ///
  /// In es, this message translates to:
  /// **'Opciones de {name}'**
  String gymOptionsTooltip(String name);

  /// No description provided for @newGymTitle.
  ///
  /// In es, this message translates to:
  /// **'Nuevo gimnasio'**
  String get newGymTitle;

  /// No description provided for @editGymTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar gimnasio'**
  String get editGymTitle;

  /// No description provided for @gymUnitChangeHint.
  ///
  /// In es, this message translates to:
  /// **'Tus registros se conservan y se muestran convertidos a la unidad que uses.'**
  String get gymUnitChangeHint;

  /// No description provided for @defaultGymName.
  ///
  /// In es, this message translates to:
  /// **'Mi gimnasio'**
  String get defaultGymName;

  /// No description provided for @catalogTitle.
  ///
  /// In es, this message translates to:
  /// **'Catálogo'**
  String get catalogTitle;

  /// No description provided for @chooseExerciseTitle.
  ///
  /// In es, this message translates to:
  /// **'Elegir ejercicio'**
  String get chooseExerciseTitle;

  /// No description provided for @searchExerciseHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar ejercicio, músculo o máquina'**
  String get searchExerciseHint;

  /// No description provided for @filtersTooltip.
  ///
  /// In es, this message translates to:
  /// **'Filtros'**
  String get filtersTooltip;

  /// No description provided for @filtersActiveTooltip.
  ///
  /// In es, this message translates to:
  /// **'Filtros ({count} activos)'**
  String filtersActiveTooltip(int count);

  /// No description provided for @createCustomExerciseTooltip.
  ///
  /// In es, this message translates to:
  /// **'Crear ejercicio propio'**
  String get createCustomExerciseTooltip;

  /// No description provided for @noResults.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get noResults;

  /// No description provided for @filterType.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get filterType;

  /// No description provided for @filterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get filterAll;

  /// No description provided for @filterFreeWeightShort.
  ///
  /// In es, this message translates to:
  /// **'Mancuerna/barra'**
  String get filterFreeWeightShort;

  /// No description provided for @filterMuscle.
  ///
  /// In es, this message translates to:
  /// **'Músculo'**
  String get filterMuscle;

  /// No description provided for @clearFilters.
  ///
  /// In es, this message translates to:
  /// **'Limpiar filtros'**
  String get clearFilters;

  /// No description provided for @addExerciseTooltip.
  ///
  /// In es, this message translates to:
  /// **'Agregar {name}'**
  String addExerciseTooltip(String name);

  /// No description provided for @editExerciseTooltip.
  ///
  /// In es, this message translates to:
  /// **'Editar ejercicio'**
  String get editExerciseTooltip;

  /// No description provided for @photosLabel.
  ///
  /// In es, this message translates to:
  /// **'Fotos'**
  String get photosLabel;

  /// No description provided for @photoIndexOfTotal.
  ///
  /// In es, this message translates to:
  /// **'Foto {index} de {total}'**
  String photoIndexOfTotal(int index, int total);

  /// No description provided for @addPhotosSemantic.
  ///
  /// In es, this message translates to:
  /// **'Agregar fotos'**
  String get addPhotosSemantic;

  /// No description provided for @musclesLabel.
  ///
  /// In es, this message translates to:
  /// **'Músculos'**
  String get musclesLabel;

  /// No description provided for @howToDoIt.
  ///
  /// In es, this message translates to:
  /// **'Cómo hacerlo'**
  String get howToDoIt;

  /// No description provided for @lastRecordHeader.
  ///
  /// In es, this message translates to:
  /// **'Último registro · {when}'**
  String lastRecordHeader(String when);

  /// No description provided for @addToWorkout.
  ///
  /// In es, this message translates to:
  /// **'Agregar al entrenamiento'**
  String get addToWorkout;

  /// No description provided for @editExerciseTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar ejercicio'**
  String get editExerciseTitle;

  /// No description provided for @customExerciseTitle.
  ///
  /// In es, this message translates to:
  /// **'Ejercicio propio'**
  String get customExerciseTitle;

  /// No description provided for @photosCountOfMax.
  ///
  /// In es, this message translates to:
  /// **'{count} de {max}'**
  String photosCountOfMax(int count, int max);

  /// No description provided for @photosHelpHint.
  ///
  /// In es, this message translates to:
  /// **'En la galería puedes elegir varias fotos.\nMantén presionada una foto y arrástrala para cambiar el orden; la primera es la portada.'**
  String get photosHelpHint;

  /// No description provided for @bodyweightNoWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso corporal (sin peso)'**
  String get bodyweightNoWeight;

  /// No description provided for @musclesWorked.
  ///
  /// In es, this message translates to:
  /// **'Músculos trabajados'**
  String get musclesWorked;

  /// No description provided for @chooseAtLeastOneMuscle.
  ///
  /// In es, this message translates to:
  /// **'Elige al menos un músculo'**
  String get chooseAtLeastOneMuscle;

  /// No description provided for @saveExercise.
  ///
  /// In es, this message translates to:
  /// **'Guardar ejercicio'**
  String get saveExercise;

  /// No description provided for @deleteExercise.
  ///
  /// In es, this message translates to:
  /// **'Borrar ejercicio'**
  String get deleteExercise;

  /// No description provided for @cannotDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'No se puede borrar'**
  String get cannotDeleteTitle;

  /// No description provided for @cannotDeleteExerciseBody.
  ///
  /// In es, this message translates to:
  /// **'Este ejercicio ya tiene series registradas en tus entrenamientos. Borrarlo dejaría esos entrenamientos incompletos.'**
  String get cannotDeleteExerciseBody;

  /// No description provided for @deleteExerciseDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar ejercicio?'**
  String get deleteExerciseDialogTitle;

  /// No description provided for @deleteExerciseDialogBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrará \"{name}\".'**
  String deleteExerciseDialogBody(String name);

  /// No description provided for @coverBadge.
  ///
  /// In es, this message translates to:
  /// **'Portada'**
  String get coverBadge;

  /// No description provided for @exerciseNameEmptyError.
  ///
  /// In es, this message translates to:
  /// **'Escribe un nombre'**
  String get exerciseNameEmptyError;

  /// No description provided for @exerciseNameDuplicateError.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un ejercicio con ese nombre'**
  String get exerciseNameDuplicateError;

  /// No description provided for @hello.
  ///
  /// In es, this message translates to:
  /// **'Hola'**
  String get hello;

  /// No description provided for @helloName.
  ///
  /// In es, this message translates to:
  /// **'Hola, {name}'**
  String helloName(String name);

  /// No description provided for @workoutInProgress.
  ///
  /// In es, this message translates to:
  /// **'Entrenamiento en curso · {day}'**
  String workoutInProgress(String day);

  /// No description provided for @continueAction.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get continueAction;

  /// No description provided for @logWorkout.
  ///
  /// In es, this message translates to:
  /// **'Registrar entrenamiento'**
  String get logWorkout;

  /// No description provided for @logWorkoutSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Elige día y horario para empezar'**
  String get logWorkoutSubtitle;

  /// No description provided for @recentWorkouts.
  ///
  /// In es, this message translates to:
  /// **'Últimos entrenamientos'**
  String get recentWorkouts;

  /// No description provided for @noWorkoutsYet.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay entrenamientos'**
  String get noWorkoutsYet;

  /// No description provided for @exerciseCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 ejercicio} other{{count} ejercicios}}'**
  String exerciseCount(int count);

  /// No description provided for @setCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 serie} other{{count} series}}'**
  String setCount(int count);

  /// No description provided for @profileSemantic.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get profileSemantic;

  /// No description provided for @workoutsThisWeek.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 entreno esta semana} other{{count} entrenos esta semana}}'**
  String workoutsThisWeek(int count);

  /// No description provided for @viewReportArrow.
  ///
  /// In es, this message translates to:
  /// **'Ver reporte ›'**
  String get viewReportArrow;

  /// No description provided for @daySetsSemantic.
  ///
  /// In es, this message translates to:
  /// **'{day}: {count} series'**
  String daySetsSemantic(String day, int count);

  /// No description provided for @newWorkoutTitle.
  ///
  /// In es, this message translates to:
  /// **'Nuevo entrenamiento'**
  String get newWorkoutTitle;

  /// No description provided for @dayLabel.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get dayLabel;

  /// No description provided for @changeDaySemantic.
  ///
  /// In es, this message translates to:
  /// **'Cambiar día'**
  String get changeDaySemantic;

  /// No description provided for @timeSlotLabel.
  ///
  /// In es, this message translates to:
  /// **'Horario'**
  String get timeSlotLabel;

  /// No description provided for @gymLabel.
  ///
  /// In es, this message translates to:
  /// **'Gimnasio'**
  String get gymLabel;

  /// No description provided for @changeGymSemantic.
  ///
  /// In es, this message translates to:
  /// **'Cambiar gimnasio'**
  String get changeGymSemantic;

  /// No description provided for @startAction.
  ///
  /// In es, this message translates to:
  /// **'Empezar'**
  String get startAction;

  /// No description provided for @workoutTitle.
  ///
  /// In es, this message translates to:
  /// **'Entrenamiento'**
  String get workoutTitle;

  /// No description provided for @addFirstExercise.
  ///
  /// In es, this message translates to:
  /// **'Agrega tu primer ejercicio'**
  String get addFirstExercise;

  /// No description provided for @addExerciseButton.
  ///
  /// In es, this message translates to:
  /// **'+ Agregar ejercicio'**
  String get addExerciseButton;

  /// No description provided for @finishWorkoutButton.
  ///
  /// In es, this message translates to:
  /// **'Terminar entrenamiento'**
  String get finishWorkoutButton;

  /// No description provided for @finishWorkoutDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Terminar entrenamiento?'**
  String get finishWorkoutDialogTitle;

  /// No description provided for @finishWorkoutEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'No tiene ejercicios: se descartará.'**
  String get finishWorkoutEmptyBody;

  /// No description provided for @finishWorkoutSummaryBody.
  ///
  /// In es, this message translates to:
  /// **'Se guardará con {exercises} y {sets}.'**
  String finishWorkoutSummaryBody(String exercises, String sets);

  /// No description provided for @discard.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get discard;

  /// No description provided for @finish.
  ///
  /// In es, this message translates to:
  /// **'Terminar'**
  String get finish;

  /// No description provided for @removeExerciseTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar {name}?'**
  String removeExerciseTitle(String name);

  /// No description provided for @removeExerciseBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán sus series.'**
  String get removeExerciseBody;

  /// No description provided for @removeExerciseTooltip.
  ///
  /// In es, this message translates to:
  /// **'Quitar {name}'**
  String removeExerciseTooltip(String name);

  /// No description provided for @reorderExerciseSemantic.
  ///
  /// In es, this message translates to:
  /// **'Reordenar {name}'**
  String reorderExerciseSemantic(String name);

  /// No description provided for @modePerSet.
  ///
  /// In es, this message translates to:
  /// **'Serie por serie'**
  String get modePerSet;

  /// No description provided for @modeSameForAll.
  ///
  /// In es, this message translates to:
  /// **'Igual para todas'**
  String get modeSameForAll;

  /// No description provided for @setColumnHeader.
  ///
  /// In es, this message translates to:
  /// **'Serie'**
  String get setColumnHeader;

  /// No description provided for @repsColumnHeader.
  ///
  /// In es, this message translates to:
  /// **'Reps'**
  String get repsColumnHeader;

  /// No description provided for @weightColumnHeader.
  ///
  /// In es, this message translates to:
  /// **'Peso ({unit})'**
  String weightColumnHeader(String unit);

  /// No description provided for @addSetButton.
  ///
  /// In es, this message translates to:
  /// **'+ Agregar serie'**
  String get addSetButton;

  /// No description provided for @sameForAllTip.
  ///
  /// In es, this message translates to:
  /// **'Tip: usa \"Igual para todas\" para llenar todas las series con las mismas reps y peso en un paso.'**
  String get sameForAllTip;

  /// No description provided for @repsOfSetLabel.
  ///
  /// In es, this message translates to:
  /// **'Repeticiones de la serie {index}'**
  String repsOfSetLabel(int index);

  /// No description provided for @weightOfSetLabel.
  ///
  /// In es, this message translates to:
  /// **'Peso de la serie {index}'**
  String weightOfSetLabel(int index);

  /// No description provided for @removeSetTooltip.
  ///
  /// In es, this message translates to:
  /// **'Quitar serie {index}'**
  String removeSetTooltip(int index);

  /// No description provided for @setsLabel.
  ///
  /// In es, this message translates to:
  /// **'Series'**
  String get setsLabel;

  /// No description provided for @repsLabel.
  ///
  /// In es, this message translates to:
  /// **'Repeticiones'**
  String get repsLabel;

  /// No description provided for @lessLabel.
  ///
  /// In es, this message translates to:
  /// **'Menos {label}'**
  String lessLabel(String label);

  /// No description provided for @moreLabel.
  ///
  /// In es, this message translates to:
  /// **'Más {label}'**
  String moreLabel(String label);

  /// No description provided for @limitsText.
  ///
  /// In es, this message translates to:
  /// **'series y repeticiones entre 1 y {maxReps}, peso mayor que 0 y hasta {maxWeight} {unit}.'**
  String limitsText(int maxReps, String maxWeight, String unit);

  /// No description provided for @checkValuesError.
  ///
  /// In es, this message translates to:
  /// **'Revisa los valores: {limits}'**
  String checkValuesError(String limits);

  /// No description provided for @checkRedSetsError.
  ///
  /// In es, this message translates to:
  /// **'Revisa las series en rojo: {limits}'**
  String checkRedSetsError(String limits);

  /// No description provided for @checkRepsWeightBeforeAdd.
  ///
  /// In es, this message translates to:
  /// **'Revisa repeticiones y peso antes de agregar la serie'**
  String get checkRepsWeightBeforeAdd;

  /// No description provided for @fixSetBeforeAdd.
  ///
  /// In es, this message translates to:
  /// **'Corrige la serie {index} antes de agregar otra'**
  String fixSetBeforeAdd(int index);

  /// No description provided for @sameModeSummaryWithWeight.
  ///
  /// In es, this message translates to:
  /// **'Se registrarán {sets} de {reps} con {weight} {unit}. Después puedes editar cada serie.'**
  String sameModeSummaryWithWeight(
    String sets,
    String reps,
    String weight,
    String unit,
  );

  /// No description provided for @sameModeSummaryNoWeight.
  ///
  /// In es, this message translates to:
  /// **'Se registrarán {sets} de {reps}. Después puedes editar cada serie.'**
  String sameModeSummaryNoWeight(String sets, String reps);

  /// No description provided for @repCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 repetición} other{{count} repeticiones}}'**
  String repCount(int count);

  /// No description provided for @reportTitle.
  ///
  /// In es, this message translates to:
  /// **'Reporte'**
  String get reportTitle;

  /// No description provided for @shareAction.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get shareAction;

  /// No description provided for @statWorkouts.
  ///
  /// In es, this message translates to:
  /// **'Entrenos'**
  String get statWorkouts;

  /// No description provided for @statCurrentStreak.
  ///
  /// In es, this message translates to:
  /// **'Racha actual'**
  String get statCurrentStreak;

  /// No description provided for @statStreakShort.
  ///
  /// In es, this message translates to:
  /// **'Racha'**
  String get statStreakShort;

  /// No description provided for @statSets.
  ///
  /// In es, this message translates to:
  /// **'Series'**
  String get statSets;

  /// No description provided for @dayCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día} other{{count} días}}'**
  String dayCount(int count);

  /// No description provided for @mostWorkedMuscles.
  ///
  /// In es, this message translates to:
  /// **'Músculos más trabajados'**
  String get mostWorkedMuscles;

  /// No description provided for @noSetsThisMonth.
  ///
  /// In es, this message translates to:
  /// **'Sin series este mes. Registra un entrenamiento para verlo aquí.'**
  String get noSetsThisMonth;

  /// No description provided for @musclePercentSemantic.
  ///
  /// In es, this message translates to:
  /// **'{name}: {percent} por ciento de las series'**
  String musclePercentSemantic(String name, int percent);

  /// No description provided for @prevMonthTooltip.
  ///
  /// In es, this message translates to:
  /// **'Mes anterior'**
  String get prevMonthTooltip;

  /// No description provided for @nextMonthTooltip.
  ///
  /// In es, this message translates to:
  /// **'Mes siguiente'**
  String get nextMonthTooltip;

  /// No description provided for @heatLess.
  ///
  /// In es, this message translates to:
  /// **'Menos '**
  String get heatLess;

  /// No description provided for @heatMoreSets.
  ///
  /// In es, this message translates to:
  /// **' Más series'**
  String get heatMoreSets;

  /// No description provided for @heatDayFutureSemantic.
  ///
  /// In es, this message translates to:
  /// **'{day} de {month}: día futuro'**
  String heatDayFutureSemantic(int day, String month);

  /// No description provided for @heatDayNoSetsSemantic.
  ///
  /// In es, this message translates to:
  /// **'{day} de {month}: sin series'**
  String heatDayNoSetsSemantic(int day, String month);

  /// No description provided for @heatDaySetsSemantic.
  ///
  /// In es, this message translates to:
  /// **'{day} de {month}: {sets} series'**
  String heatDaySetsSemantic(int day, String month, int sets);

  /// No description provided for @progressTitle.
  ///
  /// In es, this message translates to:
  /// **'Progreso'**
  String get progressTitle;

  /// No description provided for @viewReport.
  ///
  /// In es, this message translates to:
  /// **'Ver reporte'**
  String get viewReport;

  /// No description provided for @changeExerciseSemantic.
  ///
  /// In es, this message translates to:
  /// **'Cambiar ejercicio, actual: {name}'**
  String changeExerciseSemantic(String name);

  /// No description provided for @maxWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso máximo'**
  String get maxWeight;

  /// No description provided for @lastVolume.
  ///
  /// In es, this message translates to:
  /// **'Volumen último'**
  String get lastVolume;

  /// No description provided for @volume.
  ///
  /// In es, this message translates to:
  /// **'Volumen'**
  String get volume;

  /// No description provided for @noWeightsLogged.
  ///
  /// In es, this message translates to:
  /// **'Este ejercicio no tiene pesos registrados.'**
  String get noWeightsLogged;

  /// No description provided for @weightsUnitHint.
  ///
  /// In es, this message translates to:
  /// **'Los pesos se muestran en la unidad que elijas, aunque los hayas registrado en otro gimnasio.'**
  String get weightsUnitHint;

  /// No description provided for @shareProgress.
  ///
  /// In es, this message translates to:
  /// **'Compartir progreso'**
  String get shareProgress;

  /// No description provided for @progressEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay datos. Registra un entrenamiento y aquí verás cómo avanzas en cada ejercicio.'**
  String get progressEmpty;

  /// No description provided for @singleLogChart.
  ///
  /// In es, this message translates to:
  /// **'Un solo registro: {value} {unit} el {date}'**
  String singleLogChart(String value, String unit, String date);

  /// No description provided for @chartSemantic.
  ///
  /// In es, this message translates to:
  /// **'Gráfica de progreso con {count} registros, de {first} a {last} {unit}'**
  String chartSemantic(int count, String first, String last, String unit);

  /// No description provided for @shareLocalNotice.
  ///
  /// In es, this message translates to:
  /// **'Se genera una imagen en tu teléfono. No se sube nada a ningún servidor.'**
  String get shareLocalNotice;

  /// No description provided for @shareLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar tus datos.'**
  String get shareLoadError;

  /// No description provided for @shareWhatToInclude.
  ///
  /// In es, this message translates to:
  /// **'Qué incluir'**
  String get shareWhatToInclude;

  /// No description provided for @sharePrivacyNotice.
  ///
  /// In es, this message translates to:
  /// **'Tu peso corporal y notas nunca se incluyen.'**
  String get sharePrivacyNotice;

  /// No description provided for @saveImage.
  ///
  /// In es, this message translates to:
  /// **'Guardar imagen'**
  String get saveImage;

  /// No description provided for @imageSaved.
  ///
  /// In es, this message translates to:
  /// **'Imagen guardada en tu galería.'**
  String get imageSaved;

  /// No description provided for @imageSaveNoPermission.
  ///
  /// In es, this message translates to:
  /// **'Sin permiso para guardar la imagen.'**
  String get imageSaveNoPermission;

  /// No description provided for @actionFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo completar la acción.'**
  String get actionFailed;

  /// No description provided for @formatLabel.
  ///
  /// In es, this message translates to:
  /// **'Formato'**
  String get formatLabel;

  /// No description provided for @formatSquare.
  ///
  /// In es, this message translates to:
  /// **'Cuadrada'**
  String get formatSquare;

  /// No description provided for @formatStory.
  ///
  /// In es, this message translates to:
  /// **'Historia'**
  String get formatStory;

  /// No description provided for @periodThisWeek.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get periodThisWeek;

  /// No description provided for @periodThisMonth.
  ///
  /// In es, this message translates to:
  /// **'Este mes'**
  String get periodThisMonth;

  /// No description provided for @periodLast90Days.
  ///
  /// In es, this message translates to:
  /// **'Últimos 90 días'**
  String get periodLast90Days;

  /// No description provided for @toggleHeatCalendar.
  ///
  /// In es, this message translates to:
  /// **'Calendario de calor'**
  String get toggleHeatCalendar;

  /// No description provided for @toggleStreakAndWorkouts.
  ///
  /// In es, this message translates to:
  /// **'Racha y entrenos'**
  String get toggleStreakAndWorkouts;

  /// No description provided for @toggleMaxWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso máximo por ejercicio'**
  String get toggleMaxWeight;

  /// No description provided for @toggleMostWorkedMuscles.
  ///
  /// In es, this message translates to:
  /// **'Músculos más trabajados'**
  String get toggleMostWorkedMuscles;

  /// No description provided for @toggleProfile.
  ///
  /// In es, this message translates to:
  /// **'Mi nombre y foto'**
  String get toggleProfile;

  /// No description provided for @toggleGymName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del gimnasio'**
  String get toggleGymName;

  /// No description provided for @shareEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay nada que compartir'**
  String get shareEmptyTitle;

  /// No description provided for @shareEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Registra un entrenamiento en este periodo y aquí aparecerá tu progreso.'**
  String get shareEmptyBody;

  /// No description provided for @recordsTitle.
  ///
  /// In es, this message translates to:
  /// **'Récords'**
  String get recordsTitle;

  /// No description provided for @catalogTabStrength.
  ///
  /// In es, this message translates to:
  /// **'Fuerza'**
  String get catalogTabStrength;

  /// No description provided for @catalogTabCardio.
  ///
  /// In es, this message translates to:
  /// **'Cardio'**
  String get catalogTabCardio;

  /// No description provided for @catalogTabFlexibility.
  ///
  /// In es, this message translates to:
  /// **'Flexibilidad'**
  String get catalogTabFlexibility;

  /// No description provided for @catalogTabCustom.
  ///
  /// In es, this message translates to:
  /// **'Propios'**
  String get catalogTabCustom;

  /// No description provided for @cardioActivitiesTitle.
  ///
  /// In es, this message translates to:
  /// **'Actividades de cardio'**
  String get cardioActivitiesTitle;

  /// No description provided for @searchExerciseOrActivityHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar ejercicio o actividad'**
  String get searchExerciseOrActivityHint;

  /// No description provided for @logActivityTodayTitle.
  ///
  /// In es, this message translates to:
  /// **'Registro de hoy'**
  String get logActivityTodayTitle;

  /// No description provided for @activityDurationLabel.
  ///
  /// In es, this message translates to:
  /// **'Duración'**
  String get activityDurationLabel;

  /// No description provided for @activityDistanceLabel.
  ///
  /// In es, this message translates to:
  /// **'Distancia'**
  String get activityDistanceLabel;

  /// No description provided for @activityLapsLabel.
  ///
  /// In es, this message translates to:
  /// **'Largos'**
  String get activityLapsLabel;

  /// No description provided for @activityPaceLabel.
  ///
  /// In es, this message translates to:
  /// **'Ritmo'**
  String get activityPaceLabel;

  /// No description provided for @activityStepsLabel.
  ///
  /// In es, this message translates to:
  /// **'Pasos'**
  String get activityStepsLabel;

  /// No description provided for @activityJumpsLabel.
  ///
  /// In es, this message translates to:
  /// **'Saltos'**
  String get activityJumpsLabel;

  /// No description provided for @activityCaloriesLabel.
  ///
  /// In es, this message translates to:
  /// **'Calorías estimadas'**
  String get activityCaloriesLabel;

  /// No description provided for @activityCaloriesHint.
  ///
  /// In es, this message translates to:
  /// **'según duración'**
  String get activityCaloriesHint;

  /// No description provided for @activityCountsAsWorkout.
  ///
  /// In es, this message translates to:
  /// **'Cuenta como entreno del día, igual que las series.'**
  String get activityCountsAsWorkout;

  /// No description provided for @saveActivityAction.
  ///
  /// In es, this message translates to:
  /// **'Guardar actividad'**
  String get saveActivityAction;

  /// No description provided for @activitySavedMessage.
  ///
  /// In es, this message translates to:
  /// **'Actividad guardada'**
  String get activitySavedMessage;

  /// No description provided for @activityDurationError.
  ///
  /// In es, this message translates to:
  /// **'Ingresa una duración mayor a 0'**
  String get activityDurationError;

  /// No description provided for @logActivityTooltip.
  ///
  /// In es, this message translates to:
  /// **'Registrar {name}'**
  String logActivityTooltip(String name);

  /// No description provided for @heatDayActivitySemantic.
  ///
  /// In es, this message translates to:
  /// **'{day} de {month}, actividad de cardio'**
  String heatDayActivitySemantic(int day, String month);

  /// No description provided for @cardioHistoryTitle.
  ///
  /// In es, this message translates to:
  /// **'Actividades de cardio'**
  String get cardioHistoryTitle;

  /// No description provided for @cardioEmptyCustom.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes ejercicios propios.'**
  String get cardioEmptyCustom;

  /// No description provided for @bodyMeasurementsUnitLabel.
  ///
  /// In es, this message translates to:
  /// **'Medidas del cuerpo'**
  String get bodyMeasurementsUnitLabel;

  /// No description provided for @unitCentimeters.
  ///
  /// In es, this message translates to:
  /// **'Centímetros (cm)'**
  String get unitCentimeters;

  /// No description provided for @unitInches.
  ///
  /// In es, this message translates to:
  /// **'Pulgadas (in)'**
  String get unitInches;

  /// No description provided for @bodyMeasurementsUnitHint.
  ///
  /// In es, this message translates to:
  /// **'Se usa para registrar y mostrar tus medidas corporales.'**
  String get bodyMeasurementsUnitHint;

  /// No description provided for @progressTabExercises.
  ///
  /// In es, this message translates to:
  /// **'Ejercicios'**
  String get progressTabExercises;

  /// No description provided for @progressTabMeasurements.
  ///
  /// In es, this message translates to:
  /// **'Medidas'**
  String get progressTabMeasurements;

  /// No description provided for @measurementsTitle.
  ///
  /// In es, this message translates to:
  /// **'Medidas'**
  String get measurementsTitle;

  /// No description provided for @measurementsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tu cuerpo, semana a semana'**
  String get measurementsSubtitle;

  /// No description provided for @measurementsWeightLabel.
  ///
  /// In es, this message translates to:
  /// **'Peso'**
  String get measurementsWeightLabel;

  /// No description provided for @measurementsDeltaSince.
  ///
  /// In es, this message translates to:
  /// **'{delta} desde {date}'**
  String measurementsDeltaSince(String delta, String date);

  /// No description provided for @measurementsRange1m.
  ///
  /// In es, this message translates to:
  /// **'1 m'**
  String get measurementsRange1m;

  /// No description provided for @measurementsRange3m.
  ///
  /// In es, this message translates to:
  /// **'3 m'**
  String get measurementsRange3m;

  /// No description provided for @measurementsRange6m.
  ///
  /// In es, this message translates to:
  /// **'6 m'**
  String get measurementsRange6m;

  /// No description provided for @measurementsRangeAll.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get measurementsRangeAll;

  /// No description provided for @measurementsNoWeight.
  ///
  /// In es, this message translates to:
  /// **'Sin peso registrado en este rango.'**
  String get measurementsNoWeight;

  /// No description provided for @measurementsBodyModelTitle.
  ///
  /// In es, this message translates to:
  /// **'Modelo corporal'**
  String get measurementsBodyModelTitle;

  /// No description provided for @measurementsTapToLogHint.
  ///
  /// In es, this message translates to:
  /// **'Toca un punto del modelo para registrar esa medida'**
  String get measurementsTapToLogHint;

  /// No description provided for @measurementsLogAction.
  ///
  /// In es, this message translates to:
  /// **'Registrar medidas'**
  String get measurementsLogAction;

  /// No description provided for @measurementsCompareAction.
  ///
  /// In es, this message translates to:
  /// **'Comparar y animar'**
  String get measurementsCompareAction;

  /// No description provided for @measurementsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes medidas registradas. Registra tu peso o circunferencias para ver tu evolución.'**
  String get measurementsEmpty;

  /// No description provided for @measurementsNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva medida'**
  String get measurementsNewTitle;

  /// No description provided for @measurementsDateToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy · {date}'**
  String measurementsDateToday(String date);

  /// No description provided for @measurementsFieldWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso'**
  String get measurementsFieldWeight;

  /// No description provided for @measurementsFieldWaist.
  ///
  /// In es, this message translates to:
  /// **'Cintura'**
  String get measurementsFieldWaist;

  /// No description provided for @measurementsFieldChest.
  ///
  /// In es, this message translates to:
  /// **'Pecho'**
  String get measurementsFieldChest;

  /// No description provided for @measurementsFieldArm.
  ///
  /// In es, this message translates to:
  /// **'Brazo'**
  String get measurementsFieldArm;

  /// No description provided for @measurementsFieldStomach.
  ///
  /// In es, this message translates to:
  /// **'Estómago'**
  String get measurementsFieldStomach;

  /// No description provided for @measurementsFieldHip.
  ///
  /// In es, this message translates to:
  /// **'Cadera'**
  String get measurementsFieldHip;

  /// No description provided for @measurementsFieldThigh.
  ///
  /// In es, this message translates to:
  /// **'Muslo'**
  String get measurementsFieldThigh;

  /// No description provided for @measurementsFieldCalf.
  ///
  /// In es, this message translates to:
  /// **'Pantorrilla'**
  String get measurementsFieldCalf;

  /// No description provided for @measurementsUnitHint.
  ///
  /// In es, this message translates to:
  /// **'Unidad: {weightUnit} y {lengthUnit} (cambia en Ajustes)'**
  String measurementsUnitHint(String weightUnit, String lengthUnit);

  /// No description provided for @measurementsSaveButton.
  ///
  /// In es, this message translates to:
  /// **'Guardar medidas'**
  String get measurementsSaveButton;

  /// No description provided for @measurementsSavedMessage.
  ///
  /// In es, this message translates to:
  /// **'Medidas guardadas'**
  String get measurementsSavedMessage;

  /// No description provided for @measurementsValidationEmpty.
  ///
  /// In es, this message translates to:
  /// **'Ingresa al menos una medida válida.'**
  String get measurementsValidationEmpty;

  /// No description provided for @measurementsCompareTitle.
  ///
  /// In es, this message translates to:
  /// **'Mi progreso corporal'**
  String get measurementsCompareTitle;

  /// No description provided for @measurementsCompareSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{start} · {end}'**
  String measurementsCompareSubtitle(String start, String end);

  /// No description provided for @measurementsTimelineLabel.
  ///
  /// In es, this message translates to:
  /// **'Línea de tiempo'**
  String get measurementsTimelineLabel;

  /// No description provided for @measurementsCompareHint.
  ///
  /// In es, this message translates to:
  /// **'El modelo se transforma entre fechas al reproducir.'**
  String get measurementsCompareHint;

  /// No description provided for @measurementsCompareNeedTwo.
  ///
  /// In es, this message translates to:
  /// **'Registra al menos dos fechas distintas para comparar y animar tu progreso.'**
  String get measurementsCompareNeedTwo;

  /// No description provided for @measurementsTodayShort.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get measurementsTodayShort;

  /// No description provided for @measurementsPlaySemantic.
  ///
  /// In es, this message translates to:
  /// **'Reproducir animación'**
  String get measurementsPlaySemantic;

  /// No description provided for @measurementsPauseSemantic.
  ///
  /// In es, this message translates to:
  /// **'Pausar animación'**
  String get measurementsPauseSemantic;

  /// No description provided for @exerciseMenuTooltip.
  ///
  /// In es, this message translates to:
  /// **'Opciones de {name}'**
  String exerciseMenuTooltip(String name);

  /// No description provided for @changeExerciseAction.
  ///
  /// In es, this message translates to:
  /// **'Cambiar ejercicio'**
  String get changeExerciseAction;

  /// No description provided for @changeExerciseKeepSetsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Sin series registradas} =1{Conserva tu 1 serie} other{Conserva tus {count} series}}'**
  String changeExerciseKeepSetsSubtitle(int count);

  /// No description provided for @addExerciseNoteAction.
  ///
  /// In es, this message translates to:
  /// **'Agregar nota'**
  String get addExerciseNoteAction;

  /// No description provided for @editExerciseNoteAction.
  ///
  /// In es, this message translates to:
  /// **'Editar nota'**
  String get editExerciseNoteAction;

  /// No description provided for @exerciseNoteDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'Nota del ejercicio'**
  String get exerciseNoteDialogTitle;

  /// No description provided for @exerciseNoteHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Asiento en 4, agarre cerrado...'**
  String get exerciseNoteHint;

  /// No description provided for @removeExerciseAndSetsAction.
  ///
  /// In es, this message translates to:
  /// **'Quitar ejercicio y sus series'**
  String get removeExerciseAndSetsAction;

  /// No description provided for @changeExerciseTitle.
  ///
  /// In es, this message translates to:
  /// **'Cambiar ejercicio'**
  String get changeExerciseTitle;

  /// No description provided for @changeExerciseNowLabel.
  ///
  /// In es, this message translates to:
  /// **'Ahora'**
  String get changeExerciseNowLabel;

  /// No description provided for @changeExerciseEquivalentsTitle.
  ///
  /// In es, this message translates to:
  /// **'Recomendados (mismo músculo)'**
  String get changeExerciseEquivalentsTitle;

  /// No description provided for @equivalentBadge.
  ///
  /// In es, this message translates to:
  /// **'Equivalente'**
  String get equivalentBadge;

  /// No description provided for @changeExerciseNoEquivalents.
  ///
  /// In es, this message translates to:
  /// **'No hay ejercicios parecidos para este músculo.'**
  String get changeExerciseNoEquivalents;

  /// No description provided for @changeExerciseOthersTitle.
  ///
  /// In es, this message translates to:
  /// **'Otros ejercicios'**
  String get changeExerciseOthersTitle;

  /// No description provided for @searchFullCatalogButton.
  ///
  /// In es, this message translates to:
  /// **'Buscar en todo el catálogo'**
  String get searchFullCatalogButton;

  /// No description provided for @nonEquivalentHint.
  ///
  /// In es, this message translates to:
  /// **'Si eliges uno no equivalente, las series se pasan igual pero te avisamos que cambia el músculo.'**
  String get nonEquivalentHint;

  /// No description provided for @sameExerciseSelectedMessage.
  ///
  /// In es, this message translates to:
  /// **'Ya es el ejercicio actual.'**
  String get sameExerciseSelectedMessage;

  /// No description provided for @confirmChangeTitle.
  ///
  /// In es, this message translates to:
  /// **'Confirmar cambio'**
  String get confirmChangeTitle;

  /// No description provided for @changeFromLabel.
  ///
  /// In es, this message translates to:
  /// **'De'**
  String get changeFromLabel;

  /// No description provided for @changeToLabel.
  ///
  /// In es, this message translates to:
  /// **'A'**
  String get changeToLabel;

  /// No description provided for @nonEquivalentMuscleWarning.
  ///
  /// In es, this message translates to:
  /// **'Este ejercicio no es equivalente: cambia el músculo primario ({fromMuscle} → {toMuscle}). Las series se pasan igual.'**
  String nonEquivalentMuscleWarning(String fromMuscle, String toMuscle);

  /// No description provided for @nonEquivalentKindWarning.
  ///
  /// In es, this message translates to:
  /// **'Cambia el equipo ({fromKind} → {toKind}): revisa el peso.'**
  String nonEquivalentKindWarning(String fromKind, String toKind);

  /// No description provided for @mergeIntoExistingNotice.
  ///
  /// In es, this message translates to:
  /// **'{name} ya está en esta sesión: las series se fusionarán al final.'**
  String mergeIntoExistingNotice(String name);

  /// No description provided for @setsToTransferTitle.
  ///
  /// In es, this message translates to:
  /// **'Series que se pasan'**
  String get setsToTransferTitle;

  /// No description provided for @setNumberLabel.
  ///
  /// In es, this message translates to:
  /// **'Serie {index}'**
  String setNumberLabel(int index);

  /// No description provided for @setValuesToFillLabel.
  ///
  /// In es, this message translates to:
  /// **'Por capturar'**
  String get setValuesToFillLabel;

  /// No description provided for @noSetsToTransferLabel.
  ///
  /// In es, this message translates to:
  /// **'Aún sin series registradas'**
  String get noSetsToTransferLabel;

  /// No description provided for @keepWeightAndRepsLabel.
  ///
  /// In es, this message translates to:
  /// **'Conservar peso y repeticiones'**
  String get keepWeightAndRepsLabel;

  /// No description provided for @keepWeightAndRepsHint.
  ///
  /// In es, this message translates to:
  /// **'Puedes ajustarlos después'**
  String get keepWeightAndRepsHint;

  /// No description provided for @clearWeightAndRepsHint.
  ///
  /// In es, this message translates to:
  /// **'Pasarán vacías para volver a capturarlas'**
  String get clearWeightAndRepsHint;

  /// No description provided for @progressPerExerciseNotice.
  ///
  /// In es, this message translates to:
  /// **'El progreso del gráfico se guarda por ejercicio: estas series cuentan para {toName} y dejan de contar para {fromName}.'**
  String progressPerExerciseNotice(String toName, String fromName);

  /// No description provided for @confirmChangeButton.
  ///
  /// In es, this message translates to:
  /// **'Cambiar y conservar series'**
  String get confirmChangeButton;

  /// No description provided for @exportCsvTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportar entrenos (CSV)'**
  String get exportCsvTitle;

  /// No description provided for @exportCsvDescription.
  ///
  /// In es, this message translates to:
  /// **'Una fila por serie, para abrir en Excel o Sheets.'**
  String get exportCsvDescription;

  /// No description provided for @exportCsvError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo exportar.'**
  String get exportCsvError;

  /// No description provided for @newRecord.
  ///
  /// In es, this message translates to:
  /// **'🏆 ¡Nuevo récord de peso!'**
  String get newRecord;

  /// No description provided for @restTimerTitle.
  ///
  /// In es, this message translates to:
  /// **'Descanso'**
  String get restTimerTitle;

  /// No description provided for @restTimerDone.
  ///
  /// In es, this message translates to:
  /// **'¡Listo!'**
  String get restTimerDone;

  /// No description provided for @restTimerStop.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get restTimerStop;

  /// No description provided for @repeatLastWorkout.
  ///
  /// In es, this message translates to:
  /// **'Repetir el último entreno'**
  String get repeatLastWorkout;

  /// No description provided for @routineLabel.
  ///
  /// In es, this message translates to:
  /// **'Rutina'**
  String get routineLabel;

  /// No description provided for @noRoutine.
  ///
  /// In es, this message translates to:
  /// **'Sin rutina'**
  String get noRoutine;

  /// No description provided for @newRoutine.
  ///
  /// In es, this message translates to:
  /// **'Nueva rutina'**
  String get newRoutine;

  /// No description provided for @editRoutine.
  ///
  /// In es, this message translates to:
  /// **'Editar rutina'**
  String get editRoutine;

  /// No description provided for @editRoutineTooltip.
  ///
  /// In es, this message translates to:
  /// **'Editar {name}'**
  String editRoutineTooltip(String name);

  /// No description provided for @changeRoutineSemantic.
  ///
  /// In es, this message translates to:
  /// **'Cambiar rutina'**
  String get changeRoutineSemantic;

  /// No description provided for @routineNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la rutina'**
  String get routineNameLabel;

  /// No description provided for @saveRoutine.
  ///
  /// In es, this message translates to:
  /// **'Guardar rutina'**
  String get saveRoutine;

  /// No description provided for @saveAsRoutine.
  ///
  /// In es, this message translates to:
  /// **'Guardar como rutina'**
  String get saveAsRoutine;

  /// No description provided for @deleteRoutine.
  ///
  /// In es, this message translates to:
  /// **'Eliminar rutina'**
  String get deleteRoutine;

  /// No description provided for @deleteRoutineTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar «{name}»?'**
  String deleteRoutineTitle(String name);

  /// No description provided for @routineNameTaken.
  ///
  /// In es, this message translates to:
  /// **'Ya hay una rutina con ese nombre.'**
  String get routineNameTaken;

  /// No description provided for @removeFromRoutine.
  ///
  /// In es, this message translates to:
  /// **'Quitar {name}'**
  String removeFromRoutine(String name);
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
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
