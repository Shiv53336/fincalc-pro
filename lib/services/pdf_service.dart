import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart' show BuildContext;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../utils/once.dart';
import '../constants/app_info.dart';
import '../widgets/premium_nudge_sheet.dart';
import 'analytics_service.dart';
import 'messenger.dart';
import 'nudge_service.dart';
import 'premium_manager.dart';
import 'sharing.dart';

const pdfNavy = PdfColor.fromInt(0xFF1A365D);
const pdfGreen = PdfColor.fromInt(0xFF276749);
const pdfRed = PdfColor.fromInt(0xFFC53030);
const pdfText = PdfColor.fromInt(0xFF1A202C);
const pdfGrey = PdfColor.fromInt(0xFF4A5568);
const _onNavy = PdfColor.fromInt(0xFFDCE6F2);
const _soft = PdfColor.fromInt(0xFFF7FAFC);
const _border = PdfColor.fromInt(0xFFCBD5E0);

/// A4 less the margins on both sides.
const double _pageWidth = 595 - 72;

/// One line that shrinks to fit, so that an amount never breaks in two.
pw.Widget pdfFit(String text, pw.TextStyle style, {pw.Alignment alignment = pw.Alignment.center}) =>
    pw.FittedBox(fit: pw.BoxFit.scaleDown, alignment: alignment, child: pw.Text(text, style: style, maxLines: 1));

