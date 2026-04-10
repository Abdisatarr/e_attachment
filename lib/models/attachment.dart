class Attachment {
  final String id;
  final String semesterId;
  final String studentId;

  final String? paymentReceiptUrl;
  final String? supervisorId;

  final bool supervised;
  final bool marksRewarded;

  // ⭐ NEW FIELDS
  final String? companyName;
  final String? attachmentLocation;
  final String? industrialSupervisorName;
  final String? industrialSupervisorEmail;
  final String? industrialSupervisorPhone;
  final String? attachmentStatus;

  final DateTime? startDate;
  final DateTime? endDate;

  Attachment({
    required this.id,
    required this.semesterId,
    required this.studentId,
    this.paymentReceiptUrl,
    this.supervisorId,
    required this.supervised,
    required this.marksRewarded,

    // NEW
    this.companyName,
    this.attachmentLocation,
    this.industrialSupervisorName,
    this.industrialSupervisorEmail,
    this.industrialSupervisorPhone,
    this.attachmentStatus,
    this.startDate,
    this.endDate,
  });

  factory Attachment.fromJson(Map<String, dynamic> json) {
    return Attachment(
      id: json['id']?.toString() ?? '',
      semesterId: json['semester_id']?.toString() ?? '',
      studentId: json['student_id']?.toString() ?? '',

      paymentReceiptUrl: json['payment_receipt_url'],
      supervisorId: json['supervisor_id']?.toString(),

      supervised: json['supervised'] == true,
      marksRewarded: json['marks_awarded'] == true,

      companyName: json['company_name'],
      attachmentLocation: json['attachment_location'],

      industrialSupervisorName: json['industrial_supervisor_name'],
      industrialSupervisorEmail: json['industrial_supervisor_email'],
      industrialSupervisorPhone: json['industrial_supervisor_phone'],

      attachmentStatus: json['attachment_status'],

      startDate: json['start_date'] == null
          ? null
          : (json['start_date'] is String
          ? DateTime.parse(json['start_date'])
          : json['start_date'] as DateTime),

      endDate: json['end_date'] == null
          ? null
          : (json['end_date'] is String
          ? DateTime.parse(json['end_date'])
          : json['end_date'] as DateTime),
    );
  }

}
