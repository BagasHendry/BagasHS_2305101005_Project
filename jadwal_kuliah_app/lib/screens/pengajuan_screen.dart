
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const Color warnaBiru = Color(0xFF2563EB);

String formatWaktu(DateTime waktu) {
  final date = waktu.toLocal();

  final jam = date.hour.toString().padLeft(2, '0');
  final menit = date.minute.toString().padLeft(2, '0');

  return '${date.day}/${date.month}/${date.year} '
      '$jam:$menit';
}

class PengajuanScreen extends StatefulWidget {
  const PengajuanScreen({super.key});

  @override
  State<PengajuanScreen> createState() =>
      _PengajuanScreenState();
}

class _PengajuanScreenState extends State<PengajuanScreen> {
  late final Future<String> _profil;

  final String? uid =
      FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _profil = _ambilProfil();
  }

  Future<String> _ambilProfil() async {
    if (uid == null) {
      throw StateError('Pengguna belum login.');
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (data == null ||
        data['role'] != 'mahasiswa' ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty) {
      throw StateError('Profil mahasiswa tidak valid.');
    }

    return data['kelasId'] as String;
  }

  Future<void> _tambahPengajuan(String kelasId) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahPengajuanScreen(
          kelasId: kelasId,
          mahasiswaId: uid!,
        ),
      ),
    );

    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengajuan berhasil dikirim.'),
        ),
      );
    }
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _profil,
      builder: (context, profilSnapshot) {
        if (profilSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Pengajuan'),
            ),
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
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final kelasId = profilSnapshot.data!;

        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),

          appBar: AppBar(
            backgroundColor: warnaBiru,
            foregroundColor: Colors.white,
            title: const Text('Pengajuan'),
          ),

          floatingActionButton:
              FloatingActionButton.extended(
            backgroundColor: warnaBiru,
            foregroundColor: Colors.white,
            onPressed: () => _tambahPengajuan(kelasId),
            icon: const Icon(Icons.add),
            label: const Text('Ajukan Perubahan'),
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

              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('pengajuan')
                      .where(
                        'kelasId',
                        isEqualTo: kelasId,
                      )
                      .where(
                        'mahasiswaId',
                        isEqualTo: uid!,
                      )
                      .snapshots(),

                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Gagal membaca pengajuan: '
                          '${snapshot.error}',
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final documents =
                        snapshot.data!.docs.toList();

                    documents.sort((a, b) {
                      final waktuA = a.data()['createdAt'];
                      final waktuB = b.data()['createdAt'];

                      if (waktuA is Timestamp &&
                          waktuB is Timestamp) {
                        return waktuB.compareTo(waktuA);
                      }

                      return 0;
                    });

                    if (documents.isEmpty) {
                      return const Center(
                        child: Text('Belum ada pengajuan.'),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        16, 0, 16, 90,
                      ),

                      itemCount: documents.length,

                      itemBuilder: (context, index) {
                        final data = documents[index].data();

                        final status =
                            data['status'] as String? ??
                                'menunggu';

                        final mulai = data['waktuMulaiBaru'];
                        final selesai =
                            data['waktuSelesaiBaru'];

                        final warna = _warnaStatus(status);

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
                                  style: const TextStyle(
                                    color: warnaBiru,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 12),

                                const Text(
                                  'Usulan jadwal baru:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                if (mulai is Timestamp)
                                  Text(
                                    'Mulai: '
                                    '${formatWaktu(mulai.toDate())}',
                                  ),

                                if (selesai is Timestamp)
                                  Text(
                                    'Selesai: '
                                    '${formatWaktu(selesai.toDate())}',
                                  ),

                                const Divider(height: 24),

                                const Text(
                                  'Alasan:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                Text('${data['alasan']}'),

                                if (data['catatanDosen'] is String &&
                                    (data['catatanDosen'] as String)
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Catatan dosen: '
                                    '${data['catatanDosen']}',
                                  ),
                                ],

                                const SizedBox(height: 12),

                                Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),

                                  decoration: BoxDecoration(
                                    color: warna.withAlpha(25),
                                    borderRadius:
                                        BorderRadius.circular(8),
                                  ),

                                  child: Text(
                                    _labelStatus(status),
                                    style: TextStyle(
                                      color: warna,
                                      fontWeight: FontWeight.bold,
                                    ),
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
          ),
        );
      },
    );
  }
}

// ==========================================
// HALAMAN TAMBAH PENGAJUAN
// ==========================================

