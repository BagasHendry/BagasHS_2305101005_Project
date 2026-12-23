import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'tambah_tugas_screen.dart';
import '../widgets/status_tugas_mahasiswa.dart';

class TugasScreen extends StatefulWidget {
  const TugasScreen({super.key});

  @override
  State<TugasScreen> createState() => _TugasScreenState();
}

class _TugasScreenState extends State<TugasScreen> {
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

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (data == null ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty ||
        !['mahasiswa', 'dosen'].contains(data['role'])) {
      throw StateError('Profil belum lengkap.');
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

  Future<void> _tambahTugas(String kelasId) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TambahTugasScreen(kelasId: kelasId)),
    );

    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tugas berhasil ditambahkan.')),
      );
    }
  }

  Future<void> _editTugas(String tugasId, Map<String, dynamic> data) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahTugasScreen(
          kelasId: data['kelasId'] as String,
          tugasId: tugasId,
          data: data,
        ),
      ),
    );

    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tugas berhasil diperbarui.')),
      );
    }
  }

  Future<void> _hapusTugas(String tugasId, String judul) async {
    final konfirmasi = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Tugas'),

        content: Text(
          'Apakah kamu yakin ingin menghapus '
          'tugas "$judul"?',
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),

            child: const Text('Batal'),
          ),

          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),

            style: TextButton.styleFrom(foregroundColor: Colors.red),

            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection('tugas')
          .doc(tugasId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Tugas berhasil dihapus.')));
    } catch (e) {
      debugPrint('ERROR HAPUS TUGAS: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal menghapus tugas.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _profil,

      builder: (context, profilSnapshot) {
        if (profilSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tugas')),

            body: const Center(child: Text('Gagal membaca profil pengguna.')),
          );
        }

        if (!profilSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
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

            title: Text(isDosen ? 'Kelola Tugas' : 'Daftar Tugas'),
          ),

          floatingActionButton: isDosen
              ? FloatingActionButton.extended(
                  backgroundColor: warna,
                  foregroundColor: Colors.white,

                  onPressed: () => _tambahTugas(kelasId),

                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Tugas'),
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
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('tugas')
                      .where('kelasId', isEqualTo: kelasId)
                      .snapshots(),

                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      debugPrint('ERROR DAFTAR TUGAS: ${snapshot.error}');

                      return const Center(
                        child: Text('Gagal mengambil daftar tugas.'),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data!.docs
                        .where((doc) => doc.data()['deadline'] is Timestamp)
                        .toList();

                    docs.sort((a, b) {
                      final deadlineA = a.data()['deadline'] as Timestamp;

                      final deadlineB = b.data()['deadline'] as Timestamp;

                      return deadlineA.compareTo(deadlineB);
                    });

                    if (docs.isEmpty) {
                      return const Center(child: Text('Belum ada tugas.'));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),

                      itemCount: docs.length,

                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data();

                        final bolehMengelola =
                            isDosen &&
                            data['dosenId'] ==
                                FirebaseAuth.instance.currentUser?.uid;

                        final deadline = data['deadline'] as Timestamp;

                        final terlambat = deadline.toDate().isBefore(
                          DateTime.now(),
                        );

                        return Card(
                          color: Colors.white,

                          margin: const EdgeInsets.only(bottom: 14),

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),

                          child: Padding(
                            padding: const EdgeInsets.all(18),

                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                Text(
                                  '${data['judul']}',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: warna,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                Text(
                                  '${data['mataKuliah']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                const SizedBox(height: 12),

                                Text('${data['deskripsi']}'),

                                const Divider(height: 28),

                                Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time,
                                      color: Colors.red,
                                      size: 18,
                                    ),

                                    const SizedBox(width: 8),

                                    Expanded(
                                      child: Text(
                                        'Deadline: '
                                        '${_formatWaktu(deadline)}',

                                        style: const TextStyle(
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 10),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),

                                  decoration: BoxDecoration(
                                    color: terlambat
                                        ? Colors.red.shade50
                                        : Colors.green.shade50,

                                    borderRadius: BorderRadius.circular(8),
                                  ),

                                  child: Text(
                                    terlambat
                                        ? 'Deadline berakhir'
                                        : 'Tugas aktif',

                                    style: TextStyle(
                                      color: terlambat
                                          ? Colors.red
                                          : Colors.green,

                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                  // STATUS PENGERJAAN KHUSUS MAHASISWA
                                  if (!isDosen &&
                                      FirebaseAuth.instance.currentUser != null)
                                    StatusTugasMahasiswa(
                                      key: ValueKey(doc.id),
                                      tugasId: doc.id,
                                      mahasiswaId:
                                          FirebaseAuth.instance.currentUser!.uid,
                                    ),

                                  // TOMBOL KHUSUS DOSEN PEMILIK TUGAS
                                  if (bolehMengelola) ...[
                                    const SizedBox(height: 10),
                                    const Divider(),

                                    // Kode tombol Edit dan Hapus tetap di sini.
                                  const SizedBox(height: 10),
                                  const Divider(),

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () =>
                                            _editTugas(doc.id, data),

                                        icon: const Icon(Icons.edit),
                                        label: const Text('Edit'),

                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFF15803D,
                                          ),
                                        ),
                                      ),

                                      TextButton.icon(
                                        onPressed: () => _hapusTugas(
                                          doc.id,
                                          data['judul'] as String,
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