class PdfService {
  /// A branded report. The font is in the app, because the ones built into PDF
  /// readers have no rupee sign.
  static Future<pw.Document> build(
      {required String title, required String subtitle, required String note, required List<pw.Widget> content}) async {
    final theme = pw.ThemeData.withFont(
      base: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf')),
      bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf')),
    );
    final pdf = pw.Document(author: AppInfo.name, title: title, theme: theme);
    final now = DateTime.now();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 28),
      header: (_) => pw.Container(
        padding: const pw.EdgeInsets.all(14),
        margin: const pw.EdgeInsets.only(bottom: 14),
        decoration: pw.BoxDecoration(color: pdfNavy, borderRadius: pw.BorderRadius.circular(10)),
        child: pw.Row(children: [
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(title,
                  style: pw.TextStyle(color: PdfColors.white, fontSize: 17, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 3),
              pw.Text(subtitle, style: const pw.TextStyle(color: _onNavy, fontSize: 10)),
            ]),
          ),
          pw.SizedBox(width: 12),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text(AppInfo.name,
                style: pw.TextStyle(color: PdfColors.white, fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 3),
            pw.Text('Made on ${now.day}/${now.month}/${now.year}',
                style: const pw.TextStyle(color: _onNavy, fontSize: 9)),
          ]),
        ]),
      ),
      footer: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 10),
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _border, width: 0.5))),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(child: pw.Text(note, style: const pw.TextStyle(color: pdfGrey, fontSize: 8))),
          pw.SizedBox(width: 12),
          pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(color: pdfGrey, fontSize: 8)),
        ]),
      ),
      build: (_) => content,
    ));
    return pdf;
  }

  /// Result boxes side by side, all the same height.
  static pw.Widget boxes(List<(String, String, PdfColor)> items) => pw.Row(children: [
        for (final (i, (label, value, color)) in items.indexed) ...[
          if (i > 0) pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: pw.BoxDecoration(
                  color: _soft, borderRadius: pw.BorderRadius.circular(8), border: pw.Border.all(color: color, width: 1.2)),
              child: pw.Column(children: [
                pw.Text(label, style: const pw.TextStyle(color: pdfGrey, fontSize: 10)),
                pw.SizedBox(height: 4),
                pdfFit(value, pw.TextStyle(color: color, fontSize: 18, fontWeight: pw.FontWeight.bold)),
              ]),
            ),
          ),
        ],
      ]);

  /// A heading that never sits at the foot of a page with its table on the
  /// next one: it moves to a new page unless [needs] points are free.
  static List<pw.Widget> section(String title, pw.Widget body, {double needs = 90}) => [
        pw.NewPage(freeSpace: needs),
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
          child: pw.Text(title, style: pw.TextStyle(color: pdfNavy, fontSize: 12, fontWeight: pw.FontWeight.bold)),
        ),
        body,
      ];

  /// Full-width table. Its column names come back at the top of every page.
  static pw.Widget table(List<String> columns, List<List<String>> rows,
      {Map<int, PdfColor> colors = const {}, Set<int> boldRows = const {}, Map<int, double> widths = const {}, double row = 5}) {
    final int count = columns.isEmpty ? rows.first.length : columns.length;
    final List<double> shares = [for (int i = 0; i < count; i++) widths[i] ?? (i == 0 ? 1 : 2)];
    final double all = shares.fold(0, (a, b) => a + b);

    pw.Widget cell(String text, int column, {bool header = false, bool bold = false}) {
      // Smaller letters for a long amount, so that it stays on one line. A
      // letter is about 0.6 of its size wide.
      final double room = _pageWidth * shares[column] / all - 20;
      final double size = min(9.5, room / (max(text.length, 1) * 0.6));
      return pw.Container(
        padding: pw.EdgeInsets.symmetric(horizontal: 10, vertical: row),
        alignment: column == 0 ? pw.Alignment.centerLeft : pw.Alignment.centerRight,
        child: pw.Text(
          text,
          maxLines: 1,
          style: pw.TextStyle(
              fontSize: size,
              fontWeight: header || bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: header ? PdfColors.white : (colors[column] ?? pdfText)),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.5),
      columnWidths: {
        for (int i = 0; i < count; i++) i: pw.FlexColumnWidth(shares[i]),
      },
      children: [
        if (columns.isNotEmpty)
          pw.TableRow(
              repeat: true,
              decoration: const pw.BoxDecoration(color: pdfNavy),
              children: [for (int i = 0; i < columns.length; i++) cell(columns[i], i, header: true)]),
        for (int r = 0; r < rows.length; r++)
          pw.TableRow(
            decoration: pw.BoxDecoration(color: r.isEven ? PdfColors.white : _soft),
            children: [for (int i = 0; i < rows[r].length; i++) cell(rows[r][i], i, bold: boldRows.contains(r))],
          ),
      ],
    );
  }

  /// Names and values, one under the other.
  static pw.Widget facts(List<(String, String)> rows, {Set<int> bold = const {}}) =>
      table(const [], [for (final (a, b) in rows) [a, b]], boldRows: bold, widths: const {0: 1, 1: 1});

  /// Makes the PDF and opens the share menu. Free use stops at three a month,
  /// and one counts only after it was really shared.
  static Future<void> share(BuildContext context, {required String name, required Future<pw.Document> Function() make}) =>
      once('share', () => _share(context, name, make));

  static Future<void> _share(BuildContext context, String name, Future<pw.Document> Function() make) async {
    final bool premium = PremiumManager.isPremium;
    if (!premium && await NudgeService.getPdfCountThisMonth() >= NudgeService.freePdfLimit) {
      if (!context.mounted) return;
      return PremiumNudgeSheet.show(context,
          headline: 'Your 3 free PDFs this month are used',
          body: 'You get 3 more on ${_firstOfNextMonth()}. With Premium there is no limit.');
    }
    try {
      showMessage('Making your PDF…', seconds: 2);
      final pdf = await make();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$name-${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());
      final bool shared = await shareFile(file.path);
      if (!shared) return;
      await AnalyticsService.logPdfExported(name);
      if (premium) return;
      await NudgeService.incrementPdfCount();
      final int left = NudgeService.freePdfLimit - await NudgeService.getPdfCountThisMonth();
      showMessage(left > 0 ? 'Free PDFs left this month: $left.' : 'That was your last free PDF this month. You get 3 more on ${_firstOfNextMonth()}.');
    } catch (_) {
      showMessage('Couldn’t make or share the PDF. It hasn’t been counted. Please try again.');
    }
  }

  static String _firstOfNextMonth() {
    const names = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return '1 ${names[DateTime.now().month % 12]}';
  }
}
