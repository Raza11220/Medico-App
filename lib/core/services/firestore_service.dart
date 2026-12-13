import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef DocumentData = Map<String, dynamic>;
typedef FirestoreRow = QueryDocumentSnapshot<DocumentData>;
FirebaseFirestore get db => FirebaseFirestore.instance;

DocumentReference<DocumentData> get personal =>
    db.collection('users').doc(FirebaseAuth.instance.currentUser!.uid);
FieldValue get serverTimestamp => FieldValue.serverTimestamp();
