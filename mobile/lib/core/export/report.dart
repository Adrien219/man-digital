import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Partie d'un document : des champs, puis éventuellement un tableau.
class ReportSection {
  const ReportSection({
    this.title,
    this.fields = const <(String, String)>[],
    this.columns = const <String>[],
    this.rows = const <List<String>>[],
  });

  final String? title;
  final List<(String, String)> fields;
  final List<String> columns;
  final List<List<String>> rows;
}

/// Document commun à la copie, au partage, à l'impression et à l'export.
class Report {
  const Report({
    required this.title,
    required this.fileName,
    required this.sections,
    this.subtitle,
  });

  final String title;

  /// Sans extension.
  final String fileName;
  final String? subtitle;
  final List<ReportSection> sections;

  bool get hasTable =>
      sections.any((ReportSection s) => s.columns.isNotEmpty);

  String toText() {
    final StringBuffer buffer = StringBuffer(title);
    if (subtitle != null) buffer.write('\n$subtitle');
    for (final ReportSection section in sections) {
      buffer.write('\n');
      if (section.title != null) buffer.write('\n${section.title}');
      for (final (String label, String value) in section.fields) {
        buffer.write('\n$label : $value');
      }
      for (final List<String> row in section.rows) {
        buffer.write(
          '\n- ${row.where((String cell) => cell.isNotEmpty).join(' · ')}',
        );
      }
    }
    return buffer.toString();
  }

  /// Point-virgule et BOM : ouverture directe dans Excel en français.
  Uint8List toCsv() {
    final StringBuffer buffer = StringBuffer('﻿');
    for (final ReportSection section in sections) {
      if (section.columns.isEmpty) continue;
      for (final List<String> row in <List<String>>[
        section.columns,
        ...section.rows,
      ]) {
        buffer.write('${row.map(_csvCell).join(';')}\r\n');
      }
    }
    return utf8.encode(buffer.toString());
  }

  Future<Uint8List> toPdf({
    required String organization,
    required String footer,
  }) async {
    final pw.Document document = pw.Document(
      title: title,
      theme: pw.ThemeData.withFont(
        base: pw.Font.ttf(
          await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
        ),
        bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf')),
      ),
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        footer: (pw.Context context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Text(footer, style: const pw.TextStyle(fontSize: 8)),
            pw.Text(
              '${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ],
        ),
        build: (pw.Context context) => <pw.Widget>[
          pw.Text(organization, style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          if (subtitle != null)
            pw.Text(subtitle!, style: const pw.TextStyle(fontSize: 10)),
          pw.Divider(),
          for (final ReportSection section in sections) ..._pdfSection(section),
        ],
      ),
    );
    return document.save();
  }

  static List<pw.Widget> _pdfSection(ReportSection section) {
    return <pw.Widget>[
      if (section.title != null)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8, bottom: 6),
          child: pw.Text(
            section.title!,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
        ),
      for (final (String label, String value) in section.fields)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.SizedBox(
                width: 150,
                child: pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
              ),
              pw.Expanded(
                child: pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (section.columns.isNotEmpty)
        pw.TableHelper.fromTextArray(
          headers: section.columns,
          data: section.rows,
          headerStyle:
              pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignment: pw.Alignment.centerLeft,
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
        ),
      pw.SizedBox(height: 8),
    ];
  }
}

final RegExp _formulaStart = RegExp(r'^[=@\t\r+-]');
final RegExp _signedNumber = RegExp(r'^[+-][\d .,]+$');

String _csvCell(String value) {
  // Un tableur exécuterait un texte saisi commençant par « = », « @ »…
  final String safe =
      _formulaStart.hasMatch(value) && !_signedNumber.hasMatch(value)
          ? "'$value"
          : value;
  return '"${safe.replaceAll('"', '""')}"';
}
