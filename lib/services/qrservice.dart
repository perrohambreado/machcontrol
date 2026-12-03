import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/machinemodel.dart';

class QRService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<Map<String, dynamic>?> validateQRCode(String qrData) async {
    try {
      final machineId = qrData.trim();

      final doc = await _firestore.collection('machines').doc(machineId).get();

      if (doc.exists && doc.data() != null) {
        final machineData = doc.data()!;
        final machine = MachineModel.fromMap(machineData);

        if (!machine.isActive) {
          return null;
        }

        return {
          'machineId': machine.id,
          'machineName': machine.name,
          'failureTypes': machine.failureTypes,
          'qrCode': machine.qrCode,
        };
      }

      return null;
    } catch (e) {
      debugPrint('Error validating QR code: $e');
      return null;
    }
  }
}