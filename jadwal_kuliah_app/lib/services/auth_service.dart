
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String nama;
  final String role;

  const UserProfile({
    required this.nama,
    required this.role,
  });
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  Future<UserProfile> login(
    String email,
    String password,
  ) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    try {
      final uid = credential.user!.uid;

      final document = await _firestore
          .collection('users')
          .doc(uid)
          .get(const GetOptions(source: Source.server));

      final data = document.data();

      if (data == null) {
        throw const FormatException(
          'Data pengguna tidak ditemukan di Firestore.',
        );
      }

      final role = data['role'];
      final nama = data['nama'];

      if (role != 'mahasiswa' && role != 'dosen') {
        throw const FormatException(
          'Role pengguna tidak valid.',
        );
      }

      return UserProfile(
        nama: nama is String ? nama : 'Pengguna',
        role: role as String,
      );
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
