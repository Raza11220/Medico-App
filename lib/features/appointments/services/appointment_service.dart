import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:medico/core/services/firestore_service.dart';

Future<void> cancelVisit(
  DocumentReference<DocumentData> ref,
  DocumentData appointment,
) async {
  final id = ref.id;
  final status = appointment['status'];
  final slot = db
      .collection('doctors')
      .doc(appointment['doctorId'])
      .collection('slots')
      .doc(appointment['slotId']);
  await db.runTransaction((tx) async {
    final latest = (await tx.get(ref)).data();
    final reserved = (await tx.get(slot)).data();
    if (latest?['status'] != status || reserved?['appointmentId'] != id) {
      throw StateError('This appointment has changed.');
    }
    tx.update(ref, {'status': 'cancelled', 'updatedAt': serverTimestamp});
    tx.update(slot, {
      'status': 'available',
      'appointmentId': FieldValue.delete(),
    });
  });
}

/// Reserves the reviewed slot. A reschedule releases the old slot in the same transaction.
Future<String> reserveVisit({
  required String doctorId,
  required String patientId,
  required String slotId,
  required DocumentData doctor,
  required DocumentData selected,
  String? replaceId,
}) async {
  final firestore = db;
  final doctorRef = firestore.collection('doctors').doc(doctorId);
  final slots = doctorRef.collection('slots');
  final slotRef = slots.doc(slotId);
  final profileRef = firestore.collection('users').doc(patientId);
  final appointmentRef = firestore.collection('appointments').doc();
  await firestore.runTransaction<void>((transaction) async {
    // Read the profile and slot before making any writes.
    final profileSnapshot = await transaction.get(profileRef);
    final slotSnapshot = await transaction.get(slotRef);

    final current = (await transaction.get(doctorRef)).data();
    if (current?['consultationFee'] != doctor['consultationFee'] ||
        current?['currency'] != doctor['currency'] ||
        slotSnapshot.data()?['startAt'] != selected['startAt'] ||
        slotSnapshot.data()?['endAt'] != selected['endAt']) {
      throw StateError('Booking details changed. Review again.');
    }
    final rawName = profileSnapshot.data()?['name'];

    if (rawName is! String || rawName.trim().isEmpty || rawName.length > 100) {
      throw StateError(
        'Your profile name is missing. Sign out and sign in again '
        'to complete your profile, then retry.',
      );
    }

    final slot = slotSnapshot.data();

    if (slot == null || slot['status'] != 'available') {
      throw StateError('This slot is no longer available.');
    }

    final start = slot['startAt'];
    final end = slot['endAt'];

    if (start is! Timestamp || end is! Timestamp) {
      throw StateError('This slot has invalid timing.');
    }

    if (!start.toDate().isAfter(DateTime.now())) {
      throw StateError('This slot has already started.');
    }

    if (!end.toDate().isAfter(start.toDate())) {
      throw StateError('This slot has invalid timing.');
    }

    // Move both reservations together so a conflict cannot drop the original.
    if (replaceId != null) {
      final oldRef = firestore.collection('appointments').doc(replaceId);
      final old = (await transaction.get(oldRef)).data();
      if (old == null ||
          old['patientId'] != patientId ||
          old['doctorId'] != doctorId ||
          !['requested', 'confirmed'].contains(old['status'])) {
        throw StateError('Original appointment changed.');
      }
      final previous = slots.doc(old['slotId']);
      if ((await transaction.get(previous)).data()?['appointmentId'] !=
          oldRef.id) {
        throw StateError('This booking has changed.');
      }
      transaction.update(oldRef, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(previous, {
        'status': 'available',
        'appointmentId': FieldValue.delete(),
      });
    }
    transaction.set(appointmentRef, {
      'patientId': patientId,
      'fee': doctor['consultationFee'] ?? 0,
      'currency': doctor['currency'] ?? 'PKR',
      'patientName': rawName,
      'doctorId': doctorId,
      'slotId': slotId,
      'startAt': start,
      'endAt': end,
      'status': 'requested',
      'createdAt': FieldValue.serverTimestamp(),
    });

    transaction.update(slotRef, {
      'status': 'reserved',
      'appointmentId': appointmentRef.id,
    });
  });

  return appointmentRef.id;
}

/// Only the assigned doctor can decide a pending request.
Future<void> decideVisit({
  required String doctorId,
  required String appointmentId,
  required bool accept,
}) async {
  final firestore = FirebaseFirestore.instance;
  final appointmentRef = firestore
      .collection('appointments')
      .doc(appointmentId);

  await firestore.runTransaction<void>((transaction) async {
    final appointmentSnapshot = await transaction.get(appointmentRef);
    final booking = appointmentSnapshot.data();

    if (booking == null) {
      throw StateError('This appointment no longer exists.');
    }

    if (booking['doctorId'] != doctorId) {
      throw StateError('This appointment belongs to another doctor.');
    }

    if (booking['status'] != 'requested') {
      throw StateError('This request has already been processed.');
    }

    final timestamp = booking['startAt'];
    final start = timestamp is Timestamp ? timestamp.toDate() : null;

    if (accept && (start == null || !start.isAfter(DateTime.now()))) {
      throw StateError(
        'This appointment time has passed. '
        'Ask the patient to choose another time.',
      );
    }

    final slotId = booking['slotId'];

    if (slotId is! String || slotId.isEmpty || slotId.contains('/')) {
      throw StateError('The appointment has an invalid slot.');
    }

    final slotRef = firestore
        .collection('doctors')
        .doc(doctorId)
        .collection('slots')
        .doc(slotId);

    final slotSnapshot = await transaction.get(slotRef);
    final slot = slotSnapshot.data();

    if (slot == null ||
        slot['status'] != 'reserved' ||
        slot['appointmentId'] != appointmentId) {
      throw StateError('The reserved slot does not match this appointment.');
    }

    transaction.update(appointmentRef, {
      'status': accept ? 'confirmed' : 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!accept) {
      transaction.update(slotRef, {
        'status': 'available',
        'appointmentId': FieldValue.delete(),
      });
    }
  });
}
