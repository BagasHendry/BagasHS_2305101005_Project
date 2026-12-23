import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/jadwal_service.dart';

class ValidasiPengajuanScreen extends StatefulWidget {
  const ValidasiPengajuanScreen({super.key});

  @override
  State<ValidasiPengajuanScreen> createState() =>
      _ValidasiPengajuanScreenState();
}

class _ValidasiPengajuanScreenState extends State<ValidasiPengajuanScreen> {
  final firestore = FirebaseFirestore.instance;

  final String? uid = FirebaseAuth.instance.currentUser?.uid;

  late final Future<String> _profil;

  final Color warna = const Color(0xFF15803D);

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _profil = _ambilProfil();
  }

  Future<String> _ambilProfil() async {
    if (uid == null) {
      throw StateError('Dosen belum login.');
    }

    final doc = await firestore
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (data == null ||
        data['role'] != 'dosen' ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty) {
      throw StateError('Profil dosen tidak valid.');
    }

    return data['kelasId'] as String;
  }

  String _formatWaktu(Timestamp timestamp) {
    final date = timestamp.toDate().toLocal();

    final jam = date.hour.toString().padLeft(2, '0');
    final menit = date.minute.toString().padLeft(2, '0');

    return '${date.day}/${date.month}/${date.year} '
        '$jam:$menit';
  }

  void _pesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Color _warnaStatus(String status) {
    if (status == 'disetujui') {
      return Colors.green;
    }

    if (status == 'ditolak') {
      return Colors.red;
    }

    return Colors.orange.shade800;
  }

  String _labelStatus(String status) {
    if (status == 'disetujui') {
      return 'Disetujui';
    }

    if (status == 'ditolak') {
      return 'Ditolak';
    }

    return 'Menunggu persetujuan';
  }

  // ==========================================
  // MENYETUJUI PENGAJUAN
  // ==========================================

  Future<void> _setujui(
    String pengajuanId,
    Map<String, dynamic> data,
    String kelasId,
  ) async {
    if (_loading) return;

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Setujui Pengajuan'),
        content: Text(
          'Setujui perubahan jadwal '
          '${data['mataKuliah']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted || _loading) {
      return;
    }

    setState(() => _loading = true);

    try {
      final jadwalId = data['jadwalId'] as String;

      final mulai = (data['waktuMulaiBaru'] as Timestamp).toDate();

      final selesai = (data['waktuSelesaiBaru'] as Timestamp).toDate();

      if (!mulai.isAfter(DateTime.now()) || !selesai.isAfter(mulai)) {
        throw StateError('Usulan waktu sudah tidak valid.');
      }

      // CEK BENTROK JADWAL
      final bentrok = await JadwalService().cekJadwalBentrok(
        kelasId: kelasId,
        waktuMulai: mulai,
        waktuSelesai: selesai,
        abaikanJadwalId: jadwalId,
      );

      if (bentrok != null) {
        if (mounted) {
          _pesan('Jadwal bentrok dengan $bentrok.');
        }
        return;
      }

      final jadwalRef = firestore.collection('jadwal').doc(jadwalId);

      final pengajuanRef = firestore.collection('pengajuan').doc(pengajuanId);

      final riwayatRef = firestore
          .collection('perubahan_jadwal')
          .doc(pengajuanId);

      // TRANSACTION FIRESTORE
      await firestore.runTransaction<void>((transaction) async {
        final pengajuanDoc = await transaction.get(pengajuanRef);

        final jadwalDoc = await transaction.get(jadwalRef);

        final pengajuan = pengajuanDoc.data();
        final jadwal = jadwalDoc.data();

        if (pengajuan == null || pengajuan['status'] != 'menunggu') {
          throw StateError('Pengajuan sudah diproses.');
        }

        if (jadwal == null) {
          throw StateError('Jadwal kuliah sudah tidak tersedia.');
        }

        if (pengajuan['dosenId'] != uid ||
            pengajuan['kelasId'] != kelasId ||
            pengajuan['jadwalId'] != jadwalId ||
            pengajuan['waktuMulaiBaru'] != data['waktuMulaiBaru'] ||
            pengajuan['waktuSelesaiBaru'] != data['waktuSelesaiBaru'] ||
            jadwal['dosenId'] != uid ||
            jadwal['kelasId'] != kelasId ||
            jadwal['mataKuliah'] != pengajuan['mataKuliah']) {
          throw StateError('Data jadwal tidak sesuai.');
        }

        if (!(jadwal['waktuMulai'] as Timestamp).toDate().isAfter(
              DateTime.now(),
            ) ||
            !mulai.isAfter(DateTime.now())) {
          throw StateError('Jadwal sudah melewati waktu mulai.');
        }

        // DATA JADWAL SEBELUMNYA
        final sebelum = <String, dynamic>{
          'mataKuliah': jadwal['mataKuliah'],
          'ruangan': jadwal['ruangan'],
          'waktuMulai': jadwal['waktuMulai'],
          'waktuSelesai': jadwal['waktuSelesai'],
        };

        // DATA JADWAL TERBARU
        final sesudah = <String, dynamic>{
          'mataKuliah': jadwal['mataKuliah'],
          'ruangan': jadwal['ruangan'],
          'waktuMulai': Timestamp.fromDate(mulai),
          'waktuSelesai': Timestamp.fromDate(selesai),
        };

        if (sebelum['waktuMulai'] == sesudah['waktuMulai'] &&
            sebelum['waktuSelesai'] == sesudah['waktuSelesai']) {
          throw StateError('Tidak ada perubahan waktu jadwal.');
        }

        // UPDATE JADWAL
        transaction.update(jadwalRef, {
          'waktuMulai': Timestamp.fromDate(mulai),
          'waktuSelesai': Timestamp.fromDate(selesai),
        });

        // UPDATE STATUS PENGAJUAN
        transaction.update(pengajuanRef, {
          'status': 'disetujui',
          'catatanDosen': 'Pengajuan disetujui.',
        });

        // SIMPAN RIWAYAT PERUBAHAN
        transaction.set(riwayatRef, {
          'jadwalId': jadwalId,
          'kelasId': kelasId,
          'dosenId': uid,
          'sebelum': sebelum,
          'sesudah': sesudah,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      if (mounted) {
        _pesan('Pengajuan berhasil disetujui.');
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        _pesan('Gagal menyetujui: ${e.code}');
      }
    } catch (e) {
      if (mounted) {
        _pesan('Gagal menyetujui: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ==========================================
  // MENOLAK PENGAJUAN
  // ==========================================

  Future<void> _tolak(String pengajuanId) async {
    if (_loading) return;

    String alasan = '';

    final hasil = await showDialog<String>(
      context: context,

      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tolak Pengajuan'),

              content: TextField(
                maxLines: 3,
                maxLength: 1000,
                onChanged: (value) {
                  setDialogState(() {
                    alasan = value.trim();
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Alasan Penolakan',
                  border: OutlineInputBorder(),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),

                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: alasan.isEmpty || alasan.length > 1000
                      ? null
                      : () => Navigator.pop(context, alasan),
                  child: const Text('Tolak'),
                ),
              ],
            );
          },
        );
      },
    );

    if (hasil == null || !mounted || _loading) return;

    setState(() => _loading = true);

    try {
      await firestore.collection('pengajuan').doc(pengajuanId).update({
        'status': 'ditolak',
        'catatanDosen': hasil,
      });

      if (mounted) {
        _pesan('Pengajuan berhasil ditolak.');
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        _pesan('Gagal menolak pengajuan: ${e.code}');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ==========================================
  // TAMPILAN VALIDASI PENGAJUAN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _profil,

      builder: (context, profilSnapshot) {
        if (profilSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Validasi Pengajuan')),
            body: Center(
              child: Text(
                'Gagal membaca profil: '
                '${profilSnapshot.error}',
              ),
            ),
          );
        }

        if (!profilSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final kelasId = profilSnapshot.data!;

        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),

          appBar: AppBar(
            backgroundColor: warna,
            foregroundColor: Colors.white,
            title: const Text('Validasi Pengajuan'),
          ),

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

              if (_loading) const LinearProgressIndicator(),

              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: firestore
                      .collection('pengajuan')
                      .where('kelasId', isEqualTo: kelasId)
                      .where('dosenId', isEqualTo: uid!)
                      .snapshots(),

                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Gagal mengambil pengajuan: '
                          '${snapshot.error}',
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final documents = snapshot.data!.docs.toList();

                    documents.sort((a, b) {
                      final waktuA = a.data()['createdAt'];
                      final waktuB = b.data()['createdAt'];

                      if (waktuA is Timestamp && waktuB is Timestamp) {
                        return waktuB.compareTo(waktuA);
                      }

                      return 0;
                    });

                    if (documents.isEmpty) {
                      return const Center(child: Text('Belum ada pengajuan.'));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),

                      itemCount: documents.length,

                      itemBuilder: (context, index) {
                        final doc = documents[index];
                        final data = doc.data();

                        final status = data['status'] as String? ?? 'menunggu';

                        return Card(
                          color: Colors.white,

                          margin: const EdgeInsets.only(bottom: 12),

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),

                          child: Padding(
                            padding: const EdgeInsets.all(20),

                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                Text(
                                  '${data['mataKuliah']}',

                                  style: TextStyle(
                                    color: warna,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 12),

                                const Text(
                                  'Usulan jadwal baru:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),

                                const SizedBox(height: 6),

                                if (data['waktuMulaiBaru'] is Timestamp)
                                  Text(
                                    'Mulai: ${_formatWaktu(data['waktuMulaiBaru'] as Timestamp)}',
                                  ),

                                if (data['waktuSelesaiBaru'] is Timestamp)
                                  Text(
                                    'Selesai: ${_formatWaktu(data['waktuSelesaiBaru'] as Timestamp)}',
                                  ),

                                const Divider(height: 24),

                                const Text(
                                  'Alasan mahasiswa:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),

                                const SizedBox(height: 6),

                                Text('${data['alasan']}'),

                                const SizedBox(height: 12),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),

                                  decoration: BoxDecoration(
                                    color: _warnaStatus(status).withAlpha(25),

                                    borderRadius: BorderRadius.circular(8),
                                  ),

                                  child: Text(
                                    _labelStatus(status),
                                    style: TextStyle(
                                      color: _warnaStatus(status),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),

                                if (data['catatanDosen'] is String &&
                                    (data['catatanDosen'] as String)
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 12),

                                  Text(
                                    'Catatan dosen: '
                                    '${data['catatanDosen']}',
                                  ),
                                ],

                                // TAMPILKAN TOMBOL
                                // JIKA STATUS MASIH MENUNGGU
                                if (status == 'menunggu') ...[
                                  const Divider(height: 24),

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,

                                    children: [
                                      TextButton.icon(
                                        onPressed: _loading
                                            ? null
                                            : () => _tolak(doc.id),

                                        icon: const Icon(
                                          Icons.close,
                                          color: Colors.red,
                                        ),

                                        label: const Text(
                                          'Tolak',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),

                                      const SizedBox(width: 8),

                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: warna,
                                        ),

                                        onPressed: _loading
                                            ? null
                                            : () => _setujui(
                                                doc.id,
                                                data,
                                                kelasId,
                                              ),

                                        icon: const Icon(Icons.check),

                                        label: const Text('Setujui'),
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
