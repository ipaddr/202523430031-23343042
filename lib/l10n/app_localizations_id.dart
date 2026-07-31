// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Catatan Saya';

  @override
  String get login => 'Masuk';

  @override
  String get register => 'Daftar';

  @override
  String get logout => 'Keluar';

  @override
  String get notesTitle => 'Catatanmu';

  @override
  String get newNote => 'Catatan Baru';

  @override
  String get share => 'Bagikan';

  @override
  String get forgotPassword => 'Lupa password?';

  @override
  String get cannotShareEmptyNote =>
      'Kamu tidak bisa membagikan catatan kosong.';

  @override
  String get cancel => 'Batal';

  @override
  String get delete => 'Hapus';
}
