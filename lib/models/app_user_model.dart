import 'package:cloud_firestore/cloud_firestore.dart';

class AppUserModel {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final String? rollNumber;

  AppUserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.rollNumber,
  });

  factory AppUserModel.fromMap(String uid, Map<String, dynamic> data) {
    return AppUserModel(
      uid: uid,
      name: data['name'] ?? data['displayName'] ?? 'Unknown',
      email: data['email'] ?? '',
      photoUrl: data['photoUrl'] ?? data['photoURL'],
      rollNumber: data['rollNumber'] ?? data['roll'],
    );
  }

  factory AppUserModel.fromDoc(DocumentSnapshot doc) {
    return AppUserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}
