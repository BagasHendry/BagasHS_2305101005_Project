
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/jadwal_service.dart';

class EditJadwalScreen extends StatefulWidget {
  final String jadwalId;
  final Map<String, dynamic> data;

  const EditJadwalScreen({
    super.key,
    required this.jadwalId,
    required this.data,
  });

  @override
  State<EditJadwalScreen> createState() =>
      _EditJadwalScreenState();
}

class _EditJadwalScreenState
    extends State<EditJadwalScreen> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _mataKuliah;
  late final TextEditingController _ruangan;

  late DateTime _mulai;
  late DateTime _selesai;

  bool _loading = false;

  @override
  void initState() {
    super.initState();

    _mataKuliah = TextEditingController(
      text: widget.data['mataKuliah'] as String,
    );

    _ruangan = TextEditingController(
      text: widget.data['ruangan'] as String,
    );

    _mulai = (widget.data['waktuMulai'] as Timestamp)
        .toDate()
        .toLocal();

    _selesai = (widget.data['waktuSelesai'] as Timestamp)
        .toDate()
        .toLocal();
  }

  @override
  void dispose() {
    _mataKuliah.dispose();
    _ruangan.dispose();
    super.dispose();
  }

  String _formatWaktu(DateTime date) {
    final jam = date.hour.toString().padLeft(2, '0');
    final menit = date.minute.toString().padLeft(2, '0');

    return '${date.day}/${date.month}/${date.year} '
        '$jam:$menit';
  }

  Future<void> _pilihWaktu(bool isMulai) async {
    final waktuAwal = isMulai ? _mulai : _selesai;

    final tanggal = await showDatePicker(
      context: context,
      initialDate: waktuAwal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (tanggal == null || !mounted) return;

    final waktu = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(waktuAwal),
    );

    if (waktu == null || !mounted) return;

    final hasil = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      waktu.hour,
      waktu.minute,
    );

    setState(() {
      if (isMulai) {
        _mulai = hasil;
      } else {
        _selesai = hasil;
      }
    });
  }

  Future<void> _simpanPerubahan() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_selesai.isAfter(_mulai)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Waktu selesai harus setelah waktu mulai.',
          ),
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {final bentrok = await JadwalService()
          .cekJadwalBentrok(
        kelasId: widget.data['kelasId'] as String,
        waktuMulai: _mulai,
        waktuSelesai: _selesai,
        abaikanJadwalId: widget.jadwalId,
      );

      if (!mounted) return;

      if (bentrok != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text(
              'Jadwal bentrok dengan $bentrok.',
            ),
          ),
        );

        return;
      }
      
      final firestore = FirebaseFirestore.instance;

      // DATA SEBELUM DIUBAH
      final sebelum = <String, dynamic>{
        'mataKuliah': widget.data['mataKuliah'],
        'ruangan': widget.data['ruangan'],
        'waktuMulai': widget.data['waktuMulai'],
        'waktuSelesai': widget.data['waktuSelesai'],
      };

      // DATA SETELAH DIUBAH
      final sesudah = <String, dynamic>{
        'mataKuliah': _mataKuliah.text.trim(),
        'ruangan': _ruangan.text.trim(),
        'waktuMulai': Timestamp.fromDate(_mulai),
        'waktuSelesai': Timestamp.fromDate(_selesai),
      };

      // CEK APAKAH ADA PERUBAHAN
      final adaPerubahan = sebelum.keys.any(
        (key) => sebelum[key] != sesudah[key],
      );

      if (!adaPerubahan) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak ada perubahan jadwal.'),
          ),
        );
        return;
      }

      final jadwalRef = firestore
          .collection('jadwal')
          .doc(widget.jadwalId);

      final riwayatRef = firestore
          .collection('perubahan_jadwal')
          .doc();

      // SIMPAN JADWAL DAN RIWAYAT DALAM SATU BATCH
      final batch = firestore.batch();

      batch.update(jadwalRef, sesudah);

      batch.set(riwayatRef, {
        'jadwalId': widget.jadwalId,
        'kelasId': widget.data['kelasId'],
        'dosenId': widget.data['dosenId'],
        'sebelum': sebelum,
        'sesudah': sesudah,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();


      if (!mounted) return;

      Navigator.pop(context, true);

    } catch (e) {
      debugPrint('ERROR EDIT JADWAL: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengubah jadwal.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const warna = Color(0xFF15803D);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Jadwal'),
        backgroundColor: warna,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              TextFormField(
                controller: _mataKuliah,
                maxLength: 150,
                enabled: !_loading,
                decoration: const InputDecoration(
                  labelText: 'Mata Kuliah',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.menu_book),
                ),
                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return 'Mata kuliah wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _ruangan,
                maxLength: 100,
                enabled: !_loading,
                decoration: const InputDecoration(
                  labelText: 'Ruangan',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.room),
                ),
                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return 'Ruangan wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Waktu Mulai'),
                  subtitle: Text(_formatWaktu(_mulai)),
                  trailing: const Icon(Icons.edit),
                  onTap: _loading
                      ? null
                      : () => _pilihWaktu(true),
                ),
              ),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Waktu Selesai'),
                  subtitle: Text(_formatWaktu(_selesai)),
                  trailing: const Icon(Icons.edit),
                  onTap: _loading
                      ? null
                      : () => _pilihWaktu(false),
                ),
              ),

              const SizedBox(height: 24),

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: warna,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
                onPressed: _loading
                    ? null
                    : _simpanPerubahan,
                icon: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _loading
                      ? 'Menyimpan...'
                      : 'Simpan Perubahan',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
