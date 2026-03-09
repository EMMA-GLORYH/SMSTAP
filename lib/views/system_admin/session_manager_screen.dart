import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';

class SessionManagerScreen extends StatefulWidget {
  const SessionManagerScreen({super.key});

  @override
  State<SessionManagerScreen> createState() => _SessionManagerScreenState();
}

class _SessionManagerScreenState extends State<SessionManagerScreen> {
  final _supabase = Supabase.instance.client;
  final _titleController = TextEditingController(text: "Regular School Day");

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  int _lateGracePeriod = 20;
  int _sessionDurationHours = 4; // Added for conflict end-time calculation
  bool _isSaving = false;

  // --- LOGIC METHODS ---

  Duration _parseDuration(String timeString) {
    final parts = timeString.split(':');
    return Duration(hours: int.parse(parts[0]), minutes: int.parse(parts[1]));
  }

  Future<void> _scheduleSession() async {
    if (_titleController.text.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final String dateString = DateFormat('yyyy-MM-dd').format(_selectedDate);

      // 1. Define the proposed time window
      final newStart = Duration(hours: _startTime.hour, minutes: _startTime.minute);
      final newEnd = newStart + Duration(hours: _sessionDurationHours);

      // 2. FETCH EXISTING FOR CONFLICT CHECK
      final existingSessions = await _supabase
          .from('school_sessions')
          .select()
          .eq('session_date', dateString);

      bool hasConflict = false;
      for (var session in existingSessions) {
        final exStart = _parseDuration(session['start_time']);
        // Use cutoff_time if exists, otherwise assume 4 hours from start
        final exEnd = session['cutoff_time'] != null
            ? _parseDuration(session['cutoff_time'])
            : exStart + const Duration(hours: 4);

        // OVERLAP ALGORITHM: (StartA < EndB) AND (EndA > StartB)
        if (newStart < exEnd && newEnd > exStart) {
          hasConflict = true;
          break;
        }
      }

      if (hasConflict) {
        _showConflictDialog();
        return;
      }

      // 3. PROCEED TO SAVE
      final formattedStart = "${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}:00";
      final cutoffTime = "${(_startTime.hour + _sessionDurationHours).toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}:00";

      await _supabase.from('school_sessions').insert({
        'session_date': dateString,
        'title': _titleController.text.trim(),
        'start_time': formattedStart,
        'cutoff_time': cutoffTime,
        'late_threshold_minutes': _lateGracePeriod,
        'session_type': _titleController.text.toLowerCase().contains('day') ? 'academic' : 'event',
      });

      if (mounted) _showSuccessSnackBar("PROTOCOL SECURED FOR ${DateFormat('MMM dd').format(_selectedDate)}");

    } catch (e) {
      debugPrint("Schedule Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // --- UI COMPONENTS ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("SESSION PROTOCOLS", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel("EVENT DATE"),
                  _buildPickerTile(
                    label: DateFormat('EEEE, MMMM dd, yyyy').format(_selectedDate),
                    icon: Icons.calendar_today_rounded,
                    onTap: _selectDate,
                  ),
                  const SizedBox(height: 25),

                  _sectionLabel("PROGRAM IDENTITY"),
                  _buildTextField("e.g. Staff General Meeting", _titleController),
                  const SizedBox(height: 25),

                  _sectionLabel("TIME WINDOW & GRACE"),
                  _buildPickerTile(
                    label: "Starts at: ${_startTime.format(context)}",
                    icon: Icons.access_time_rounded,
                    onTap: _selectTime,
                  ),

                  const SizedBox(height: 15),
                  _subLabel("SESSION DURATION: $_sessionDurationHours HOURS"),
                  Slider(
                    value: _sessionDurationHours.toDouble(),
                    min: 1, max: 12, divisions: 11,
                    activeColor: AppColors.supabaseGreen,
                    onChanged: (v) => setState(() => _sessionDurationHours = v.toInt()),
                  ),

                  _subLabel("LATE GRACE: $_lateGracePeriod MIN"),
                  Slider(
                    value: _lateGracePeriod.toDouble(),
                    min: 0, max: 60, divisions: 12,
                    activeColor: Colors.orangeAccent,
                    onChanged: (v) => setState(() => _lateGracePeriod = v.toInt()),
                  ),
                  const SizedBox(height: 30),

                  _buildActionButton(),
                  const SizedBox(height: 40),

                  _sectionLabel("UPCOMING SCHEDULE"),
                  _buildUpcomingList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- REUSABLE WIDGETS ---

  void _showConflictDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.supabaseDark,
        title: const Text("TIMELINE CONFLICT", style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w900)),
        content: const Text("Another program is already scheduled for this time slot. Please adjust the timing.",
            style: TextStyle(color: Colors.white70, fontSize: 11)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("RETRY")),
        ],
      ),
    );
  }

  void _showSuccessSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: AppColors.supabaseGreen));
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(context: context, initialTime: _startTime);
    if (time != null) setState(() => _startTime = time);
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.supabaseGreen),
        onPressed: _isSaving ? null : _scheduleSession,
        child: _isSaving
            ? const CircularProgressIndicator(color: Colors.black)
            : const Text("SYNCHRONIZE TO CLOUD", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildUpcomingList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('school_sessions').stream(primaryKey: ['id']).order('session_date'),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final sessions = snapshot.data!.where((s) => DateTime.parse(s['session_date']).isAfter(DateTime.now().subtract(const Duration(days: 1)))).toList();

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sessions.length,
          itemBuilder: (context, index) {
            final s = sessions[index];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s['title'].toString().toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              subtitle: Text("${s['session_date']} | Starts: ${s['start_time']}", style: const TextStyle(color: Colors.white24, fontSize: 10)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                onPressed: () async => await _supabase.from('school_sessions').delete().eq('id', s['id']),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sectionLabel(String t) => Text(t, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1));
  Widget _subLabel(String t) => Text(t, style: const TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.bold));

  Widget _buildPickerTile({required String label, required IconData icon, required VoidCallback onTap}) {
    return ListTile(
      onTap: onTap,
      tileColor: AppColors.supabaseDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: AppColors.supabaseGreen, size: 20),
      title: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white12),
        filled: true,
        fillColor: AppColors.supabaseDark,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}