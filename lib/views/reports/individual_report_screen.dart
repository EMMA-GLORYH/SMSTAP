import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';
import 'staff_dossier_screen.dart';

class IndividualReportScreen extends StatefulWidget {
  const IndividualReportScreen({super.key});
  @override
  State<IndividualReportScreen> createState() => _IndividualReportScreenState();
}

class _IndividualReportScreenState extends State<IndividualReportScreen> {
  String _search = "";
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(title: const Text("STAFF DIRECTORY", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)), backgroundColor: AppColors.supabaseDark),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(hintText: "Search Name...", prefixIcon: Icon(Icons.search, color: AppColors.supabaseGreen)),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: Supabase.instance.client.from('appraisals').stream(primaryKey: ['id']),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: SpinKitPulse(color: AppColors.supabaseGreen));
                final list = snapshot.data!.where((e) => (e['teacher_name']??"").toLowerCase().contains(_search.toLowerCase())).toList();
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) => ListTile(
                    title: Text(list[i]['teacher_name']?.toUpperCase() ?? "STAFF", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text("Score: ${list[i]['total_score']}%", style: const TextStyle(color: Colors.white38)),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => StaffDossierScreen(appraisal: list[i]))),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}