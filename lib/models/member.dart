enum MemberRole {
  borrower,
  manager;

  String get value => switch (this) {
        MemberRole.borrower => 'borrower',
        MemberRole.manager => 'manager',
      };

  String get label => switch (this) {
        MemberRole.borrower => 'Anggota Peminjam',
        MemberRole.manager => 'Pengelola',
      };

  static MemberRole fromString(String? raw) {
    return raw == 'manager' ? MemberRole.manager : MemberRole.borrower;
  }
}

class Member {
  final int? id;
  final String name;
  final String memberNumber;
  final String? whatsapp;
  final String? ktmPhotoPath;
  final MemberRole role;
  final String? adminEmail;
  final DateTime createdAt;

  const Member({
    this.id,
    required this.name,
    required this.memberNumber,
    this.whatsapp,
    this.ktmPhotoPath,
    this.role = MemberRole.borrower,
    this.adminEmail,
    required this.createdAt,
  });

  bool get isManager => role == MemberRole.manager;

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      id: map['id'] as int?,
      name: map['name'] as String,
      memberNumber: map['member_number'] as String,
      whatsapp: map['whatsapp'] as String?,
      ktmPhotoPath: map['ktm_photo_path'] as String?,
      role: MemberRole.fromString(map['role'] as String?),
      adminEmail: map['admin_email'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'member_number': memberNumber,
      'whatsapp': whatsapp,
      'ktm_photo_path': ktmPhotoPath,
      'role': role.value,
      'admin_email': adminEmail,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Member copyWith({
    int? id,
    String? name,
    String? memberNumber,
    String? whatsapp,
    String? ktmPhotoPath,
    bool clearKtmPhoto = false,
    MemberRole? role,
    String? adminEmail,
    bool clearAdminEmail = false,
    DateTime? createdAt,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      memberNumber: memberNumber ?? this.memberNumber,
      whatsapp: whatsapp ?? this.whatsapp,
      ktmPhotoPath: clearKtmPhoto ? null : (ktmPhotoPath ?? this.ktmPhotoPath),
      role: role ?? this.role,
      adminEmail: clearAdminEmail ? null : (adminEmail ?? this.adminEmail),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class MemberSummary {
  final Member member;
  final int activeLoansCount;
  final int unpaidFine;

  const MemberSummary({
    required this.member,
    required this.activeLoansCount,
    required this.unpaidFine,
  });

  bool get hasUnpaidFine => unpaidFine > 0;
}
