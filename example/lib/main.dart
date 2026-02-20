// example/lib/main.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:djvu/djvu.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? _filePath;
  int _pageCount = 0;
  int _currentPage = 0;
  Uint8List? _pageImage;
  String _pageText = '';
  Map<String, String> _metadata = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _pickDjvuFile() async {
    try {
      setState(() {
        _isLoading = true;
      });

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['djvu'],
      );

      if (result != null) {
        String? path = result.files.single.path;
        if (path != null) {
          final isValid = await Djvu.isValidDjvu(path);
          if (!isValid) {
            _showError('Not a valid DjVu file');
            setState(() {
              _isLoading = false;
            });
            return;
          }

          setState(() {
            _filePath = path;
          });

          // Get page count
          final pageCount = await Djvu.getPageCount(path);

          // Get metadata
          final metadata = await Djvu.getMetadata(path);

          // Load first page
          if (pageCount > 0) {
            await _loadPage(0);
          }

          setState(() {
            _pageCount = pageCount;
            _metadata = metadata;
            _currentPage = 0;
          });
        }
      }
    } catch (e) {
      _showError('Error: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadPage(int pageNumber) async {
    if (_filePath == null) return;

    try {
      setState(() {
        _isLoading = true;
      });

      // Get page image
      final pageImage = await Djvu.renderPage(
        _filePath!,
        pageNumber,
        width: 1000, // You can adjust width/height as needed
      );

      // Get page text
      final pageText = await Djvu.extractText(_filePath!, pageNumber);

      setState(() {
        _pageImage = pageImage;
        _pageText = pageText;
        _currentPage = pageNumber;
        _isLoading = false;
      });
    } catch (e) {
      _showError('Error loading page: ${e.toString()}');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('DjVu Plugin Example'),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _filePath == null
            ? Center(
          child: ElevatedButton(
            onPressed: _pickDjvuFile,
            child: const Text('Open DjVu File'),
          ),
        )
            : Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Page: ${_currentPage + 1} / $_pageCount'),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: _currentPage > 0
                            ? () => _loadPage(_currentPage - 1)
                            : null,
                      ),
                      IconButton(
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: _currentPage < _pageCount - 1
                            ? () => _loadPage(_currentPage + 1)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_pageImage != null)
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  child: Image.memory(_pageImage!),
                ),
              ),
            ExpansionTile(
              title: const Text('Page Text'),
              children: [
                Container(
                  height: 200,
                  padding: const EdgeInsets.all(16.0),
                  child: SingleChildScrollView(
                    child: Text(_pageText.isEmpty
                        ? 'No text available on this page'
                        : _pageText),
                  ),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('Document Metadata'),
              children: [
                Container(
                  height: 200,
                  padding: const EdgeInsets.all(16.0),
                  child: ListView(
                    children: _metadata.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${entry.key}: ',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                            ),
                            Expanded(
                              child: Text(entry.value.isEmpty
                                  ? 'Not available'
                                  : entry.value),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: _filePath != null
            ? FloatingActionButton(
          onPressed: _pickDjvuFile,
          tooltip: 'Open another file',
          child: const Icon(Icons.folder_open),
        )
            : null,
      ),
    );
  }
}