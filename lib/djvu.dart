import 'dart:async';
import 'package:flutter/services.dart';

class Djvu {
  static const MethodChannel _channel = MethodChannel('djvu');

  /// Get the number of pages in a DjVu document
  static Future<int> getPageCount(String filePath) async {
    final int pageCount = await _channel.invokeMethod('getPageCount', {'filePath': filePath});
    return pageCount;
  }

  /// Extract text from a specific page
  static Future<String> extractText(String filePath, int pageNumber) async {
    final String text = await _channel.invokeMethod('extractText', {
      'filePath': filePath,
      'pageNumber': pageNumber,
    });
    return text;
  }

  /// Render a page as an image
  static Future<Uint8List> renderPage(String filePath, int pageNumber, {int? width, int? height}) async {
    final Uint8List imageData = await _channel.invokeMethod('renderPage', {
      'filePath': filePath,
      'pageNumber': pageNumber,
      'width': width,
      'height': height,
    });
    return imageData;
  }

  /// Get document metadata (title, author, etc.)
  static Future<Map<String, String>> getMetadata(String filePath) async {
    final Map<dynamic, dynamic> metadata = await _channel.invokeMethod('getMetadata', {'filePath': filePath});
    return metadata.cast<String, String>();
  }

  /// Check if the file is a valid DjVu file
  static Future<bool> isValidDjvu(String filePath) async {
    final bool isValid = await _channel.invokeMethod('isValidDjvu', {'filePath': filePath});
    return isValid;
  }
}