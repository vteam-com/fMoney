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

/// Returns the modified time of the file at [filePath], or null when it does not exist or cannot be read.
Future<DateTime?> getFileModifiedTime(String filePath) async {
  try {
    final File file = File(filePath);
    if (await file.exists()) {
      final FileStat fileStat = await file.stat();
      return fileStat.modified;
    }
    return null;
  } catch (_) {
    return null;
  }
}

/// Returns the extension of [filePath] in lower case and without its dot, such as `csv` for `Report.CSV`;
/// empty when it has none.
String fileExtensionOf(String filePath) {
  final String extension = p.extension(filePath);
  return extension.isEmpty ? extension : extension.substring(1).trim().toLowerCase();
}
