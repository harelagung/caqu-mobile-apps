/// The app version, read from the `version:` line in `pubspec.yaml`.
///
/// Flutter passes `FLUTTER_BUILD_NAME` and `FLUTTER_BUILD_NUMBER` when it compiles the app, so a
/// real build gets the metadata itself and there is nothing to keep in sync. The defaults are
/// only there because `flutter test` compiles without those defines; `test/app_version_test.dart`
/// fails if they stop matching pubspec.
const appVersionName = String.fromEnvironment(
  'FLUTTER_BUILD_NAME',
  defaultValue: '1.0.0',
);

const appVersionNumber = String.fromEnvironment(
  'FLUTTER_BUILD_NUMBER',
  defaultValue: '1',
);

const appVersionLabel = 'Versi $appVersionName+$appVersionNumber';
