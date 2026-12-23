
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'edit_jadwal_screen.dart';

import 'tambah_jadwal_screen.dart';

class JadwalScreen extends StatefulWidget {
  const JadwalScreen({super.key});

  @override
  State<JadwalScreen> createState() =>
      _JadwalScreenState();
}

class _JadwalScreenState extends State<JadwalScreen> {
  late final Future<Map<String, dynamic>> _profil;

  @override
  void initState() {
    super.initState();
    _profil = _ambilProfil();
  }

  Future<Map<String, dynamic>> _ambilProfil() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    final document = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));

    final data = document.data();

    if (data == null ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty ||
        !['mahasiswa', 'dosen'].contains(data['role'])) {
      throw StateError(
        'Role atau kelas pengguna belum tersedia.',
      );
    }

    return data;
  }

  String _formatWaktu(Timestamp timestamp) {
    final date = timestamp.toDate().toLocal();

    final jam = date.hour.toString().padLeft(2, '0');
    final menit = date.minute.toString().padLeft(2, '0');

    return '${date.day}/${date.month}/${date.year} '
        '$jam:$menit';
  }


  // FUNGSI TAMBAH JADWAL
  Future<void> _tambahJadwal(String kelasId) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TambahJadwalScreen(kelasId: kelasId),
      ),
    );

    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal berhasil disimpan.'),
        ),
      );
    }
  }

  // FUNGSI EDIT JADWAL
  Future<void> _editJadwal(
    String jadwalId,
    Map<String, dynamic> data,
  ) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditJadwalScreen(
          jadwalId: jadwalId,
          data: data,
        ),
      ),
    );

    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal berhasil diperbarui.'),
        ),
      );
    }
  }

  // FUNGSI HAPUS JADWAL
  Future<void> _hapusJadwal(
    String jadwalId,
    String mataKuliah,
  ) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Jadwal'),
        content: Text(
          'Apakah kamu yakin ingin menghapus '
          'jadwal $mataKuliah?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection('jadwal')
          .doc(jadwalId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal berhasil dihapus.'),
        ),
      );
    } catch (e) {
      debugPrint('ERROR HAPUS JADWAL: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus jadwal.'),
        ),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _profil,
      builder: (context, profilSnapshot) {
        if (profilSnapshot.hasError) {
            debugPrint(
              'ERROR PROFIL: ${profilSnapshot.error}',
            );

            return Scaffold(
            appBar: AppBar(title: const Text('Jadwal')),
            body: const Center(
              child: Text(
                'Gagal membaca profil. Periksa role, '
                'kelasId dan koneksi.',
              ),
            ),
          );
        }

        if (!profilSnapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final profil = profilSnapshot.data!;
        final kelasId = profil['kelasId'] as String;
        final isDosen = profil['role'] == 'dosen';

        final warna = isDosen
            ? const Color(0xFF15803D)
            : const Color(0xFF2563EB);

        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),
          appBar: AppBar(
            backgroundColor: warna,
            foregroundColor: Colors.white,
            title: Text(
              isDosen ? 'Kelola Jadwal' : 'Jadwal Kuliah',
            ),
          ),
          floatingActionButton: isDosen
              ? FloatingActionButton.extended(
                  backgroundColor: warna,
                  foregroundColor: Colors.white,
                  onPressed: () => _tambahJadwal(kelasId),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Jadwal'),
                )
              : null,
          body: Column(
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
                      .collection('jadwal')
                      .where(
                        'kelasId',
                        isEqualTo: kelasId,
                      )
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'Gagal mengambil jadwal. '
                          'Periksa akses Firestore.',
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final documents = snapshot.data!.docs
                        .where((doc) =>
                            doc.data()['waktuMulai']
                                is Timestamp &&
                            doc.data()['waktuSelesai']
                                is Timestamp)
                        .toList();

                    documents.sort((a, b) {
                      final mulaiA =
                          a.data()['waktuMulai'] as Timestamp;
                      final mulaiB =
                          b.data()['waktuMulai'] as Timestamp;

                      return mulaiA.compareTo(mulaiB);
                    });

                    if (documents.isEmpty) {
                      return const Center(
                        child: Text('Belum ada jadwal kuliah.'),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        16, 0, 16, 90,
                      ),
                      itemCount: documents.length,
                      itemBuilder: (context, index) {
                        final doc = documents[index];
                        final data = doc.data();

                        final bolehMengelola = isDosen &&
                            data['dosenId'] ==
                                FirebaseAuth.instance.currentUser?.uid;

                        final mulai =
                            data['waktuMulai'] as Timestamp;
                        final selesai =
                            data['waktuSelesai'] as Timestamp;

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(
                            bottom: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${data['mataKuliah']}',
                                  style: TextStyle(
                                    color: warna,
                                    fontSize: 18,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text('Ruangan: ${data['ruangan']}'),
                                const SizedBox(height: 6),
                                
                                Text(
                                  'Mulai: ${_formatWaktu(mulai)}',
                                ),

                                Text(
                                  'Selesai: ${_formatWaktu(selesai)}',
                                ),

                                if (bolehMengelola) ...[
                                  const SizedBox(height: 10),
                                  const Divider(),

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () =>
                                            _editJadwal(doc.id, data),
                                        icon: const Icon(Icons.edit),
                                        label: const Text('Edit'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(0xFF15803D),
                                        ),
                                      ),

                                      TextButton.icon(
                                        onPressed: () => _hapusJadwal(
                                          doc.id,
                                          data['mataKuliah'] as String,
                                        ),
                                        icon: const Icon(Icons.delete),
                                        label: const Text('Hapus'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],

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
          ),
        );
      },
    );
  }
}
