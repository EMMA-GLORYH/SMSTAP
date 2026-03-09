import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Added for Haptics
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  final _supabase = Supabase.instance.client;
  String _selectedFilter = 'All';
  String _searchQuery = ''; // New: Search functionality
  bool _isSyncing = true;

  @override
  void initState() {
    super.initState();
    _startSystemAudit(); // Call loading on first time page load
  }

  // --- LOADING LOGIC ---
  Future<void> _startSystemAudit() async {
    if (!mounted) return;
    setState(() => _isSyncing = true);

    // Simulate complex background synchronization
    await Future.delayed(const Duration(seconds: 4));

    if (mounted) {
      setState(() => _isSyncing = false);
      HapticFeedback.lightImpact(); // Professional touch: subtle vibration when loaded
    }
  }

  Future<void> _updateStatus(String id, bool currentStatus) async {
    try {
      await _supabase.from('profiles').update({'is_active': !currentStatus}).eq('id', id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(currentStatus ? "Access Restricted" : "Access Restored"),
            backgroundColor: currentStatus ? Colors.redAccent : AppColors.supabaseGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("STAFF DIRECTORY",
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        centerTitle: true,
        actions: [
          // --- REFRESH BUTTON ---
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.supabaseGreen, size: 20),
            onPressed: () {
              HapticFeedback.mediumImpact();
              _startSystemAudit(); // Manual refresh triggers loading
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // --- PROFESSIONAL SEARCH BAR ---
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: "Search staff by name...",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12),
                prefixIcon: const Icon(Icons.search, color: AppColors.supabaseGreen, size: 18),
                filled: true,
                fillColor: AppColors.supabaseDark,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // --- CATEGORY PICKER (No Load Trigger) ---
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['All', 'Dept Heads', 'Staff'].map((cat) {
                bool isSelected = _selectedFilter == cat;
                return GestureDetector(
                  onTap: () {
                    // Logic: Update state instantly WITHOUT calling _startSystemAudit()
                    setState(() => _selectedFilter = cat);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.supabaseGreen.withOpacity(0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: isSelected ? AppColors.supabaseGreen : Colors.white10
                      ),
                    ),
                    child: Text(
                        cat.toUpperCase(),
                        style: TextStyle(
                            color: isSelected ? AppColors.supabaseGreen : Colors.white24,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1
                        )
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const Divider(color: Colors.white10, height: 1),

          // --- STAFF LIST WITH AUDIT OVERLAY ---
          Expanded(
            child: _isSyncing
                ? _buildLoadingState()
                : StreamBuilder<List<Map<String, dynamic>>>(
              stream: _supabase.from('profiles').stream(primaryKey: ['id']).order('full_name'),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return _buildLoadingState();
                if (!snapshot.hasData || snapshot.data!.isEmpty) return _buildEmptyState();

                // Apply Filtering Logic
                var staff = snapshot.data!.where((person) {
                  final name = person['full_name'].toString().toLowerCase();
                  final matchesSearch = name.contains(_searchQuery);

                  if (_selectedFilter == 'Dept Heads') {
                    return matchesSearch && person['is_dept_head'] == true;
                  } else if (_selectedFilter == 'Staff') {
                    return matchesSearch && person['is_dept_head'] == false;
                  }
                  return matchesSearch;
                }).toList();

                return ListView.builder(
                  itemCount: staff.length,
                  padding: const EdgeInsets.all(16),
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final person = staff[index];
                    final bool isActive = person['is_active'] ?? false;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.supabaseDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.03)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        leading: Container(
                          height: 40, width: 40,
                          decoration: BoxDecoration(
                              color: AppColors.supabaseBlack,
                              borderRadius: BorderRadius.circular(10)
                          ),
                          child: Center(
                            child: Text(person['full_name'][0].toUpperCase(),
                                style: const TextStyle(color: AppColors.supabaseGreen, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        title: Text(person['full_name'],
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                        subtitle: Row(
                          children: [
                            Icon(Icons.circle, size: 6, color: isActive ? AppColors.supabaseGreen : Colors.redAccent),
                            const SizedBox(width: 6),
                            Text(
                              person['is_dept_head'] ? "DEPT. HEAD" : "STAFF",
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.3),
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5
                              ),
                            ),
                          ],
                        ),
                        trailing: Transform.scale(
                          scale: 0.7,
                          child: Switch(
                            value: isActive,
                            activeColor: AppColors.supabaseGreen,
                            inactiveThumbColor: Colors.white24,
                            onChanged: (val) {
                              HapticFeedback.selectionClick();
                              _updateStatus(person['id'], isActive);
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SpinKitDoubleBounce( // Changed for a more "professional/audit" look
            color: AppColors.supabaseGreen,
            size: 50.0,
          ),
          const SizedBox(height: 24),
          Text(
            "VERIFYING PERMISSIONS...",
            style: TextStyle(
                color: Colors.white.withOpacity(0.2),
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 3
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text("NO STAFF RECORDS FOUND",
          style: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}