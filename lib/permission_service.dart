import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<bool> requestMicAndStorage(BuildContext context) async {
    final statuses = await [
      Permission.microphone,
      Permission.storage,
    ].request();

    if (statuses[Permission.microphone] != PermissionStatus.granted ||
        statuses[Permission.storage] != PermissionStatus.granted) {
      await _showPermissionDialog(context);
      return false;
    }

    return true;
  }

  static Future<void> _showPermissionDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("권한 필요"),
        content:
            const Text("🎙️ 녹음을 위해 마이크와 저장소 권한이 필요합니다.\n설정으로 이동해 권한을 허용해주세요."),
        actions: [
          TextButton(
            onPressed: () {
              openAppSettings();
              Navigator.of(context).pop();
            },
            child: const Text("설정으로 이동"),
          ),
        ],
      ),
    );
  }
}
