
import 'package:cloud_firestore/cloud_firestore.dart';

class JadwalService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  Future<String?> cekJadwalBentrok({
    required String kelasId,
    required DateTime waktuMulai,
    required DateTime waktuSelesai,
    String? abaikanJadwalId,
  }) async {

    final snapshot = await _firestore
        .collection('jadwal')
        .where('kelasId', isEqualTo: kelasId)
        .get(const GetOptions(source: Source.server));

    for (final doc in snapshot.docs) {

      // Abaikan jadwal yang sedang diedit
      if (doc.id == abaikanJadwalId) {
        continue;
      }

      final data = doc.data();

      final mulaiLama =
          (data['waktuMulai'] as Timestamp).toDate();

      final selesaiLama =
          (data['waktuSelesai'] as Timestamp).toDate();

      final bentrok =
          waktuMulai.isBefore(selesaiLama) &&
          waktuSelesai.isAfter(mulaiLama);

      if (bentrok) {
        return data['mataKuliah'] as String;
      }
    }

    return null;
  }
}
