// lib/models/developer_model.dart

class Developer {
  final String name;
  final String role;
  final String expertise;
  final String github;
  final String nodeHash; // Adding that "Tech" ID we used in the UI

  Developer({
    required this.name,
    required this.role,
    required this.expertise,
    required this.github,
    required this.nodeHash,
  });

  // STATIC LIST: This acts as your "Source of Truth" for the Dev Screen
  static List<Developer> team = [
    Developer(
      name: "ELIJAH EMMANUEL HIENWO",
      role: "LEAD SYSTEMS ARCHITECT",
      expertise: "FLUTTER • SUPABASE • POSTGRES",
      github: "github.com/yourusername",
      nodeHash: "0x71...829",
    ),
    // You can add more teammates here in the future
  ];
}