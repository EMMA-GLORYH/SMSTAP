class ProfileModel {
  final String id;
  final String? staffId;
  final String phoneNumber;
  final String fullName;
  final String? department;

  // Verification Flags
  final bool isActive;
  final String? verifiedBy;

  // Professional Role Flags
  final bool isSystemAdmin;
  final bool isDeptHead;
  final bool isTeacher;

  ProfileModel({
    required this.id,
    this.staffId,
    required this.phoneNumber,
    required this.fullName,
    this.department,
    required this.isActive,
    this.verifiedBy,
    required this.isSystemAdmin,
    required this.isDeptHead,
    required this.isTeacher,
  });

  // Converts Supabase Map to Flutter Object
  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'],
      staffId: map['staff_id'],
      phoneNumber: map['phone_number'] ?? '',
      fullName: map['full_name'] ?? 'Guest User',
      department: map['department'],
      isActive: map['is_active'] ?? false,
      verifiedBy: map['verified_by'],
      isSystemAdmin: map['is_system_admin'] ?? false,
      isDeptHead: map['is_dept_head'] ?? false,
      isTeacher: map['is_teacher'] ?? true,
    );
  }

  // Helper method to convert Object back to Map for Supabase updates
  Map<String, dynamic> toMap() {
    return {
      'full_name': fullName,
      'staff_id': staffId,
      'department': department,
      'is_system_admin': isSystemAdmin,
      'is_dept_head': isDeptHead,
      'is_teacher': isTeacher,
      'is_active': isActive,
    };
  }
}