/// Configuration for Cloudinary unsigned uploads (public values only — never put
/// a Cloudinary API Secret in Flutter client code).
///
/// Defaults are pre-wired for this project and can be overridden at build/run
/// time using `--dart-define`:
/// ```bash
/// flutter run \
///   --dart-define=CLOUDINARY_CLOUD_NAME=your_cloud_name \
///   --dart-define=CLOUDINARY_UPLOAD_PRESET=your_unsigned_preset
/// ```
class CloudinaryConfig {
  static const String cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'csl3fcnb',
  );

  static const String uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'kaam_hub_master',
  );

  static const String baseFolder = 'kaamhub';

  static bool get isConfigured =>
      cloudName.trim().isNotEmpty && uploadPreset.trim().isNotEmpty;

  /// Returns the Cloudinary upload endpoint for `auto`, `image`, `video`, or `raw`.
  static Uri uploadUri({String resourceType = 'auto'}) {
    return Uri.parse(
      'https://api.cloudinary.com/v1_1/${cloudName.trim()}/$resourceType/upload',
    );
  }
}
