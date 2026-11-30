class UserModel {
  final String id;
  final String name;
  final String email;
  final String role;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
  };
}

class EmployeeModel {
  final int id;
  final String employeeNo;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? photoUrl;
  final String? branch;
  final String? department;
  final String? designation;

  EmployeeModel({
    required this.id,
    required this.employeeNo,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.photoUrl,
    this.branch,
    this.department,
    this.designation,
  });

  String get fullName => '$firstName $lastName'.trim();

  static String? _extractName(dynamic val) {
    if (val == null) return null;
    if (val is String) return val;
    if (val is Map) return val['name']?.toString();
    return val.toString();
  }

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    final rawName = json['name']?.toString() ?? '';
    final fName = json['first_name']?.toString() ??
        (rawName.isNotEmpty ? rawName.split(' ').first : '');
    final lName = json['last_name']?.toString() ??
        (rawName.contains(' ') ? rawName.split(' ').sublist(1).join(' ') : '');

    return EmployeeModel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      employeeNo: json['employee_no']?.toString() ??
          json['emp_id']?.toString() ??
          '',
      firstName: fName,
      lastName: lName,
      phone: json['phone']?.toString() ?? json['mobile']?.toString(),
      photoUrl: json['photo_url']?.toString() ??
          json['photo']?.toString() ??
          json['avatar']?.toString(),
      branch: _extractName(json['branch']),
      department: _extractName(json['department']),
      designation: _extractName(json['designation']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'employee_no': employeeNo,
    'first_name': firstName,
    'last_name': lastName,
    'phone': phone,
    'photo_url': photoUrl,
    'branch': branch,
    'department': department,
    'designation': designation,
  };
}

class CompanyModel {
  final String name;
  final String? logoUrl;

  CompanyModel({
    required this.name,
    this.logoUrl,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      name: json['name']?.toString() ?? '',
      logoUrl: json['logo_url']?.toString() ?? json['logo']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'logo_url': logoUrl,
  };
}

