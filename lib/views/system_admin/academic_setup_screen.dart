import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';

class AcademicSetupScreen extends StatefulWidget {
  const AcademicSetupScreen({super.key});

  @override
  State<AcademicSetupScreen> createState() => _AcademicSetupScreenState();
}

class _AcademicSetupScreenState extends State<AcademicSetupScreen> {
  final _supabase = Supabase.instance.client;
  final _classNameController = TextEditingController();
  final _subjectNameController = TextEditingController();

  String? _selectedClassId;
  String? _selectedDept;
  String _activeFilter = 'All'; // New: Filter state
  bool _isSaving = false;
  bool _isInitialLoading = true;
  bool _isFilterExpanded = false; // New: Collapse state

  final List<String> _departments = ['KG', 'Primary', 'JHS'];

  @override
  void initState() {
    super.initState();
    _loadScreenData();
  }

  Future<void> _loadScreenData() async {
    await Future.delayed(const Duration(seconds: 3)); // Slightly faster sync
    if (mounted) setState(() => _isInitialLoading = false);
  }

  // --- DATABASE ACTIONS (Unchanged Logic) ---

  Future<void> _addClass() async {
    if (_classNameController.text.isEmpty || _selectedDept == null) return;
    setState(() => _isSaving = true);
    try {
      await _supabase.from('classes').insert({
        'class_name': _classNameController.text.trim(),
        'department': _selectedDept
      });
      _classNameController.clear();
      if (mounted) {
        Navigator.pop(context);
        _showFeedback("Class node successfully established", false);
      }
    } catch (e) {
      _showFeedback("Sync Error: $e", true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addSubject() async {
    if (_subjectNameController.text.isEmpty || _selectedClassId == null) return;
    setState(() => _isSaving = true);
    try {
      await _supabase.from('subjects').insert({
        'subject_name': _subjectNameController.text.trim(),
        'class_id': _selectedClassId
      });
      _subjectNameController.clear();
      if (mounted) {
        Navigator.pop(context);
        _showFeedback("Subject data successfully pushed", false);
      }
    } catch (e) {
      _showFeedback("Write Error: $e", true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showFeedback(String msg, bool err) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
      backgroundColor: err ? Colors.redAccent : AppColors.supabaseGreen,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.supabaseBlack,
          appBar: AppBar(
            title: const Text("ACADEMIC STRUCTURE",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            backgroundColor: AppColors.supabaseDark,
            elevation: 0,
            centerTitle: true,
          ),
          body: _isInitialLoading
              ? _buildPulseLoader("INITIALIZING ACADEMIC REPOSITORY...")
              : _buildMainContent(),
        ),
        if (_isSaving) const _SavingOverlay(),
      ],
    );
  }

  Widget _buildPulseLoader(String label) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SpinKitPulse(color: AppColors.supabaseGreen, size: 60.0),
          const SizedBox(height: 24),
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 2)),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return Column(
      children: [
        _buildFilterPanel(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _buildSectionHeader("STRUCTURAL OVERVIEW"),
              _buildDepartmentalLists(),
              const SizedBox(height: 32),
              _buildSectionHeader("CONFIGURATION MODULES"),
              _buildActionCard("Configure New Class", "Define a class level", Icons.add_business_rounded, _showAddClassSheet),
              _buildActionCard("Define Subject", "Assign subject to class", Icons.menu_book_rounded, _showAddSubjectSheet),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ],
    );
  }

  // --- COLLAPSIBLE FILTER PANEL ---
  Widget _buildFilterPanel() {
    return Container(
      width: double.infinity,
      color: AppColors.supabaseDark,
      child: Column(
        children: [
          ListTile(
            dense: true,
            title: Text("FILTER BY DEPARTMENT: $_activeFilter",
                style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
            trailing: Icon(
              _isFilterExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.supabaseGreen, size: 18,
            ),
            onTap: () => setState(() => _isFilterExpanded = !_isFilterExpanded),
          ),
          if (_isFilterExpanded)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0, left: 16, right: 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', ..._departments].map((dept) {
                    bool isSelected = _activeFilter == dept;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(dept, style: TextStyle(color: isSelected ? Colors.black : Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        selected: isSelected,
                        selectedColor: AppColors.supabaseGreen,
                        backgroundColor: AppColors.supabaseBlack,
                        onSelected: (val) => setState(() {
                          _activeFilter = dept;
                          _isFilterExpanded = false;
                        }),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDepartmentalLists() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('classes').stream(primaryKey: ['id']),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LinearProgressIndicator(color: AppColors.supabaseGreen);

        // Apply Filter Logic
        final filteredData = _activeFilter == 'All'
            ? snapshot.data!
            : snapshot.data!.where((c) => c['department'] == _activeFilter).toList();

        if (filteredData.isEmpty) return _buildEmptyState();

        return Column(
          children: filteredData.map((cls) => _buildExpandableClassCard(cls)).toList(),
        );
      },
    );
  }

  Widget _buildExpandableClassCard(Map<String, dynamic> cls) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ExpansionTile(
        shape: const RoundedRectangleBorder(side: BorderSide.none),
        leading: Icon(Icons.school_outlined, color: AppColors.supabaseGreen.withOpacity(0.5), size: 20),
        title: Text(cls['class_name'].toString().toUpperCase(),
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
        subtitle: Text(cls['department'],
            style: const TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold)),
        children: [
          _buildSubjectList(cls['id'].toString()),
        ],
      ),
    );
  }

  Widget _buildSubjectList(String classId) {
    return StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('subjects').stream(primaryKey: ['id']).eq('class_id', classId),
        builder: (context, snapshot) {
          final subjects = snapshot.data ?? [];
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("REGISTERED SUBJECTS:", style: TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                if (subjects.isEmpty)
                  const Text("No subjects defined for this node.", style: TextStyle(color: Colors.white10, fontSize: 10)),
                Wrap(
                  spacing: 6, runSpacing: 6,
                  children: subjects.map((sub) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: AppColors.supabaseBlack,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white.withOpacity(0.1))
                    ),
                    child: Text(sub['subject_name'], style: const TextStyle(color: Colors.white70, fontSize: 10)),
                  )).toList(),
                ),
              ],
            ),
          );
        }
    );
  }

  // --- UI HELPERS ---

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40.0),
      child: Center(
        child: Text("NO DATA NODES FOUND IN $_activeFilter",
            style: const TextStyle(color: Colors.white10, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
    );
  }

  Widget _buildSectionHeader(String title) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(title,
          style: const TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)));

  Widget _buildActionCard(String t, String s, IconData i, VoidCallback onTap) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: AppColors.supabaseDark,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.supabaseGreen.withOpacity(0.1)),
    ),
    child: ListTile(
        leading: Icon(i, color: AppColors.supabaseGreen, size: 20),
        title: Text(t, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
        subtitle: Text(s, style: const TextStyle(color: Colors.white38, fontSize: 10)),
        trailing: const Icon(Icons.add_circle_outline_rounded, color: AppColors.supabaseGreen, size: 20),
        onTap: _isSaving ? null : onTap),
  );

  // --- MODAL SHEETS (Modified for Design Consistency) ---

  void _showAddClassSheet() {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.supabaseDark,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (context) => StatefulBuilder(
            builder: (context, setModalState) => Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 25, right: 25, top: 25),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text("CREATE CLASS NODE",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1)),
                  const SizedBox(height: 25),
                  DropdownButtonFormField<String>(
                      dropdownColor: AppColors.supabaseDark,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: _inputDeco("Department Sector"),
                      items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: (val) => setModalState(() => _selectedDept = val)),
                  const SizedBox(height: 15),
                  TextField(
                      controller: _classNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDeco("Class Name Identification")),
                  const SizedBox(height: 30),
                  _buildSubmitButton("AUTHENTICATE & SAVE", _addClass),
                  const SizedBox(height: 30)
                ]))));
  }

  void _showAddSubjectSheet() {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.supabaseDark,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (context) => StatefulBuilder(
            builder: (context, setModalState) => Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 25, right: 25, top: 25),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text("DEFINE SUBJECT DATA",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1)),
                  const SizedBox(height: 25),
                  StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _supabase.from('classes').stream(primaryKey: ['id']),
                      builder: (context, snapshot) => DropdownButtonFormField<String>(
                          dropdownColor: AppColors.supabaseDark,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          decoration: _inputDeco("Target Class Node"),
                          items: snapshot.data
                              ?.map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['class_name'])))
                              .toList(),
                          onChanged: (val) => setModalState(() => _selectedClassId = val))),
                  const SizedBox(height: 15),
                  TextField(
                      controller: _subjectNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDeco("Subject Nomenclature")),
                  const SizedBox(height: 30),
                  _buildSubmitButton("COMMENCE WRITE", _addSubject),
                  const SizedBox(height: 30)
                ]))));
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
      filled: true,
      fillColor: AppColors.supabaseBlack.withOpacity(0.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.05))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.05))));

  Widget _buildSubmitButton(String label, VoidCallback onPressed) => SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.supabaseGreen,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: onPressed,
          child: Text(label, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1.5))));
}

class _SavingOverlay extends StatelessWidget {
  const _SavingOverlay();
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black87,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpinKitPulse(color: AppColors.supabaseGreen, size: 80.0),
            SizedBox(height: 20),
            Text("EXECUTING DATABASE WRITE...", style: TextStyle(color: AppColors.supabaseGreen, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 2)),
          ],
        ),
      ),
    );
  }
}