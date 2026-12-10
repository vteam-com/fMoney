// Function to open a folder in the FileExplorer/Finder
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

/// Opens local folder in system file explorer.
Future<void> showLocalFolder(String folderPath) async {
  final Uri url = Uri.file(folderPath);

  if (!await launchUrl(url)) {
    throw Exception('Could not launch $url');
  }
}

const String initialAssetFile = 'assets/initial.json';
const String localFilename = 'myMoney.json';

/// Represents my file systems.
class MyFileSystems {
  /// Appends path separator between folder path and file name.
  static String append(String folderPath, String toAppend) {
    return '$folderPath${p.separator}$toAppend';
  }

  /// Checks if file exists at the specified path.
  static Future<bool> doesFileExist(String pathToFile) async {
    final File file = File(pathToFile);
    return await file.exists();
  }

  /// Returns file extension from file path.
  static String getFileExtension(String filePath) {
    return p.extension(filePath);
  }

  /// Returns file modified time for the specified file path.
  static Future<DateTime?> getFileModifiedTime(String filePath) async {
    try {
      if (await MyFileSystems.doesFileExist(filePath)) {
        final File file = File(filePath);
        final FileStat fileStat = await file.stat();
        return fileStat.modified;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Returns file name from file path.
  static String getFileName(String filePath) {
    return p.basename(filePath);
  }

  /// Returns the system path separator.
  static String get pathSeparator => p.separator;
}
