import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final user = FirebaseAuth.instance.currentUser;

  late final Future<Map<String, dynamic>> _profil;

  @override
  void initState() {
    super.initState();

    _profil = _ambilProfil();
  }

  // MENGAMBIL DATA PENGGUNA
  Future<Map<String, dynamic>> _ambilProfil() async {
    final currentUser = user;

    if (currentUser == null) {
      throw StateError('Pengguna belum login.');
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (data == null ||
        !['mahasiswa', 'dosen'].contains(data['role']) ||
        data['kelasId'] is! String ||
        (data['kelasId'] as String).isEmpty) {
      throw StateError('Data profil tidak valid.');
    }

    return data;
  }

  // WIDGET INFORMASI PROFIL
  Widget _informasi({
    required IconData icon,
    required String judul,
    required String nilai,
    required Color warna,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),

        decoration: BoxDecoration(
          color: warna.withAlpha(25),

          borderRadius: BorderRadius.circular(10),
        ),

        child: Icon(icon, color: warna),
      ),

      title: Text(
        judul,

        style: const TextStyle(color: Colors.grey, fontSize: 13),
      ),

      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),

        child: Text(
          nilai,

          style: const TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _profil,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profil')),

            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),

                child: Text(
                  'Gagal membaca profil: '
                  '${snapshot.error}',
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;

        final nama = (data['nama'] ?? 'Pengguna').toString();

        final email = user?.email ?? 'Email tidak tersedia';

        final kelasId = data['kelasId'].toString();

        final isDosen = data['role'] == 'dosen';

        final role = isDosen ? 'Dosen' : 'Mahasiswa';

        final warna = isDosen
            ? const Color(0xFF15803D)
            : const Color(0xFF2563EB);

        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),

          appBar: AppBar(
            backgroundColor: warna,

            foregroundColor: Colors.white,

            title: const Text('Profil'),
          ),

          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),

              child: Column(
                children: [
                  // HEADER PROFIL
                  Container(
                    width: double.infinity,

                    padding: const EdgeInsets.all(24),

                    decoration: BoxDecoration(
                      color: warna,

                      borderRadius: BorderRadius.circular(20),
                    ),

                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 45,

                          backgroundColor: Colors.white,

                          child: Icon(
                            isDosen ? Icons.person : Icons.school,

                            color: warna,

                            size: 48,
                          ),
                        ),

                        const SizedBox(height: 16),

                        Text(
                          nama,

                          textAlign: TextAlign.center,

                          style: const TextStyle(
                            color: Colors.white,

                            fontSize: 24,

                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          role,

                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),

                          decoration: BoxDecoration(
                            color: Colors.white24,

                            borderRadius: BorderRadius.circular(20),
                          ),

                          child: Text(
                            'Kelas $kelasId',

                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Align(
                    alignment: Alignment.centerLeft,

                    child: Text(
                      'Informasi Akun',

                      style: TextStyle(
                        fontSize: 18,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // INFORMASI PENGGUNA
                  Card(
                    color: Colors.white,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),

                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),

                      child: Column(
                        children: [
                          _informasi(
                            icon: Icons.person,

                            judul: 'Nama',

                            nilai: nama,

                            warna: warna,
                          ),

                          const Divider(),

                          _informasi(
                            icon: Icons.email,

                            judul: 'Email',

                            nilai: email,

                            warna: warna,
                          ),

                          const Divider(),

                          _informasi(
                            icon: Icons.groups,

                            judul: 'Kelas',

                            nilai: kelasId,

                            warna: warna,
                          ),

                          const Divider(),

                          _informasi(
                            icon: Icons.verified_user,

                            judul: 'Role Pengguna',

                            nilai: role,

                            warna: warna,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  Icon(Icons.calendar_month, size: 32, color: warna),

                  const SizedBox(height: 8),

                  Text(
                    'SiJadwal',

                    style: TextStyle(
                      color: warna,

                      fontSize: 20,

                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Sistem Informasi Jadwal '
                    'dan Tugas Mahasiswa',

                    textAlign: TextAlign.center,

                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
