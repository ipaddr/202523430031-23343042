import 'package:image_picker/image_picker.dart';

import '../constants/app_constants.dart';

/// Pengambilan foto dengan kompresi bawaan [ImagePicker]
/// (maxWidth + imageQuality) agar ukuran unggahan tetap < ~2MB.
class ImageCompressor {
  ImageCompressor._();

  static final _picker = ImagePicker();

  static Future<XFile?> pick(ImageSource source) {
    return _picker.pickImage(
      source: source,
      maxWidth: AppConstants.photoMaxWidth.toDouble(),
      imageQuality: AppConstants.photoQuality,
    );
  }
}
