import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../models/developer_model.dart'; // IMPORT YOUR MODEL

class DeveloperScreen extends StatelessWidget {
  const DeveloperScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        centerTitle: true,
        title: const Text("CORE ARCHITECTS",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionLabel("SYSTEM ORIGIN"),
            const Text(
              "This appraisal ecosystem was engineered to digitize and secure academic performance metrics through decentralized cloud synchronization.",
              style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.5),
            ),
            const SizedBox(height: 32),

            _sectionLabel("LEAD ENGINEERS"),

            // --- SYNCED SECTION: Mapping the team list to UI cards ---
            ...Developer.team.map((dev) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: _buildDevCard(
                dev.name,
                dev.role,
                dev.expertise,
                dev.nodeHash,
              ),
            )).toList(),

            const SizedBox(height: 32),
            _sectionLabel("SYSTEM ARCHITECTURE"),
            _buildTechBadge("FRONTEND", "FLUTTER SDK 3.x"),
            _buildTechBadge("BACKEND", "SUPABASE BAAS"),
            _buildTechBadge("DATABASE", "POSTGRESQL RELATIONAL"),
            _buildTechBadge("SECURITY", "RLS POLICIES ENABLED"),

            const SizedBox(height: 50),
            Center(
              child: Opacity(
                opacity: 0.2,
                child: Column(
                  children: [
                    const Icon(Icons.verified_user_outlined, color: AppColors.supabaseGreen, size: 30),
                    const SizedBox(height: 8),
                    const Text("BUILD v1.0.4 - STABLE",
                        style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    Text("© ${DateTime.now().year} SCHOOL APPRAISAL SYSTEMS",
                        style: const TextStyle(color: Colors.white, fontSize: 7)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDevCard(String name, String role, String tech, String hash) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.supabaseGreen.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // We use flexible to ensure long names don't cause overflow
              Flexible(
                child: Text(name,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
              ),
              const Icon(Icons.terminal_rounded, color: AppColors.supabaseGreen, size: 18),
            ],
          ),
          const SizedBox(height: 4),
          Text(role, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const Divider(color: Colors.white10, height: 24),
          Row(
            children: [
              const Icon(Icons.code, color: Colors.white24, size: 14),
              const SizedBox(width: 8),
              Text(tech, style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.fingerprint, color: Colors.white24, size: 14),
              const SizedBox(width: 8),
              Text("NODE ID: $hash", style: const TextStyle(color: Colors.white24, fontSize: 10, fontFamily: 'monospace')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTechBadge(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Container(
            width: 80,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.supabaseGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 7, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Text(value, style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12.0, left: 4),
    child: Text(t, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
  );
}