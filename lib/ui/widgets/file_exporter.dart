import 'dart:io';

import 'package:flutter/services.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

Future<String> saveCsvToDownload(String filename, String content) async {
  if (Platform.isAndroid) {
    try {
      final path = await _saveStringWithMediaStore(filename, content);
      return path;
    } catch (_) {
      // Fall back to direct file write below.
    }
  }
  final downloadDir = await _resolveDownloadDir();
  final path = p.join(downloadDir, filename);
  final file = File(path);
  try {
    await file.writeAsString(content);
  } catch (_) {
    if (await _requestStoragePermission()) {
      await file.writeAsString(content);
      return path;
    }
    return _writeStringFallback(filename, content);
  }
  return path;
}

Future<String> savePdfToDownload(String filename, List<int> bytes) async {
  if (Platform.isAndroid) {
    try {
      final path = await _saveBytesWithMediaStore(filename, bytes);
      return path;
    } catch (_) {
      // Fall back to direct file write below.
    }
  }
  final downloadDir = await _resolveDownloadDir();
  final path = p.join(downloadDir, filename);
  final file = File(path);
  try {
    await file.writeAsBytes(bytes, flush: true);
  } catch (_) {
    if (await _requestStoragePermission()) {
      await file.writeAsBytes(bytes, flush: true);
      return path;
    }
    return _writeBytesFallback(filename, bytes);
  }
  return path;
}

Future<bool> _requestStoragePermission() async {
  if (!Platform.isAndroid) return false;
  try {
    final sdkInt = await _getAndroidSdkInt();
    if (sdkInt >= 29) {
      return false;
    }
    final storageStatus = await Permission.storage.request();
    return storageStatus.isGranted;
  } on MissingPluginException {
    return false;
  }
}

Future<String> _resolveDownloadDir() async {
  if (Platform.isAndroid) {
    const downloadPath = '/storage/emulated/0/Download';
    final dir = Directory(downloadPath);
    if (await dir.exists()) return dir.path;
  }
  return getDatabasesPath();
}

Future<String> _writeStringFallback(String filename, String content) async {
  final dir = await getDatabasesPath();
  final path = p.join(dir, filename);
  final file = File(path);
  await file.writeAsString(content);
  return path;
}

Future<String> _writeBytesFallback(String filename, List<int> bytes) async {
  final dir = await getDatabasesPath();
  final path = p.join(dir, filename);
  final file = File(path);
  await file.writeAsBytes(bytes, flush: true);
  return path;
}

final MediaStore _mediaStore = MediaStore();

Future<String> _saveStringWithMediaStore(String filename, String content) async {
  await MediaStore.ensureInitialized();
  final tempPath = await _writeTempString(filename, content);
  final saveInfo = await _mediaStore.saveFile(
    tempFilePath: tempPath,
    dirType: DirType.download,
    dirName: DirType.download.defaults,
  );
  await _cleanupTempFile(tempPath);
  return _resolveDownloadPath(filename, saveInfo?.name);
}

Future<String> _saveBytesWithMediaStore(String filename, List<int> bytes) async {
  await MediaStore.ensureInitialized();
  final tempPath = await _writeTempBytes(filename, bytes);
  final saveInfo = await _mediaStore.saveFile(
    tempFilePath: tempPath,
    dirType: DirType.download,
    dirName: DirType.download.defaults,
  );
  await _cleanupTempFile(tempPath);
  return _resolveDownloadPath(filename, saveInfo?.name);
}

Future<String> _writeTempString(String filename, String content) async {
  final dir = await getDatabasesPath();
  final path = p.join(dir, filename);
  final file = File(path);
  await file.writeAsString(content);
  return path;
}

Future<String> _writeTempBytes(String filename, List<int> bytes) async {
  final dir = await getDatabasesPath();
  final path = p.join(dir, filename);
  final file = File(path);
  await file.writeAsBytes(bytes, flush: true);
  return path;
}

Future<void> _cleanupTempFile(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}

String _resolveDownloadPath(String filename, String? savedName) {
  final actualName = (savedName == null || savedName.isEmpty)
      ? filename
      : savedName;
  return p.join('/storage/emulated/0/Download', actualName);
}

Future<int> _getAndroidSdkInt() async {
  try {
    return await _mediaStore.getPlatformSDKInt();
  } catch (_) {
    return 0;
  }
}
