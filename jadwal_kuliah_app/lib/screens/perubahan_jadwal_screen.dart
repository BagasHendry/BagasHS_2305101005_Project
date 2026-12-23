
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PerubahanJadwalScreen extends StatefulWidget {
  const PerubahanJadwalScreen({super.key});

  @override
  State<PerubahanJadwalScreen> createState() =>
      _PerubahanJadwalScreenState();
}

class _PerubahanJadwalScreenState
    extends State<PerubahanJadwalScreen> {

  late final Future<String> _kelas;

  @override
  void initState() {
    super.initState();
    _kelas = _ambilKelas();
  }

  Future<String> _ambilKelas() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (data == null ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty) {
      throw StateError('Kelas belum tersedia.');
    }

    return data['kelasId'] as String;
  }

  String _formatWaktu(dynamic timestamp) {
    if (timestamp is! Timestamp) {
      return 'Belum tersedia';
    }

    final date = timestamp.toDate().toLocal();

    final jam =
        date.hour.toString().padLeft(2, '0');
    final menit =
        date.minute.toString().padLeft(2, '0');

    return '${date.day}/${date.month}/${date.year} '
        '$jam:$menit';
  }

  Widget _detailJadwal(
    String judul,
    Map<String, dynamic> data,
    Color warna,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: TextStyle(
              color: warna,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text('${data['mataKuliah']}'),

          Text('Ruangan: ${data['ruangan']}'),

          Text(
            'Mulai: ${_formatWaktu(data['waktuMulai'])}',
          ),

          Text(
            'Selesai: ${_formatWaktu(data['waktuSelesai'])}',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const hijau = Color(0xFF15803D);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),

      appBar: AppBar(
        backgroundColor: hijau,
        foregroundColor: Colors.white,
        title: const Text('Perubahan Jadwal'),
      ),

      body: FutureBuilder<String>(
        future: _kelas,
        builder: (context, kelasSnapshot) {

          if (kelasSnapshot.hasError) {
            return const Center(
              child: Text('Gagal membaca kelas pengguna.'),
            );
          }

          if (!kelasSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final kelasId = kelasSnapshot.data!;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Kelas: $kelasId',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(

                  stream: FirebaseFirestore.instance
                      .collection('perubahan_jadwal')
                      .where(
                        'kelasId',
                        isEqualTo: kelasId,
                      )
                      .snapshots(),

                  builder: (context, snapshot) {

                    if (snapshot.hasError) {
                      debugPrint(
                        'ERROR RIWAYAT: ${snapshot.error}',
                      );

                      return const Center(
                        child: Text(
                          'Gagal mengambil riwayat perubahan.',
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final docs =
                        snapshot.data!.docs.toList();

                    docs.sort((a, b) {
                      final waktuA =
                          a.data()['createdAt'] as Timestamp?;

                      final waktuB =
                          b.data()['createdAt'] as Timestamp?;

                      return (waktuB?.millisecondsSinceEpoch ?? 0)
                          .compareTo(
                        waktuA?.millisecondsSinceEpoch ?? 0,
                      );
                    });

                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          'Belum ada perubahan jadwal.',
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {

                        final data = docs[index].data();

                        final sebelum =
                            Map<String, dynamic>.from(
                          data['sebelum'] as Map,
                        );

                        final sesudah =
                            Map<String, dynamic>.from(
                          data['sesudah'] as Map,
                        );

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(
                            bottom: 16,
                          ),

                          child: Padding(
                            padding:
                                const EdgeInsets.all(16),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                Text(
                                  '${sesudah['mataKuliah']}',
                                  style: const TextStyle(
                                    color: hijau,
                                    fontSize: 18,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 14),

                                _detailJadwal(
                                  'Jadwal Sebelumnya',
                                  sebelum,
                                  Colors.red,
                                ),

                                const Center(
                                  child: Padding(
                                    padding:
                                        EdgeInsets.all(8),
                                    child: Icon(
                                      Icons.arrow_downward,
                                    ),
                                  ),
                                ),

                                _detailJadwal(
                                  'Jadwal Terbaru',
                                  sesudah,
                                  hijau,
                                ),

                                const SizedBox(height: 12),

                                Text(
                                  'Diubah: '
                                  '${_formatWaktu(data['createdAt'])}',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