class TambahPengajuanScreen extends StatefulWidget {
  final String kelasId;
  final String mahasiswaId;

  const TambahPengajuanScreen({
    super.key,
    required this.kelasId,
    required this.mahasiswaId,
  });

  @override
  State<TambahPengajuanScreen> createState() =>
      _TambahPengajuanScreenState();
}

class _TambahPengajuanScreenState
    extends State<TambahPengajuanScreen> {

  final _formKey = GlobalKey<FormState>();

  final _alasanController = TextEditingController();

  late final Future<
      List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      _jadwal;

  QueryDocumentSnapshot<Map<String, dynamic>>?
      _jadwalTerpilih;

  DateTime? _waktuMulai;
  DateTime? _waktuSelesai;

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _jadwal = _ambilJadwal();
  }

  @override
  void dispose() {
    _alasanController.dispose();
    super.dispose();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      _ambilJadwal() async {

    final snapshot = await FirebaseFirestore.instance
        .collection('jadwal')
        .where(
          'kelasId',
          isEqualTo: widget.kelasId,
        )
        .get(const GetOptions(source: Source.server));

    final sekarang = DateTime.now();

    return snapshot.docs.where((doc) {
      final data = doc.data();
      final mulai = data['waktuMulai'];

      return mulai is Timestamp &&
          mulai.toDate().isAfter(sekarang) &&
          data['waktuSelesai'] is Timestamp &&
          data['dosenId'] is String &&
          data['mataKuliah'] is String;
    }).toList();
  }

  void _pesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
      ),
    );
  }

  // MEMILIH TANGGAL DAN JAM
  Future<void> _pilihWaktu(bool mulai) async {
    final sekarang = DateTime.now();

    final tanggal = await showDatePicker(
      context: context,
      initialDate: sekarang,
      firstDate: DateTime(
        sekarang.year,
        sekarang.month,
        sekarang.day,
      ),
      lastDate: DateTime(sekarang.year + 5),
    );

    if (tanggal == null || !mounted) return;

    final jam = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );

    if (jam == null || !mounted) return;

    final hasil = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      jam.hour,
      jam.minute,
    );

    setState(() {
      if (mulai) {
        _waktuMulai = hasil;
      } else {
        _waktuSelesai = hasil;
      }
    });
  }

  // MENYIMPAN PENGAJUAN KE FIRESTORE
  Future<void> _simpanPengajuan() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    final jadwal = _jadwalTerpilih;
    final mulai = _waktuMulai;
    final selesai = _waktuSelesai;

    if (jadwal == null) {
      _pesan('Pilih jadwal kuliah terlebih dahulu.');
      return;
    }

    if (mulai == null || selesai == null) {
      _pesan('Lengkapi waktu mulai dan selesai.');
      return;
    }

    if (!mulai.isAfter(DateTime.now())) {
      _pesan('Waktu mulai harus di masa depan.');
      return;
    }

    if (!selesai.isAfter(mulai)) {
      _pesan('Waktu selesai harus setelah waktu mulai.');
      return;
    }

    final dataJadwal = jadwal.data();

    final mulaiLama =
        (dataJadwal['waktuMulai'] as Timestamp).toDate();

    final selesaiLama =
        (dataJadwal['waktuSelesai'] as Timestamp).toDate();

    if (mulai.isAtSameMomentAs(mulaiLama) &&
        selesai.isAtSameMomentAs(selesaiLama)) {
      _pesan('Usulan harus berbeda dari jadwal sebelumnya.');
      return;
    }

    if (FirebaseAuth.instance.currentUser?.uid !=
        widget.mahasiswaId) {
      _pesan('Sesi berubah. Silakan login kembali.');
      return;
    }

    final alasan = _alasanController.text.trim();

    if (alasan.length > 1000) {
      _pesan('Alasan maksimal 1000 karakter.');
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('pengajuan')
          .add({
        'jadwalId': jadwal.id,
        'mahasiswaId': widget.mahasiswaId,
        'dosenId': dataJadwal['dosenId'],
        'kelasId': widget.kelasId,
        'mataKuliah': dataJadwal['mataKuliah'],

        'waktuMulaiBaru':
            Timestamp.fromDate(mulai),

        'waktuSelesaiBaru':
            Timestamp.fromDate(selesai),

        'alasan': alasan,

        'status': 'menunggu',

        'catatanDosen': '',

        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context, true);
      }

    } on FirebaseException catch (e) {
      if (mounted) {
        _pesan('Gagal mengirim pengajuan: ${e.code}');
      }

    } catch (e) {
      if (mounted) {
        _pesan('Terjadi kesalahan: $e');
      }

    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),

      appBar: AppBar(
        backgroundColor: warnaBiru,
        foregroundColor: Colors.white,
        title: const Text('Tambah Pengajuan'),
      ),

      body: FutureBuilder<
          List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
        future: _jadwal,

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Gagal mengambil jadwal: '
                '${snapshot.error}',
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data!;

          if (documents.isEmpty) {
            return const Center(
              child: Text(
                'Tidak ada jadwal kuliah mendatang.',
              ),
            );
          }

          return Form(
            key: _formKey,

            child: ListView(
              padding: const EdgeInsets.all(20),

              children: [
                Text(
                  'Kelas: ${widget.kelasId}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                // PILIH JADWAL
                const Text(
                  'Pilih Jadwal Kuliah',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                DropdownButton<String>(
                  value: _jadwalTerpilih?.id,
                  isExpanded: true,

                  hint: const Text('Pilih mata kuliah'),

                  items: documents.map((doc) {
                    final data = doc.data();
                    final waktu =
                        (data['waktuMulai'] as Timestamp)
                            .toDate();

                    return DropdownMenuItem<String>(
                      value: doc.id,
                      child: Text(
                        '${data['mataKuliah']} - '
                        '${formatWaktu(waktu)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),

                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value == null) return;

                          setState(() {
                            _jadwalTerpilih =
                                documents.firstWhere(
                              (doc) => doc.id == value,
                            );

                            _waktuMulai = null;
                            _waktuSelesai = null;
                          });
                        },
                ),

                const SizedBox(height: 16),

                // INFORMASI JADWAL SEBELUMNYA
                if (_jadwalTerpilih != null)
                  Card(
                    color: Colors.white,

                    child: Padding(
                      padding: const EdgeInsets.all(16),

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'Jadwal Sebelumnya',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: warnaBiru,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'Mulai: ${formatWaktu(
                              (_jadwalTerpilih!
                                          .data()['waktuMulai']
                                      as Timestamp)
                                  .toDate(),
                            )}',
                          ),

                          Text(
                            'Selesai: ${formatWaktu(
                              (_jadwalTerpilih!
                                          .data()['waktuSelesai']
                                      as Timestamp)
                                  .toDate(),
                            )}',
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 12),

                // WAKTU MULAI BARU
                Card(
                  child: ListTile(
                    leading:
                        const Icon(Icons.access_time),

                    title: const Text('Waktu Mulai Baru'),

                    subtitle: Text(
                      _waktuMulai == null
                          ? 'Pilih tanggal dan jam'
                          : formatWaktu(_waktuMulai!),
                    ),

                    trailing: const Icon(Icons.edit),

                    onTap: _loading
                        ? null
                        : () => _pilihWaktu(true),
                  ),
                ),

                // WAKTU SELESAI BARU
                Card(
                  child: ListTile(
                    leading:
                        const Icon(Icons.access_time),

                    title:
                        const Text('Waktu Selesai Baru'),

                    subtitle: Text(
                      _waktuSelesai == null
                          ? 'Pilih tanggal dan jam'
                          : formatWaktu(_waktuSelesai!),
                    ),

                    trailing: const Icon(Icons.edit),

                    onTap: _loading
                        ? null
                        : () => _pilihWaktu(false),
                  ),
                ),

                const SizedBox(height: 20),

                // ALASAN PENGAJUAN
                TextFormField(
                  controller: _alasanController,
                  enabled: !_loading,
                  maxLines: 4,
                  maxLength: 1000,

                  decoration: const InputDecoration(
                    labelText: 'Alasan Pengajuan',
                    hintText:
                        'Tuliskan alasan perubahan jadwal',
                    border: OutlineInputBorder(),
                  ),

                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty) {
                      return 'Alasan wajib diisi.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                const Text(
                  'Jadwal asli tetap berlaku sampai '
                  'pengajuan disetujui dosen.',
                ),

                const SizedBox(height: 20),

                // TOMBOL SIMPAN
                SizedBox(
                  width: double.infinity,
                  height: 50,

                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: warnaBiru,
                    ),

                    onPressed: _loading
                        ? null
                        : _simpanPengajuan,

                    child: _loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Kirim Pengajuan'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}