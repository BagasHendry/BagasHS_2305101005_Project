
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TambahTugasScreen extends StatefulWidget {
  final String kelasId;
  final String? tugasId;
  final Map<String, dynamic>? data;

  const TambahTugasScreen({
    super.key,
    required this.kelasId,
    this.tugasId,
    this.data,
  }) : assert((tugasId == null) == (data == null));

  @override
  State<TambahTugasScreen> createState() =>
      _TambahTugasScreenState();
}

class _TambahTugasScreenState
    extends State<TambahTugasScreen> {

  final _formKey = GlobalKey<FormState>();

  final _judul = TextEditingController();
  final _mataKuliah = TextEditingController();
  final _deskripsi = TextEditingController();

  DateTime _deadline =
      DateTime.now().add(const Duration(days: 1));

  bool _loading = false;

bool get isEdit => widget.tugasId != null;

@override
void initState() {
  super.initState();

  if (isEdit && widget.data != null) {
    final data = widget.data!;

    _judul.text = data['judul'] as String;

    _mataKuliah.text =
        data['mataKuliah'] as String;

    _deskripsi.text =
        data['deskripsi'] as String;

    _deadline = (data['deadline'] as Timestamp)
        .toDate()
        .toLocal();
  }
}


  @override
  void dispose() {
    _judul.dispose();
    _mataKuliah.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  void _pesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  String _formatDeadline() {
    final jam = _deadline.hour
        .toString().padLeft(2, '0');

    final menit = _deadline.minute
        .toString().padLeft(2, '0');

    return '${_deadline.day}/${_deadline.month}/'
        '${_deadline.year} $jam:$menit';
  }

  Future<void> _pilihDeadline() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: _deadline.isBefore(DateTime.now())
        ? DateTime.now()
        : _deadline, 
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime(DateTime.now().year + 5),
    );

    if (tanggal == null || !mounted) return;

    final waktu = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
    );

    if (waktu == null || !mounted) return;

    setState(() {
      _deadline = DateTime(
        tanggal.year,
        tanggal.month,
        tanggal.day,
        waktu.hour,
        waktu.minute,
      );
    });
  }


  Future<void> _simpanTugas() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    if (!_deadline.isAfter(DateTime.now())) {
      _pesan('Deadline harus setelah waktu sekarang.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _pesan('Silakan login kembali.');
      return;
    }

    setState(() => _loading = true);

    try {
      final data = <String, dynamic>{
        'judul': _judul.text.trim(),
        'mataKuliah': _mataKuliah.text.trim(),
        'deskripsi': _deskripsi.text.trim(),
        'deadline': Timestamp.fromDate(_deadline),
      };

      final collection = FirebaseFirestore.instance
          .collection('tugas');

      if (isEdit) {

        // EDIT TUGAS YANG SUDAH ADA
        await collection
            .doc(widget.tugasId!)
            .update(data);

      } else {

        // TAMBAH TUGAS BARU
        await collection.add({
          ...data,
          'kelasId': widget.kelasId,
          'dosenId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      Navigator.pop(context, true);

    } catch (e) {
      debugPrint('ERROR SIMPAN TUGAS: $e');

      if (!mounted) return;

      _pesan('Gagal menyimpan tugas.');

    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    const hijau = Color(0xFF15803D);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit ? 'Edit Tugas' : 'Tambah Tugas',
        ),
        backgroundColor: hijau,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Form(
          key: _formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              Text(
                'Kelas: ${widget.kelasId}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _judul,
                enabled: !_loading,
                maxLength: 150,

                decoration: const InputDecoration(
                  labelText: 'Judul Tugas',
                  prefixIcon: Icon(Icons.assignment),
                  border: OutlineInputBorder(),
                ),

                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Judul tugas wajib diisi'
                        : null,
              ),

              const SizedBox(height: 12),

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
                controller: _deskripsi,
                enabled: !_loading,
                maxLines: 5,
                maxLength: 2000,

                decoration: const InputDecoration(
                  labelText: 'Deskripsi Tugas',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),

                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Deskripsi wajib diisi'
                        : null,
              ),

              const SizedBox(height: 12),

              Card(
                child: ListTile(
                  leading:
                      const Icon(Icons.calendar_month),

                  title: const Text('Deadline'),

                  subtitle: Text(_formatDeadline()),

                  trailing:
                      const Icon(Icons.access_time),

                  onTap: _loading
                      ? null
                      : _pilihDeadline,
                ),
              ),

              const SizedBox(height: 24),

              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: hijau,
                  minimumSize: const Size.fromHeight(52),
                ),

                onPressed:
                    _loading ? null : _simpanTugas,

                child: Text(
                  _loading
                      ? 'Menyimpan...'
                      : isEdit
                          ? 'Simpan Perubahan'
                          : 'Simpan Tugas',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
