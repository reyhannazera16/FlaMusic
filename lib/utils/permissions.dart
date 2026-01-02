import 'package:permission_handler/permission_handler.dart';

class PermissionUtils {
  static Future<bool> requestStoragePermission() async {
    final status = await Permission.storage.status;

    if (status.isGranted) {
      return true;
    }

    if (status.isDenied || status.isPermanentlyDenied) {
      final result = await Permission.storage.request();
      return result.isGranted;
    }

    return false;
  }

  static Future<bool> requestAudioPermission() async {
    // For Android 13+ (API 33+), use audio permission
    final status = await Permission.audio.status;

    if (status.isGranted) {
      return true;
    }

    if (status.isDenied || status.isPermanentlyDenied) {
      final result = await Permission.audio.request();
      return result.isGranted;
    }

    return false;
  }

  static Future<bool> hasRequiredPermissions() async {
    final storageGranted = await requestStoragePermission();
    final audioGranted = await requestAudioPermission();
    return storageGranted || audioGranted;
  }
}
