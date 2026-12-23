
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/jadwal_service.dart';

class TambahJadwalScreen extends StatefulWidget {
  final String kelasId;

  const TambahJadwalScreen({
    super.key,
    required this.kelasId,
  });

  @override
  State<TambahJadwalScreen> createState() =>
      _TambahJadwalScreenState();
}

class _TambahJadwalScreenState
    extends State<TambahJadwalScreen> {
  final _formKey = GlobalKey<FormState>();

  final _mataKuliah = TextEditingController();
  final _ruangan = TextEditingController();

  DateTime _tanggal = DateTime.now();

  TimeOfDay _mulai = const TimeOfDay(
    hour: 8,
    minute: 0,
  );

  TimeOfDay _selesai = const TimeOfDay(
    hour: 10,
    minute: 0,
  );

  bool _loading = false;

  String get tanggalText =>
      '${_tanggal.day}/${_tanggal.month}/${_tanggal.year}';

  void _pesan(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime(DateTime.now().year + 2, 12, 31),
    );

    if (hasil != null && mounted) {
      setState(() {
        _tanggal = hasil;
      });
    }
  }

  Future<void> _pilihJam(bool jamMulai) async {
    final hasil = await showTimePicker(
      context: context,
      initialTime: jamMulai ? _mulai : _selesai,
    );

    if (hasil != null && mounted) {
      setState(() {
        if (jamMulai) {
          _mulai = hasil;
        } else {
          _selesai = hasil;
        }
      });
    }
  }

  DateTime _gabungTanggalJam(TimeOfDay jam) {
    return DateTime(
      _tanggal.year,
      _tanggal.month,
      _tanggal.day,
      jam.hour,
      jam.minute,
    );
  }

  Future<void> _simpanJadwal() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    final waktuMulai = _gabungTanggalJam(_mulai);
    final waktuSelesai = _gabungTanggalJam(_selesai);

    if (!waktuSelesai.isAfter(waktuMulai)) {
      _pesan('Jam selesai harus setelah jam mulai.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _pesan('Silakan login kembali.');
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      // CEK JADWAL BENTROK
      final bentrok = await JadwalService()
          .cekJadwalBentrok(
        kelasId: widget.kelasId,
        waktuMulai: waktuMulai,
        waktuSelesai: waktuSelesai,
      );

      if (!mounted) return;

      // TOLAK JIKA JADWAL BENTROK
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

      // SIMPAN JIKA TIDAK BENTROK
      await FirebaseFirestore.instance
          .collection('jadwal')
          .add({
        'mataKuliah': _mataKuliah.text.trim(),
        'ruangan': _ruangan.text.trim(),
        'kelasId': widget.kelasId,
        'dosenId': user.uid,
        'waktuMulai': Timestamp.fromDate(waktuMulai),
        'waktuSelesai': Timestamp.fromDate(waktuSelesai),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pop(context, true);

    } catch (e) {
      debugPrint('ERROR TAMBAH JADWAL: $e');

      if (mounted) {
        _pesan(
          'Gagal memeriksa atau menyimpan jadwal.',
        );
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
  void dispose() {
    _mataKuliah.dispose();
    _ruangan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Jadwal'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,
            children: [
              Text(
                'Kelas: ${widget.kelasId}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _mataKuliah,
                enabled: !_loading,
                maxLength: 150,
                decoration: const InputDecoration(
                  labelText: 'Mata Kuliah',
                  prefixIcon: Icon(Icons.book),
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Mata kuliah wajib diisi'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ruangan,
                enabled: !_loading,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Ruangan',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Ruangan wajib diisi'
                        : null,
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: const Text('Tanggal Kuliah'),
                  subtitle: Text(tanggalText),
                  onTap: _loading ? null : _pilihTanggal,
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Jam Mulai'),
                  subtitle: Text(_mulai.format(context)),
                  onTap: _loading
                      ? null
                      : () => _pilihJam(true),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Jam Selesai'),
                  subtitle: Text(_selesai.format(context)),
                  onTap: _loading
                      ? null
                      : () => _pilihJam(false),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF15803D),
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _loading ? null : _simpanJadwal,
                child: Text(
                  _loading ? 'Menyimpan...' : 'Simpan Jadwal',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
