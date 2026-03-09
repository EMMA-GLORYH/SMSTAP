import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:screenshot/screenshot.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants.dart';

class AppraisalDetailsScreen extends StatefulWidget {
  final String appraisalId;
  final String termInfo;

  const AppraisalDetailsScreen({
    super.key,
    required this.appraisalId,
    required this.termInfo,
  });

  @override
  State<AppraisalDetailsScreen> createState() => _AppraisalDetailsScreenState();
}

class _AppraisalDetailsScreenState extends State<AppraisalDetailsScreen> {
  late Future<List<dynamic>> _appraisalData;
  final _supabase = Supabase.instance.client;
  final ScreenshotController _screenshotController = ScreenshotController();

  bool _isPrintMode = false;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _appraisalData = _fetchFullData();
  }

  // --- THEME SYSTEM ---
  Color get bgColor => _isPrintMode ? Colors.grey[100]! : AppColors.supabaseBlack;
  Color get paperColor => _isPrintMode ? Colors.white : AppColors.supabaseDark;
  Color get textColor => _isPrintMode ? Colors.black : Colors.white;
  Color get subTextColor => _isPrintMode ? Colors.black54 : Colors.white38;
  Color get accentColor => AppColors.supabaseGreen;
  Color get borderColor => _isPrintMode ? Colors.black12 : Colors.white10;

  Future<List<dynamic>> _fetchFullData() async {
    try {
      return await Future.wait<dynamic>([
        _supabase
            .from('appraisals')
            .select('*, teacher:profiles!appraisals_teacher_id_fkey(full_name), appraiser:profiles!appraisals_appraiser_id_fkey(full_name)')
            .eq('id', widget.appraisalId)
            .single(),
        _supabase
            .from('subject_appraisals')
            .select('*, subjects(subject_name)')
            .eq('appraisal_id', widget.appraisalId),
      ]);
    } catch (e) {
      debugPrint("FETCH_ERROR: $e");
      rethrow;
    }
  }

  Future<void> _handleSharePdf() async {
    try {
      setState(() {
        _isGenerating = true;
        _isPrintMode = true;
      });

      await Future.delayed(const Duration(milliseconds: 1000));

      final Uint8List? imageBytes = await _screenshotController.capture(pixelRatio: 3.5);

      if (imageBytes != null) {
        final pdf = pw.Document();
        final image = pw.MemoryImage(imageBytes);

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (pw.Context context) {
              return pw.FullPage(
                ignoreMargins: true,
                child: pw.Image(
                  image,
                  fit: pw.BoxFit.fill,
                ),
              );
            },
          ),
        );

        final String sanitizedTerm = widget.termInfo.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').replaceAll(' ', '_');
        await Printing.sharePdf(
          bytes: await pdf.save(),
          filename: "ST_MICHAELS_Report_$sanitizedTerm.pdf",
        );
      }
    } catch (e) {
      debugPrint("PDF_ERROR: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _isPrintMode = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            title: const Text("BOARD REPORT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
            backgroundColor: paperColor,
            elevation: 0,
            actions: [
              IconButton(
                icon: Icon(_isPrintMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: accentColor),
                onPressed: () => setState(() => _isPrintMode = !_isPrintMode),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.supabaseGreen,
            onPressed: _isGenerating ? null : _handleSharePdf,
            icon: const Icon(Icons.picture_as_pdf, color: Colors.black),
            label: const Text("SHARE PDF", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
          body: SingleChildScrollView(
            child: Center(
              child: FutureBuilder<List<dynamic>>(
                future: _appraisalData,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(height: 500, child: Center(child: SpinKitPulse(color: AppColors.supabaseGreen, size: 40)));
                  }
                  if (snapshot.hasError) return _buildError(snapshot.error.toString());

                  final prof = snapshot.data![0];
                  final subjects = snapshot.data![1] as List;

                  return Screenshot(
                    controller: _screenshotController,
                    child: Container(
                      width: 800,
                      height: 1131,
                      color: paperColor,
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 50),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildIdentityHeader(prof['teacher']?['full_name'] ?? "N/A", prof['appraiser']?['full_name'] ?? "ADMIN", prof['created_at']),
                          const SizedBox(height: 25),
                          _buildHeaderCard(prof),
                          const SizedBox(height: 30),
                          _sectionHeader("PROFESSIONAL CONDUCT METRICS"),
                          _buildJustifiedMetricGrid(prof),
                          const SizedBox(height: 30),
                          _sectionHeader("ACADEMIC SUBJECT EVALUATION"),
                          if (subjects.isEmpty)
                            Text("NO SUBJECT DATA RECORDED.", style: TextStyle(color: subTextColor, fontSize: 10, fontWeight: FontWeight.bold))
                          else
                            ...subjects.map((s) => _buildSubjectDeepDive(s)).toList(),
                          const Spacer(),
                          _buildFooter(prof['appraiser']?['full_name'] ?? "ADMIN", widget.appraisalId),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        // --- BREATHING LOADING OVERLAY ---
        if (_isGenerating)
          Container(
            color: Colors.black.withOpacity(0.9),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SpinKitDoubleBounce(
                    color: AppColors.supabaseGreen,
                    size: 80,
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    "PREPARING PDF",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        decoration: TextDecoration.none
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "OPTIMIZING DOCUMENT FOR BOARD REVIEW",
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        decoration: TextDecoration.none
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // --- SUB-WIDGETS ---
  Widget _buildJustifiedMetricGrid(Map<String, dynamic> d) {
    final metrics = [
      {'l': "Attendance", 'v': d['attendance_score'], 'm': 5},
      {'l': "Punctuality", 'v': d['punctuality_score'], 'm': 5},
      {'l': "English Use", 'v': d['english_usage_score'], 'm': 7},
      {'l': "Orderliness", 'v': d['orderliness_score'], 'm': 8},
      {'l': "Cleanliness", 'v': d['cleanliness_score'], 'm': 7},
      {'l': "Safety/Comf", 'v': d['safety_comfort_score'], 'm': 6},
      {'l': "Bus Assist", 'v': d['bus_assistance_score'], 'm': 7},
      {'l': "Policy Supp", 'v': d['policy_support_score'], 'm': 5},
      {'l': "Fee Follow", 'v': d['fee_followup_score'], 'm': 5},
      {'l': "Cultural", 'v': d['cultural_involvement_score'], 'm': 5},
      {'l': "Sports/Clubs", 'v': d['sports_clubs_score'], 'm': 5},
      {'l': "Events", 'v': d['event_support_score'], 'm': 5},
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.10,
      ),
      itemCount: metrics.length,
      itemBuilder: (context, i) => _metricTile(metrics[i]['l'] as String, metrics[i]['v'], metrics[i]['m'] as int),
    );
  }

  Widget _buildSubjectDeepDive(Map<String, dynamic> s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: borderColor, width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s['subjects']?['subject_name']?.toString().toUpperCase() ?? "SUBJECT", style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w900)),
          const Divider(height: 10),
          _row("Lesson Notes Preparation", s['lesson_notes_score'], 10),
          _row("Homework Compliance", s['homework_score'], 5),
          _row("Class Exercise Quality", s['class_exercises_score'], 5),
          _row("Marking & Assessment", s['marking_quality_score'], 5),
          _row("Corrections & Follow-up", s['corrections_score'], 5),
        ],
      ),
    );
  }

  Widget _buildIdentityHeader(String name, String appraiser, String? date) {
    String formattedDate = date != null ? DateFormat('MMMM dd, yyyy').format(DateTime.parse(date)) : "N/A";
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("ST.MICHAEL'S OFFICIAL PERFORMANCE EVALUATION DOCUMENT", style: TextStyle(color: accentColor, fontSize: 8, fontWeight: FontWeight.w900)),
          Text(name.toUpperCase(), style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w900)),
          Text("APPRAISER: $appraiser", style: TextStyle(color: subTextColor, fontSize: 9, fontWeight: FontWeight.bold)),
        ]),
        Icon(Icons.verified_user_rounded, color: accentColor, size: 30),
      ]),
      const SizedBox(height: 10),
      Container(height: 1.5, color: borderColor),
      const SizedBox(height: 5),
      Text("DATE GENERATED: $formattedDate", style: TextStyle(color: subTextColor, fontSize: 8, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _buildHeaderCard(Map<String, dynamic> prof) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: _isPrintMode ? Colors.grey[50] : Colors.white.withOpacity(0.02), border: Border.all(color: borderColor)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("TOTAL PERFORMANCE SCORE", style: TextStyle(color: subTextColor, fontSize: 9, fontWeight: FontWeight.w900)),
          Text("${prof['total_score'] ?? 0}/100", style: TextStyle(color: textColor, fontSize: 28, fontWeight: FontWeight.w900)),
        ]),
        _statusChip(prof['admin_confirmed'] ?? false),
      ]),
    );
  }

  Widget _buildFooter(String admin, String id) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _signArea("TEACHER'S SIGNATURE"),
        const SizedBox(height: 30),
        _signArea("ADMINISTRATOR: $admin"),
      ]),
      Column(children: [
        QrImageView(data: "VERIFY_APPRAISAL_$id", version: QrVersions.auto, size: 70.0, foregroundColor: textColor),
        Text("SCAN TO VERIFY", style: TextStyle(color: subTextColor, fontSize: 7, fontWeight: FontWeight.bold)),
      ]),
    ]);
  }

  Widget _signArea(String label) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 160, height: 1, color: borderColor),
    Text(label, style: TextStyle(color: subTextColor, fontSize: 8, fontWeight: FontWeight.w900)),
  ]);

  Widget _metricTile(String label, dynamic val, int max) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(border: Border.all(color: borderColor)),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(label, style: TextStyle(color: subTextColor, fontSize: 7, fontWeight: FontWeight.bold), maxLines: 1),
      Text("$val/$max", style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget _row(String label, dynamic s, int m) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.w600)),
      Text("${s ?? 0} / $m", style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget _sectionHeader(String title) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(title, style: TextStyle(color: accentColor, fontSize: 9, fontWeight: FontWeight.w900)));

  Widget _statusChip(bool confirmed) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(border: Border.all(color: confirmed ? Colors.green : Colors.orange), borderRadius: BorderRadius.circular(4)),
    child: Text(confirmed ? "VERIFIED" : "PENDING", style: TextStyle(color: confirmed ? Colors.green : Colors.orange, fontSize: 8, fontWeight: FontWeight.w900)),
  );

  Widget _buildError(String msg) => Center(child: Text(msg, style: const TextStyle(color: Colors.red)));
}