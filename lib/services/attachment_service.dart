import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class AttachmentService {
  final supabase = Supabase.instance.client;

  // ---------------------------------------------------------------------------
  // GET ACTIVE SEMESTER
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>?> _getActiveSemester() async {
    final semester = await supabase
        .from('attachment_semesters')
        .select()
        .eq('is_active', true)
        .maybeSingle();

    return semester;
  }

  // ---------------------------------------------------------------------------
  // GET INDUSTRIAL ATTACHMENT DETAILS FOR A STUDENT
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>?> getIndustrialDetails(String studentId) async {
    try {
      final semester = await _getActiveSemester();
      if (semester == null) return null;

      final semesterId = semester['id'];

      final data = await supabase
          .from('industrial_attachment_details')
          .select()
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semesterId)
          .maybeSingle();

      return data;
    } catch (e) {
      throw Exception("Failed to load industrial attachment details: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // UPLOAD PAYMENT RECEIPT
  // ---------------------------------------------------------------------------
  Future<void> uploadReceipt({
    required String studentId,
    required File receipt,
  }) async {
    try {
      // 1️⃣ Get active semester
      final semester = await _getActiveSemester();
      if (semester == null) {
        throw Exception("No active attachment semester found.");
      }

      final semesterId = semester['id'];

      // 2️⃣ Find student's industrial attachment record
      final record = await supabase
          .from('industrial_attachment_details')
          .select()
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semesterId)
          .maybeSingle();

      if (record == null) {
        throw Exception(
          "You must first submit your attachment details before uploading a receipt.",
        );
      }

      final recordId = record['id'];

      // 3️⃣ Upload receipt to Supabase Storage
      final fileExt = receipt.path.split('.').last;
      final fileName =
          "receipt_${studentId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt";

      final storage = supabase.storage.from('receipts');

      await storage.upload(
        fileName,
        receipt,
        fileOptions: const FileOptions(upsert: true),
      );

      // 4️⃣ Get public URL
      final url = storage.getPublicUrl(fileName);

      // 5️⃣ Update industrial_attachment_details with receipt URL
      await supabase
          .from('industrial_attachment_details')
          .update({'payment_receipt_url': url})
          .eq('id', recordId);
    } catch (e) {
      throw Exception("Failed to upload receipt: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // UPDATE INDUSTRIAL ATTACHMENT DETAILS (ADMIN USE)
  // ---------------------------------------------------------------------------
  Future<void> updateIndustrialDetails(
      String recordId,
      Map<String, dynamic> updates,
      ) async {
    try {
      await supabase
          .from('industrial_attachment_details')
          .update(updates)
          .eq('id', recordId);
    } catch (e) {
      throw Exception("Failed to update industrial details: $e");
    }
  }
}
