
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StatusTugasMahasiswa extends StatefulWidget {
  final String tugasId;
  final String mahasiswaId;

  const StatusTugasMahasiswa({
    super.key,
    required this.tugasId,
    required this.mahasiswaId,
  });

  @override
  State<StatusTugasMahasiswa> createState() =>
      _StatusTugasMahasiswaState();
}

class _StatusTugasMahasiswaState
    extends State<StatusTugasMahasiswa> {

  late final DocumentReference<Map<String, dynamic>> _ref;

  late final Stream<
      DocumentSnapshot<Map<String, dynamic>>> _stream;

  bool _loading = false;

  @override
  void initState() {
    super.initState();

    _ref = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.mahasiswaId)
        .collection('status_tugas')
        .doc(widget.tugasId);

    _stream = _ref.snapshots();
  }

  Future<void> _ubahStatus(bool nilai) async {
    if (_loading) return;

    setState(() => _loading = true);

    try {
      if (nilai) {

        // TANDAI TUGAS SELESAI
        await _ref.set({
          'selesai': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });

      } else {

        // KEMBALIKAN MENJADI BELUM SELESAI
        await _ref.delete();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nilai
                ? 'Tugas ditandai selesai.'
                : 'Tugas ditandai belum selesai.',
          ),
        ),
      );

    } catch (e) {
      debugPrint('ERROR STATUS TUGAS: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal memperbarui status tugas.',
          ),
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
    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _stream,

      builder: (context, snapshot) {

        if (snapshot.hasError) {
          return const Text(
            'Gagal membaca status pengerjaan.',
            style: TextStyle(color: Colors.red),
          );
        }

        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final selesai =
            snapshot.data?.data()?['selesai'] == true;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Divider(),

            CheckboxListTile(
              contentPadding: EdgeInsets.zero,

              activeColor: const Color(0xFF2563EB),

              controlAffinity:
                  ListTileControlAffinity.leading,

              title: const Text(
                'Tandai tugas selesai',
              ),

              value: selesai,

              onChanged: _loading
                  ? null
                  : (nilai) {
                      if (nilai != null) {
                        _ubahStatus(nilai);
                      }
                    },
            ),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),

              decoration: BoxDecoration(
                color: selesai
                    ? Colors.green.shade50
                    : Colors.orange.shade50,

                borderRadius:
                    BorderRadius.circular(8),
              ),

              child: Text(
                selesai
                    ? 'Sudah dikerjakan'
                    : 'Belum dikerjakan',

                style: TextStyle(
                  color: selesai
                      ? Colors.green.shade800
                      : Colors.orange.shade800,

                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
