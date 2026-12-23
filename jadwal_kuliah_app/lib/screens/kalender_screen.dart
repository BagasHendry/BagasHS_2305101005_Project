import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class KalenderScreen extends StatefulWidget {
  const KalenderScreen({super.key});

  @override
  State<KalenderScreen> createState() => _KalenderScreenState();
}

class _KalenderScreenState extends State<KalenderScreen> {
  final Color warnaBiru = const Color(0xFF2563EB);

  final Color warnaMerah = const Color(0xFFDC2626);

  late final Future<String> _profil;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _jadwalStream;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _tugasStream;

  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);

  DateTime _tanggalTerpilih = DateTime.now();

  final List<String> _namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final List<String> _namaHari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  @override
  void initState() {
    super.initState();
    _profil = _ambilProfil();
  }

  // ==========================================
  // MENGAMBIL PROFIL DAN KELAS MAHASISWA
  // ==========================================

  Future<String> _ambilProfil() async {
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
        data['role'] != 'mahasiswa' ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty) {
      throw StateError('Profil mahasiswa tidak valid.');
    }

    final kelasId = data['kelasId'] as String;

    _jadwalStream = FirebaseFirestore.instance
        .collection('jadwal')
        .where('kelasId', isEqualTo: kelasId)
        .snapshots();

    _tugasStream = FirebaseFirestore.instance
        .collection('tugas')
        .where('kelasId', isEqualTo: kelasId)
        .snapshots();

    return kelasId;
  }

  // ==========================================
  // FUNGSI TANGGAL DAN WAKTU
  // ==========================================

  bool _tanggalSama(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatJam(DateTime waktu) {
    final date = waktu.toLocal();

    final jam = date.hour.toString().padLeft(2, '0');

    final menit = date.minute.toString().padLeft(2, '0');

    return '$jam:$menit';
  }

  String _formatTanggal(DateTime tanggal) {
    return '${_namaHari[tanggal.weekday - 1]}, '
        '${tanggal.day} '
        '${_namaBulan[tanggal.month - 1]} '
        '${tanggal.year}';
  }

  void _ubahBulan(int jumlah) {
    setState(() {
      _bulan = DateTime(_bulan.year, _bulan.month + jumlah);

      _tanggalTerpilih = _bulan;
    });
  }

  void _kembaliHariIni() {
    final sekarang = DateTime.now();

    setState(() {
      _bulan = DateTime(sekarang.year, sekarang.month);

      _tanggalTerpilih = sekarang;
    });
  }

  // ==========================================
  // FILTER JADWAL BERDASARKAN TANGGAL
  // ==========================================

  List<Map<String, dynamic>> _jadwalPadaTanggal(
    List<Map<String, dynamic>> jadwal,
    DateTime tanggal,
  ) {
    final awalHari = DateTime(tanggal.year, tanggal.month, tanggal.day);

    final akhirHari = DateTime(tanggal.year, tanggal.month, tanggal.day + 1);

    final hasil = jadwal.where((data) {
      final mulai = data['waktuMulai'];
      final selesai = data['waktuSelesai'];

      if (mulai is! Timestamp || selesai is! Timestamp) {
        return false;
      }

      return mulai.toDate().isBefore(akhirHari) &&
          selesai.toDate().isAfter(awalHari);
    }).toList();

    hasil.sort((a, b) {
      return (a['waktuMulai'] as Timestamp).compareTo(
        b['waktuMulai'] as Timestamp,
      );
    });

    return hasil;
  }

  // ==========================================
  // FILTER DEADLINE TUGAS BERDASARKAN TANGGAL
  // ==========================================

  List<Map<String, dynamic>> _tugasPadaTanggal(
    List<Map<String, dynamic>> tugas,
    DateTime tanggal,
  ) {
    final hasil = tugas.where((data) {
      final deadline = data['deadline'];

      if (deadline is! Timestamp) {
        return false;
      }

      return _tanggalSama(deadline.toDate().toLocal(), tanggal);
    }).toList();

    hasil.sort((a, b) {
      return (a['deadline'] as Timestamp).compareTo(b['deadline'] as Timestamp);
    });

    return hasil;
  }

  // ==========================================
  // MEMBUAT TAMPILAN KALENDER
  // ==========================================

  Widget _buatKalender(
    List<Map<String, dynamic>> jadwal,
    List<Map<String, dynamic>> tugas,
  ) {
    final hariPertama = DateTime(_bulan.year, _bulan.month, 1);

    final jumlahHari = DateTime(_bulan.year, _bulan.month + 1, 0).day;

    final offset = hariPertama.weekday - 1;

    final jumlahKotak = ((offset + jumlahHari + 6) ~/ 7) * 7;

    return Card(
      color: Colors.white,

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: Padding(
        padding: const EdgeInsets.all(12),

        child: Column(
          children: [
            // NAVIGASI BULAN
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                IconButton(
                  onPressed: () => _ubahBulan(-1),
                  icon: const Icon(Icons.chevron_left),
                ),

                Expanded(
                  child: Text(
                    '${_namaBulan[_bulan.month - 1]} '
                    '${_bulan.year}',

                    textAlign: TextAlign.center,

                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                IconButton(
                  onPressed: () => _ubahBulan(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // NAMA HARI
            const Row(
              children: [
                Expanded(child: Center(child: Text('Sen'))),
                Expanded(child: Center(child: Text('Sel'))),
                Expanded(child: Center(child: Text('Rab'))),
                Expanded(child: Center(child: Text('Kam'))),
                Expanded(child: Center(child: Text('Jum'))),
                Expanded(child: Center(child: Text('Sab'))),
                Expanded(child: Center(child: Text('Min'))),
              ],
            ),

            const SizedBox(height: 12),

            // ANGKA TANGGAL
            GridView.builder(
              shrinkWrap: true,

              physics: const NeverScrollableScrollPhysics(),

              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),

              itemCount: jumlahKotak,

              itemBuilder: (context, index) {
                final angka = index - offset + 1;

                if (angka < 1 || angka > jumlahHari) {
                  return const SizedBox();
                }

                final tanggal = DateTime(_bulan.year, _bulan.month, angka);

                final dipilih = _tanggalSama(tanggal, _tanggalTerpilih);

                final hariIni = _tanggalSama(tanggal, DateTime.now());

                final adaJadwal = _jadwalPadaTanggal(
                  jadwal,
                  tanggal,
                ).isNotEmpty;

                final adaTugas = _tugasPadaTanggal(tugas, tanggal).isNotEmpty;

                return Material(
                  color: dipilih
                      ? warnaBiru
                      : hariIni
                      ? warnaBiru.withAlpha(25)
                      : Colors.transparent,

                  borderRadius: BorderRadius.circular(10),

                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),

                    onTap: () {
                      setState(() {
                        _tanggalTerpilih = tanggal;
                      });
                    },

                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        Text(
                          '$angka',

                          style: TextStyle(
                            color: dipilih
                                ? Colors.white
                                : hariIni
                                ? warnaBiru
                                : Colors.black87,

                            fontWeight: dipilih || hariIni
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,

                          children: [
                            if (adaJadwal)
                              _titik(dipilih ? Colors.white : warnaBiru),

                            if (adaJadwal && adaTugas) const SizedBox(width: 3),

                            if (adaTugas)
                              _titik(
                                dipilih ? const Color(0xFFFCA5A5) : warnaMerah,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const Divider(height: 24),

            // KETERANGAN WARNA
            Wrap(
              spacing: 16,
              runSpacing: 8,

              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _titik(warnaBiru),
                    const SizedBox(width: 6),
                    const Text('Jadwal kuliah'),
                  ],
                ),

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _titik(warnaMerah),
                    const SizedBox(width: 6),
                    const Text('Deadline tugas'),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _titik(Color warna) {
    return Container(
      width: 6,
      height: 6,

      decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
    );
  }

  // ==========================================
  // CARD JADWAL KULIAH
  // ==========================================

  Widget _cardJadwal(Map<String, dynamic> data) {
    final mulai = (data['waktuMulai'] as Timestamp).toDate().toLocal();

    final selesai = (data['waktuSelesai'] as Timestamp).toDate().toLocal();

    final waktu = _tanggalSama(mulai, selesai)
        ? '${_formatJam(mulai)} - ${_formatJam(selesai)}'
        : '${_formatTanggal(mulai)} ${_formatJam(mulai)}'
              '\nSampai ${_formatTanggal(selesai)} '
              '${_formatJam(selesai)}';

    return Card(
      color: Colors.white,

      margin: const EdgeInsets.only(bottom: 12),

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              padding: const EdgeInsets.all(12),

              decoration: BoxDecoration(
                color: warnaBiru.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),

              child: Icon(Icons.calendar_month, color: warnaBiru),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    '${data['mataKuliah']}',

                    style: TextStyle(
                      color: warnaBiru,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text('Waktu: $waktu'),

                  const SizedBox(height: 4),

                  Text('Ruangan: ${data['ruangan']}'),

                  const SizedBox(height: 10),

                  const Text('Jadwal Kuliah'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // CARD DEADLINE TUGAS
  // ==========================================

  Widget _cardTugas(Map<String, dynamic> data) {
    final deadline = (data['deadline'] as Timestamp).toDate().toLocal();

    return Card(
      color: Colors.white,

      margin: const EdgeInsets.only(bottom: 12),

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              padding: const EdgeInsets.all(12),

              decoration: BoxDecoration(
                color: warnaMerah.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),

              child: Icon(Icons.assignment, color: warnaMerah),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    '${data['judul']}',

                    style: TextStyle(
                      color: warnaMerah,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text('${data['mataKuliah']}'),

                  const SizedBox(height: 4),

                  Text(
                    'Deadline: ${_formatJam(deadline)}',

                    style: TextStyle(color: warnaMerah),
                  ),

                  const SizedBox(height: 6),

                  Text('${data['deskripsi']}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAMPILAN UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),

      appBar: AppBar(
        backgroundColor: warnaBiru,
        foregroundColor: Colors.white,

        title: const Text('Kalender Akademik'),

        actions: [
          IconButton(
            onPressed: _kembaliHariIni,
            icon: const Icon(Icons.today),
            tooltip: 'Hari ini',
          ),
        ],
      ),

      body: FutureBuilder<String>(
        future: _profil,

        builder: (context, profilSnapshot) {
          if (profilSnapshot.hasError) {
            return Center(
              child: Text(
                'Gagal membaca profil: '
                '${profilSnapshot.error}',
              ),
            );
          }

          if (!profilSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final kelasId = profilSnapshot.data!;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _jadwalStream,

            builder: (context, jadwalSnapshot) {
              if (jadwalSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Gagal mengambil jadwal: '
                    '${jadwalSnapshot.error}',
                  ),
                );
              }

              if (!jadwalSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _tugasStream,

                builder: (context, tugasSnapshot) {
                  if (tugasSnapshot.hasError) {
                    return Center(
                      child: Text(
                        'Gagal mengambil tugas: '
                        '${tugasSnapshot.error}',
                      ),
                    );
                  }

                  if (!tugasSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final jadwal = jadwalSnapshot.data!.docs
                      .map((doc) => doc.data())
                      .toList();

                  final tugas = tugasSnapshot.data!.docs
                      .map((doc) => doc.data())
                      .toList();

                  final jadwalTerpilih = _jadwalPadaTanggal(
                    jadwal,
                    _tanggalTerpilih,
                  );

                  final tugasTerpilih = _tugasPadaTanggal(
                    tugas,
                    _tanggalTerpilih,
                  );

                  return ListView(
                    padding: const EdgeInsets.all(16),

                    children: [
                      Text(
                        'Kelas: $kelasId',

                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),

                      _buatKalender(jadwal, tugas),

                      const SizedBox(height: 20),

                      Text(
                        _formatTanggal(_tanggalTerpilih),

                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),

                      if (jadwalTerpilih.isEmpty && tugasTerpilih.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),

                          child: Center(
                            child: Text(
                              'Tidak ada kegiatan pada '
                              'tanggal ini.',
                            ),
                          ),
                        ),

                      ...jadwalTerpilih.map((data) => _cardJadwal(data)),

                      ...tugasTerpilih.map((data) => _cardTugas(data)),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
