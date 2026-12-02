import 'package:cloud_firestore/cloud_firestore.dart';

class InquiryModel {
  final String id;
  final String residentName;
  final String residentEmail;
  final String residentPhone;
  final String providerId;
  final String providerName;
  final String serviceTitle;
  final String preferredSchedule;
  final String message;
  final String status; // 'Submitted', 'Pending Review'
  final DateTime createdAt;

  const InquiryModel({
    required this.id,
    required this.residentName,
    required this.residentEmail,
    required this.residentPhone,
    required this.providerId,
    required this.providerName,
    required this.serviceTitle,
    required this.preferredSchedule,
    required this.message,
    this.status = 'Submitted',
    required this.createdAt,
  });

  String get formattedDate => '${createdAt.month}/${createdAt.day}/${createdAt.year}';

  bool get isPending {
    final s = status.toLowerCase();
    return s != 'accepted' && s != 'completed' && s != 'declined';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'residentName': residentName,
      'residentEmail': residentEmail,
      'residentPhone': residentPhone,
      'providerId': providerId,
      'providerName': providerName,
      'serviceTitle': serviceTitle,
      'preferredSchedule': preferredSchedule,
      'message': message,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory InquiryModel.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parsedDate = DateTime.now();
    final rawDate = map['createdAt'];
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    return InquiryModel(
      id: docId,
      residentName: map['residentName'] ?? '',
      residentEmail: map['residentEmail'] ?? '',
      residentPhone: map['residentPhone'] ?? '',
      providerId: map['providerId'] ?? '',
      providerName: map['providerName'] ?? '',
      serviceTitle: map['serviceTitle'] ?? '',
      preferredSchedule: map['preferredSchedule'] ?? '',
      message: map['message'] ?? '',
      status: map['status'] ?? 'Submitted',
      createdAt: parsedDate,
    );
  }

  InquiryModel copyWith({
    String? id,
    String? residentName,
    String? residentEmail,
    String? residentPhone,
    String? providerId,
    String? providerName,
    String? serviceTitle,
    String? preferredSchedule,
    String? message,
    String? status,
    DateTime? createdAt,
  }) {
    return InquiryModel(
      id: id ?? this.id,
      residentName: residentName ?? this.residentName,
      residentEmail: residentEmail ?? this.residentEmail,
      residentPhone: residentPhone ?? this.residentPhone,
      providerId: providerId ?? this.providerId,
      providerName: providerName ?? this.providerName,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      preferredSchedule: preferredSchedule ?? this.preferredSchedule,
      message: message ?? this.message,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
