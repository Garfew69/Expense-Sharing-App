import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class AttachmentRepository {
  final _db = Supabase.instance.client;

  // ต้องมี bucket ชื่อ 'receipts' ใน Supabase Storage (มีใน schema ที่ผมให้แล้ว)
  Future<String> uploadReceipt({
    required String groupId,
    required String expenseId,
    required File file,
  }) async {
    final ext = p.extension(file.path).toLowerCase();
    final id = const Uuid().v4();
    final storagePath = '$groupId/$expenseId/$id$ext';
    await _db.storage.from('receipts').upload(storagePath, file);
    // เก็บ metadata ในตาราง attachments (ถ้ามี)
    await _db.from('attachments').insert({
      'expense_id': expenseId,
      'file_path': storagePath,
      'uploaded_by': _db.auth.currentUser!.id,
    });
    return storagePath;
  }
}
