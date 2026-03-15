import 'package:cloud_firestore/cloud_firestore.dart';

class Users {
  final String userId;
  final String name;
  final String email;
  final String? phone;
  final String? avatar;
  final String role;
  final String plan;
  final String? gender;
  final String status;

  final String? bankCode;         
  final String? bankAccountNo;   
  final String? bankAccountName;  

  final Timestamp createAt;
  final Timestamp updateAt;

  Users({
    required this.userId,
    required this.name,
    required this.email,
    this.phone,
    this.avatar,
    this.role = 'user',
    this.gender,
    this.status = 'active',
    this.plan = 'free',
    this.bankCode,
    this.bankAccountNo,
    this.bankAccountName,
    Timestamp? createAt,
    Timestamp? updateAt,
  }) : this.createAt = createAt ?? Timestamp.now(),
       this.updateAt = updateAt ?? Timestamp.now();

  Users copyWith({
    String? userId,
    String? name,
    String? email,
    String? phone,
    String? avatar,
    String? role,
    String? gender,
    String? status,
    String? plan,
    String? bankCode,
    String? bankAccountNo,
    String? bankAccountName,
    Timestamp? createAt,
    Timestamp? updateAt,
  }) {
    return Users(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      role: role ?? this.role,
      gender: gender ?? this.gender,
      status: status ?? this.status,
      plan: plan ?? this.plan,
      bankCode: bankCode ?? this.bankCode,
      bankAccountNo: bankAccountNo ?? this.bankAccountNo,
      bankAccountName: bankAccountName ?? this.bankAccountName,
      createAt: createAt ?? this.createAt,
      updateAt: updateAt ?? this.updateAt,
    );
  }

  factory Users.fromJson(Map<String, dynamic> json) {
    return Users(
      userId: json['userId'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      avatar: json['avatar'],
      role: json['role'] ?? 'user',
      gender: json['gender'],
      plan: json['plan'] ?? 'free',
      status: json['status'] ?? 'active',
      bankCode: json['bankCode'],
      bankAccountNo: json['bankAccountNo'],
      bankAccountName: json['bankAccountName'],
      createAt: json['createAt'] is Timestamp
          ? json['createAt']
          : Timestamp.now(),
      updateAt: json['updateAt'] is Timestamp
          ? json['updateAt']
          : Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'email': email,
      'phone': phone,
      'avatar': avatar,
      'gender': gender,
      'role': role,
      'status': status,
      'plan': plan,
      'bankCode': bankCode,
      'bankAccountNo': bankAccountNo,
      'bankAccountName': bankAccountName,
      'createAt': createAt,
      'updateAt': updateAt,
    };
  }
}