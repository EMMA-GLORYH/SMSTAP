import 'dart:io';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExportService {
  /// Generates a PDF with the Competency Graph
  static Future<void> generateExecutiveDossier(Map<String, dynamic> data) async {
    final pdf = pw.Document();
    final name = (data['teacher_name'] ?? "STAFF").toUpperCase();

    pdf.addPage(pw.MultiPage(
      build: (context) => [
        pw.Header(level: 0, child: pw.Text("STAFF PERFORMANCE AUDIT: $name", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 20),
        pw.Text("COMPETENCY GAP ANALYSIS", style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        pw.Container(
          height: 150,
          child: pw.Chart(
            grid: pw.CartesianGrid(
              xAxis: pw.FixedAxis([0, 1, 2, 3, 4], format: (v) => ['Academic', 'Conduct', 'Env', 'Engage', 'Admin'][v.toInt()]),
              yAxis: pw.FixedAxis([0, 20, 40, 60, 80, 100]),
            ),
            datasets: [
              pw.BarDataSet(color: PdfColors.blue700, data: [
                pw.LineChartValue(0, (data['normalized_academic_score'] ?? 0) / 30 * 100),
                pw.LineChartValue(1, (data['attendance_score'] ?? 0) / 5 * 100),
                pw.LineChartValue(2, (data['cleanliness_score'] ?? 0) / 7 * 100),
                pw.LineChartValue(3, (data['sports_clubs_score'] ?? 0) / 5 * 100),
                pw.LineChartValue(4, (data['policy_support_score'] ?? 0) / 5 * 100),
              ]),
            ],
          ),
        ),
        pw.SizedBox(height: 20),
        pw.TableHelper.fromTextArray(
          headers: ['Domain', 'Score', 'Max'],
          data: [
            ['Academic Index', '${data['normalized_academic_score']}', '30'],
            ['Conduct (Avg)', '${data['attendance_score']}', '5'],
            ['Environment', '${data['cleanliness_score']}', '7'],
            ['Co-Curricular', '${data['sports_clubs_score']}', '5'],
          ],
        ),
      ],
    ));
    await _save(await pdf.save(), "${name}_Dossier.pdf");
  }

  /// Bulk Excel Export with all 15+ Scoring Items
  static Future<void> generateComprehensiveExcel(List<Map<String, dynamic>> dataList) async {
    var excel = Excel.createExcel();
    Sheet sheet = excel['Audit_Master_Log'];

    sheet.appendRow([
      TextCellValue('Staff Name'), TextCellValue('Total %'),
      TextCellValue('Academic (30)'), TextCellValue('Attendance (5)'),
      TextCellValue('Punctuality (5)'), TextCellValue('English (7)'),
      TextCellValue('Order (8)'), TextCellValue('Clean (7)'),
      TextCellValue('Bus (7)'), TextCellValue('Safety (6)'),
      TextCellValue('Sports (5)'), TextCellValue('Policy (5)'),
      TextCellValue('Strengths'), TextCellValue('Weaknesses')
    ]);

    for (var d in dataList) {
      sheet.appendRow([
        TextCellValue(d['teacher_name'] ?? 'N/A'), IntCellValue(d['total_score'] ?? 0),
        IntCellValue(d['normalized_academic_score'] ?? 0), IntCellValue(d['attendance_score'] ?? 0),
        IntCellValue(d['punctuality_score'] ?? 0), IntCellValue(d['english_usage_score'] ?? 0),
        IntCellValue(d['orderliness_score'] ?? 0), IntCellValue(d['cleanliness_score'] ?? 0),
        IntCellValue(d['bus_assistance_score'] ?? 0), IntCellValue(d['safety_comfort_score'] ?? 0),
        IntCellValue(d['sports_clubs_score'] ?? 0), IntCellValue(d['policy_support_score'] ?? 0),
        TextCellValue(d['strengths_observed'] ?? ''), TextCellValue(d['areas_for_improvement'] ?? ''),
      ]);
    }
    await _save(excel.save()!, "Global_Staff_Analytics.xlsx");
  }

  static Future<void> _save(List<int> bytes, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File("${dir.path}/$name");
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)]);
  }
}