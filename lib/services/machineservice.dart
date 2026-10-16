import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/machinemodel.dart';

class MachineService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  // Create a new machine
  Future<String> createMachine({
    required String name,
    required String qrCode,
    required List<String> failureTypes,
    bool isActive = true,
  }) async {
    try {
      final machineId = _uuid.v4();

      final machine = MachineModel(
        id: machineId,
        name: name,
        qrCode: qrCode,
        failureTypes: failureTypes,
        isActive: isActive,
      );

      await _firestore
          .collection('machines')
          .doc(machineId)
          .set(machine.toMap());

      return machineId;
    } catch (e) {
      throw Exception('Error creating machine: $e');
    }
  }

  Future<List<MachineModel>> getAllMachines() async {
    try {
      final snapshot = await _firestore
          .collection('machines')
          .where('isActive', isEqualTo: true)
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => MachineModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Error getting machines: $e');
    }
  }

  Stream<List<MachineModel>> getAllMachinesStream() {
    return _firestore
        .collection('machines')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => MachineModel.fromMap(doc.data()))
        .toList());
  }

  Future<MachineModel?> getMachineById(String machineId) async {
    try {
      final doc = await _firestore
          .collection('machines')
          .doc(machineId)
          .get();

      if (doc.exists) {
        return MachineModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting machine: $e');
    }
  }

  Future<MachineModel?> getMachineByName(String name) async {
    try {
      final snapshot = await _firestore
          .collection('machines')
          .where('name', isEqualTo: name)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return MachineModel.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      throw Exception('Error getting machine by name: $e');
    }
  }

  Future<MachineModel?> getMachineByQrCode(String qrCode) async {
    try {
      final snapshot = await _firestore
          .collection('machines')
          .where('qrCode', isEqualTo: qrCode)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return MachineModel.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      throw Exception('Error getting machine by QR code: $e');
    }
  }

  Future<List<MachineModel>> searchMachinesByName(String searchTerm) async {
    try {
      final snapshot = await _firestore
          .collection('machines')
          .where('isActive', isEqualTo: true)
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => MachineModel.fromMap(doc.data()))
          .where((machine) => machine.name.toLowerCase().contains(searchTerm.toLowerCase()))
          .toList();
    } catch (e) {
      throw Exception('Error searching machines: $e');
    }
  }

  Future<void> updateMachine(MachineModel machine) async {
    try {
      await _firestore
          .collection('machines')
          .doc(machine.id)
          .update(machine.toMap());
    } catch (e) {
      throw Exception('Error updating machine: $e');
    }
  }

  Future<void> deactivateMachine(String machineId) async {
    try {
      await _firestore
          .collection('machines')
          .doc(machineId)
          .update({'isActive': false});
    } catch (e) {
      throw Exception('Error deactivating machine: $e');
    }
  }

  Future<void> activateMachine(String machineId) async {
    try {
      await _firestore
          .collection('machines')
          .doc(machineId)
          .update({'isActive': true});
    } catch (e) {
      throw Exception('Error activating machine: $e');
    }
  }

  Future<List<String>> getMachineFailureTypes(String machineId) async {
    try {
      final machine = await getMachineById(machineId);
      return machine?.failureTypes ?? [];
    } catch (e) {
      throw Exception('Error getting machine failure types: $e');
    }
  }

  Future<void> updateMachineFailureTypes(String machineId, List<String> failureTypes) async {
    try {
      await _firestore
          .collection('machines')
          .doc(machineId)
          .update({'failureTypes': failureTypes});
    } catch (e) {
      throw Exception('Error updating machine failure types: $e');
    }
  }

  Future<List<MachineModel>> getMachinesWithFailureType(String failureType) async {
    try {
      final snapshot = await _firestore
          .collection('machines')
          .where('failureTypes', arrayContains: failureType)
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => MachineModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Error getting machines with failure type: $e');
    }
  }

  Future<void> batchCreateMachines(List<MachineModel> machines) async {
    try {
      final batch = _firestore.batch();

      for (final machine in machines) {
        final docRef = _firestore.collection('machines').doc(machine.id);
        batch.set(docRef, machine.toMap());
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Error batch creating machines: $e');
    }
  }

  Future<Map<String, int>> getMachineStats() async {
    try {
      final snapshot = await _firestore.collection('machines').get();

      int totalMachines = snapshot.docs.length;
      int activeMachines = snapshot.docs.where((doc) => doc.data()['isActive'] == true).length;
      int inactiveMachines = totalMachines - activeMachines;

      return {
        'total': totalMachines,
        'active': activeMachines,
        'inactive': inactiveMachines,
      };
    } catch (e) {
      throw Exception('Error getting machine stats: $e');
    }
  }
}