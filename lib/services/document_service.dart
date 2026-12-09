import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Text taken out of a document (PDF or DOCX) that the user picked.
class PickedDocument {
  final String name;
  final String text;

  const PickedDocument({required this.name, required this.text});

  int get wordCount {
    final t = text.trim();
    return t.isEmpty ? 0 : t.split(RegExp(r'\s+')).length;
  }
}

/// An error with a message that is safe to show to the user.
class DocumentException implements Exception {
  final String message;
  DocumentException(this.message);

  @override
  String toString() => message;
}

/// Lets the user pick a PDF or DOCX file and returns its plain text.
/// Used for both the resume and the job description.
class DocumentService {
  static const List<String> supportedExtensions = ['pdf', 'docx'];

  /// Returns null if the user closes the picker without choosing a file.
  /// Throws [DocumentException] if the file cannot be read.
  Future<PickedDocument?> pickDocument() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: supportedExtensions,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    final extension =
    file.name.contains('.') ? file.name.split('.').last.toLowerCase() : '';

    String text;
    switch (extension) {
      case 'pdf':
        text = _pdfToText(bytes);
        break;
      case 'docx':
        text = _docxToText(bytes);
        break;
      default:
        throw DocumentException('Only PDF and DOCX files are supported.');
    }

    text = _tidy(text);
    if (text.isEmpty) {
      throw DocumentException(
        'No readable text found. A scanned (image-only) file cannot be read. '
            'Export it again as a text-based PDF or DOCX.',
      );
    }
    return PickedDocument(name: file.name, text: text);
  }

  // ---------------------------------------------------------------- PDF ----

  String _pdfToText(Uint8List bytes) {
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes);
      // layoutText keeps the spaces between words
      return PdfTextExtractor(document).extractText(layoutText: true);
    } catch (_) {
      throw DocumentException(
        'Could not read this PDF. It may be password protected or damaged.',
      );
    } finally {
      document?.dispose();
    }
  }

  // --------------------------------------------------------------- DOCX ----

  // A .docx file is a ZIP archive. The text lives in word/document.xml:
  //   <w:t>  = a piece of text      </w:p> = end of a paragraph
  //   <w:tab/> = a tab              <w:br/> = a line break
  // (The pattern needs whitespace or '>' right after "<w:t", so it does not
  //  match <w:tab/>, <w:tbl>, <w:tc> and similar tags.)
  static final RegExp _token = RegExp(
    r'<w:t(?:\s[^>]*)?>([^<]*)</w:t>|</w:p>|<w:tab\s*/>|<w:br(?:\s[^>]*)?/>',
  );

  String _docxToText(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      for (final entry in archive) {
        if (entry.isFile && entry.name == 'word/document.xml') {
          final xml = utf8.decode(
            entry.content as List<int>,
            allowMalformed: true,
          );
          return _xmlToText(xml);
        }
      }
    } catch (_) {
      throw DocumentException(
        'Could not read this DOCX file. It may be damaged or password protected.',
      );
    }
    throw DocumentException(
      'This does not look like a Word (.docx) file. Old .doc files are not supported.',
    );
  }

  String _xmlToText(String xml) {
    final buffer = StringBuffer();
    for (final match in _token.allMatches(xml)) {
      final text = match.group(1);
      if (text != null) {
        buffer.write(text);
      } else if (match.group(0)!.startsWith('<w:tab')) {
        buffer.write('\t');
      } else {
        buffer.write('\n'); // end of paragraph or line break
      }
    }
    return buffer
        .toString()
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&'); // must be last
  }

  // ------------------------------------------------------------ cleanup ----

  String _tidy(String text) => text
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}