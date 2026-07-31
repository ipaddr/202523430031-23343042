// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'My Notes';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String get logout => 'Log out';

  @override
  String get notesTitle => 'Your Notes';

  @override
  String get newNote => 'New Note';

  @override
  String get share => 'Share';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get cannotShareEmptyNote => 'You cannot share an empty note.';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';
}
