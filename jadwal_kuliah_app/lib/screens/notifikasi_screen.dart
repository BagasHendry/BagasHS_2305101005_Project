import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// MODEL DATA NOTIFIKASI
class _Notifikasi {
  final String id;
  final String judul;
  final String pesan;
  final String keterangan;
  final DateTime waktu;
  final IconData icon;
  final Color warna;

  const _Notifikasi({
    required this.id,
    required this.judul,
    required this.pesan,
    required this.keterangan,
    required this.waktu,
    required this.icon,
    required this.warna,
  });
}

typedef _Snapshot = QuerySnapshot<Map<String, dynamic>>;

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  final firestore = FirebaseFirestore.instance;

  final String? uid = FirebaseAuth.instance.currentUser?.uid;

  final Color biru = const Color(0xFF2563EB);
  final Color hijau = const Color(0xFF15803D);
  final Color merah = const Color(0xFFDC2626);

  bool _isDosen = false;

  bool _hanyaBelumDibaca = false;

  late final Future<String> _profil;

  late final List<Stream<_Snapshot>> _streams;

  Timer? _timer;

  final Set<String> _sedangMenyimpan = {};

  Color get warnaUtama => _isDosen ? hijau : biru;

  @override
  void initState() {
    super.initState();

    _profil = _ambilProfil();

    // Memperbarui pemeriksaan deadline setiap menit
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ==========================================
  // MENGAMBIL PROFIL
  // ==========================================

  Future<String> _ambilProfil() async {
    if (uid == null) {
      throw StateError('Pengguna belum login.');
    }

    final doc = await firestore
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (data == null ||
        !['mahasiswa', 'dosen'].contains(data['role']) ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty) {
      throw StateError('Profil pengguna tidak valid.');
    }

    final kelasId = data['kelasId'] as String;

    _isDosen = data['role'] == 'dosen';

    // SUMBER DATA NOTIFIKASI
    _streams = [
      // DATA PENGAJUAN
      firestore
          .collection('pengajuan')
          .where('kelasId', isEqualTo: kelasId)
          .where(_isDosen ? 'dosenId' : 'mahasiswaId', isEqualTo: uid!)
          .snapshots(),

      // STATUS SUDAH DIBACA
      firestore
          .collection('users')
          .doc(uid!)
          .collection('notifikasi_dibaca')
          .snapshots(),

      // DATA KHUSUS MAHASISWA
      if (!_isDosen) ...[
        firestore
            .collection('tugas')
            .where('kelasId', isEqualTo: kelasId)
            .snapshots(),

        firestore
            .collection('perubahan_jadwal')
            .where('kelasId', isEqualTo: kelasId)
            .snapshots(),
      ],
    ];

    return kelasId;
  }

  // ==========================================
  // FORMAT TANGGAL DAN WAKTU
  // ==========================================

  String _formatWaktu(DateTime waktu) {
    final date = waktu.toLocal();

    final jam = date.hour.toString().padLeft(2, '0');

    final menit = date.minute.toString().padLeft(2, '0');

    return '${date.day}/${date.month}/${date.year} '
        '$jam:$menit';
  }

  // ==========================================
  // MENANDAI NOTIFIKASI SUDAH DIBACA
  // ==========================================

  Future<void> _tandaiDibaca(String id) async {
    if (uid == null || _sedangMenyimpan.contains(id)) {
      return;
    }

    setState(() {
      _sedangMenyimpan.add(id);
    });

    try {
      await firestore
          .collection('users')
          .doc(uid!)
          .collection('notifikasi_dibaca')
          .doc(id)
          .set({'dibacaAt': FieldValue.serverTimestamp()});
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menandai notifikasi: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenyimpan.remove(id);
        });
      }
    }
  }

  // ==========================================
  // MEMBUAT DAFTAR NOTIFIKASI
  // ==========================================

  List<_Notifikasi> _buatNotifikasi(List<_Snapshot> sumber) {
    final hasil = <_Notifikasi>[];

    final sekarang = DateTime.now();

    // NOTIFIKASI PENGAJUAN
    for (final doc in sumber[0].docs) {
      final data = doc.data();

      final dibuat = data['createdAt'];

      if (dibuat is! Timestamp) continue;

      final waktu = dibuat.toDate();

      final status = data['status'];

      final mataKuliah = data['mataKuliah'];

      final catatan = (data['catatanDosen'] ?? '').toString();

      // PENGAJUAN MASUK UNTUK DOSEN
      if (_isDosen && status == 'menunggu') {
        hasil.add(
          _Notifikasi(
            id: 'pengajuan_${doc.id}_menunggu',

            judul: 'Pengajuan Baru',

            pesan:
                'Mahasiswa mengajukan perubahan '
                'jadwal $mataKuliah.\n'
                'Alasan: ${data['alasan']}',

            keterangan: 'Diajukan: ${_formatWaktu(waktu)}',

            waktu: waktu,

            icon: Icons.post_add,

            warna: hijau,
          ),
        );
      }

      // PENGAJUAN DISETUJUI
      if (!_isDosen && status == 'disetujui') {
        hasil.add(
          _Notifikasi(
            id: 'pengajuan_${doc.id}_disetujui',

            judul: 'Pengajuan Disetujui',

            pesan:
                'Pengajuan perubahan jadwal '
                '$mataKuliah telah disetujui dosen.'
                '${catatan.isNotEmpty ? '\n$catatan' : ''}',

            keterangan: 'Diajukan: ${_formatWaktu(waktu)}',

            waktu: waktu,

            icon: Icons.check_circle,

            warna: hijau,
          ),
        );
      }

      // PENGAJUAN DITOLAK
      if (!_isDosen && status == 'ditolak') {
        hasil.add(
          _Notifikasi(
            id: 'pengajuan_${doc.id}_ditolak',

            judul: 'Pengajuan Ditolak',

            pesan:
                'Pengajuan perubahan jadwal '
                '$mataKuliah ditolak dosen.'
                '${catatan.isNotEmpty ? '\nAlasan: $catatan' : ''}',

            keterangan: 'Diajukan: ${_formatWaktu(waktu)}',

            waktu: waktu,

            icon: Icons.cancel,

            warna: merah,
          ),
        );
      }
    }

    // DATA KHUSUS MAHASISWA
    if (!_isDosen) {
      // NOTIFIKASI TUGAS
      for (final doc in sumber[2].docs) {
        final data = doc.data();

        final dibuat = data['createdAt'];

        final deadline = data['deadline'];

        if (dibuat is Timestamp) {
          hasil.add(
            _Notifikasi(
              id: 'tugas_${doc.id}',

              judul: 'Tugas Kuliah',

              pesan:
                  'Dosen memberikan tugas '
                  '${data['judul']} untuk mata kuliah '
                  '${data['mataKuliah']}.',

              keterangan: 'Dibuat: ${_formatWaktu(dibuat.toDate())}',

              waktu: dibuat.toDate(),

              icon: Icons.assignment,

              warna: biru,
            ),
          );
        }

        // PENGINGAT DEADLINE 48 JAM
        if (deadline is Timestamp) {
          final batas = deadline.toDate();

          final selisih = batas.difference(sekarang);

          if (batas.isAfter(sekarang) && selisih <= const Duration(hours: 48)) {
            hasil.add(
              _Notifikasi(
                id: 'deadline_${doc.id}_${deadline.seconds}',

                judul: 'Deadline Tugas',

                pesan:
                    'Tugas ${data['judul']} - '
                    '${data['mataKuliah']} '
                    'mendekati batas pengumpulan.',

                keterangan: 'Deadline: ${_formatWaktu(batas)}',

                waktu: batas,

                icon: Icons.access_time,

                warna: merah,
              ),
            );
          }
        }
      }

      // NOTIFIKASI PERUBAHAN JADWAL
      for (final doc in sumber[3].docs) {
        final data = doc.data();

        final dibuat = data['createdAt'];

        final sesudah = data['sesudah'];

        if (dibuat is! Timestamp || sesudah is! Map) {
          continue;
        }

        final mataKuliah = sesudah['mataKuliah'];

        final mulai = sesudah['waktuMulai'];

        final selesai = sesudah['waktuSelesai'];

        String informasi = 'Jadwal $mataKuliah telah diperbarui.';

        if (mulai is Timestamp && selesai is Timestamp) {
          informasi +=
              '\nMulai: ${_formatWaktu(mulai.toDate())}'
              '\nSelesai: ${_formatWaktu(selesai.toDate())}';
        }

        hasil.add(
          _Notifikasi(
            id: 'jadwal_${doc.id}',

            judul: 'Perubahan Jadwal',

            pesan: informasi,

            keterangan: 'Diubah: ${_formatWaktu(dibuat.toDate())}',

            waktu: dibuat.toDate(),

            icon: Icons.edit_calendar,

            warna: biru,
          ),
        );
      }
    }

    // URUTKAN NOTIFIKASI
    hasil.sort((a, b) => b.waktu.compareTo(a.waktu));

    return hasil;
  }

  // ==========================================
  // MEMBACA SELURUH STREAM FIRESTORE
  // ==========================================

  Widget _bacaData(int index, List<_Snapshot> sumber) {
    if (index == _streams.length) {
      return _tampilkanNotifikasi(sumber);
    }

    return StreamBuilder<_Snapshot>(
      stream: _streams[index],

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Gagal mengambil notifikasi: '
                '${snapshot.error}',
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return _bacaData(index + 1, [...sumber, snapshot.data!]);
      },
    );
  }

  // ==========================================
  // TAMPILAN CARD NOTIFIKASI
  // ==========================================

  Widget _cardNotifikasi(_Notifikasi notifikasi, bool sudahDibaca) {
    return Card(
      color: sudahDibaca ? Colors.white : const Color(0xFFF8FAFF),

      margin: const EdgeInsets.only(bottom: 12),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),

        side: BorderSide(
          color: sudahDibaca ? Colors.transparent : warnaUtama.withAlpha(45),
        ),
      ),

      child: InkWell(
        borderRadius: BorderRadius.circular(16),

        onTap: sudahDibaca || _sedangMenyimpan.contains(notifikasi.id)
            ? null
            : () => _tandaiDibaca(notifikasi.id),

        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // IKON NOTIFIKASI
              Container(
                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: notifikasi.warna.withAlpha(25),

                  borderRadius: BorderRadius.circular(12),
                ),

                child: Icon(notifikasi.icon, color: notifikasi.warna, size: 26),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      notifikasi.judul,

                      style: TextStyle(
                        color: notifikasi.warna,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      notifikasi.pesan,

                      style: const TextStyle(fontSize: 14),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      notifikasi.keterangan,

                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      sudahDibaca
                          ? 'Sudah dibaca'
                          : 'Ketuk untuk menandai dibaca',

                      style: TextStyle(
                        color: sudahDibaca ? hijau : warnaUtama,

                        fontSize: 12,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              if (!sudahDibaca)
                Container(
                  width: 9,
                  height: 9,

                  decoration: BoxDecoration(
                    color: warnaUtama,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // DAFTAR SELURUH NOTIFIKASI
  // ==========================================

  Widget _tampilkanNotifikasi(List<_Snapshot> sumber) {
    final daftar = _buatNotifikasi(sumber);

    final dibaca = sumber[1].docs.map((doc) => doc.id).toSet();

    final jumlahBelumDibaca = daftar
        .where((item) => !dibaca.contains(item.id))
        .length;

    final hasil = _hanyaBelumDibaca
        ? daftar.where((item) => !dibaca.contains(item.id)).toList()
        : daftar;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                '$jumlahBelumDibaca notifikasi belum dibaca',

                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Wrap(
                spacing: 8,

                children: [
                  ChoiceChip(
                    label: const Text('Semua'),

                    selected: !_hanyaBelumDibaca,

                    onSelected: (_) {
                      setState(() {
                        _hanyaBelumDibaca = false;
                      });
                    },
                  ),

                  ChoiceChip(
                    label: const Text('Belum dibaca'),

                    selected: _hanyaBelumDibaca,

                    onSelected: (_) {
                      setState(() {
                        _hanyaBelumDibaca = true;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        Expanded(
          child: hasil.isEmpty
              ? Center(
                  child: Text(
                    _hanyaBelumDibaca
                        ? 'Tidak ada notifikasi belum dibaca.'
                        : 'Belum ada notifikasi.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),

                  itemCount: hasil.length,

                  itemBuilder: (context, index) {
                    final item = hasil[index];

                    return _cardNotifikasi(item, dibaca.contains(item.id));
                  },
                ),
        ),
      ],
    );
  }

  // ==========================================
  // TAMPILAN UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _profil,

      builder: (context, snapshot) {
        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),

          appBar: AppBar(
            backgroundColor: warnaUtama,

            foregroundColor: Colors.white,

            title: const Text('Notifikasi'),
          ),

          body: SafeArea(
            child: snapshot.hasError
                ? Center(
                    child: Text(
                      'Gagal membaca profil: '
                      '${snapshot.error}',
                    ),
                  )
                : !snapshot.hasData
                ? const Center(child: CircularProgressIndicator())
                : _bacaData(0, []),
          ),
        );
      },
    );
  }
}
