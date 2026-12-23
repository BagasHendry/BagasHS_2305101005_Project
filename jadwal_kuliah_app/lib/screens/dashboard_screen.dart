import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import 'jadwal_screen.dart';
import 'perubahan_jadwal_screen.dart';
import 'tugas_screen.dart';
import 'pengajuan_screen.dart';
import 'validasi_pengajuan_screen.dart';
import 'kalender_screen.dart';
import 'notifikasi_screen.dart';
import 'profil_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String nama;
  final String role;

  const DashboardScreen({super.key, required this.nama, required this.role});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loggingOut = false;

  bool get isDosen => widget.role == 'dosen';

  Color get primaryColor =>
      isDosen ? const Color(0xFF15803D) : const Color(0xFF2563EB);

  List<Map<String, dynamic>> get menus {
    if (isDosen) {
      return [
        {'title': 'Kelola Jadwal', 'icon': Icons.calendar_month},
        {'title': 'Kelola Tugas', 'icon': Icons.assignment_add},
        {'title': 'Validasi Pengajuan', 'icon': Icons.fact_check},
        {'title': 'Perubahan Jadwal', 'icon': Icons.edit_calendar},
        {'title': 'Notifikasi', 'icon': Icons.notifications},
        {'title': 'Profil', 'icon': Icons.person},
      ];
    }

    return [
      {'title': 'Jadwal Kuliah', 'icon': Icons.calendar_month},
      {'title': 'Daftar Tugas', 'icon': Icons.assignment},
      {'title': 'Pengajuan', 'icon': Icons.post_add},
      {'title': 'Kalender', 'icon': Icons.calendar_today},
      {'title': 'Notifikasi', 'icon': Icons.notifications},
      {'title': 'Profil', 'icon': Icons.person},
    ];
  }

  Future<void> _logout() async {
    if (_loggingOut) return;

    setState(() {
      _loggingOut = true;
    });

    try {
      await AuthService().logout();

      if (!mounted) return;

      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Logout gagal. Coba lagi.')));
    } finally {
      if (mounted) {
        setState(() {
          _loggingOut = false;
        });
      }
    }
  }

  void _openMenu(String title) {
    // MENU JADWAL
    if (title == 'Jadwal Kuliah' || title == 'Kelola Jadwal') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const JadwalScreen()),
      );
      return;
    }

    // MENU TUGAS
    if (title == 'Daftar Tugas' || title == 'Kelola Tugas') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TugasScreen()),
      );
      return;
    }

    // MENU PENGAJUAN MAHASISWA
    if (title == 'Pengajuan' && !isDosen) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PengajuanScreen()),
      );
      return;
    }

    // MENU VALIDASI PENGAJUAN DOSEN
    if (title == 'Validasi Pengajuan' && isDosen) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ValidasiPengajuanScreen()),
      );
      return;
    }

    // MENU PERUBAHAN JADWAL
    if (title == 'Perubahan Jadwal' && isDosen) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PerubahanJadwalScreen()),
      );
      return;
    }

    // MENU KALENDER MAHASISWA
    if (title == 'Kalender' && !isDosen) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const KalenderScreen()),
      );
      return;
    }

    // MENU NOTIFIKASI
    if (title == 'Notifikasi') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NotifikasiScreen()),
      );
      return;
    }

    // MENU PROFIL
    if (title == 'Profil') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfilScreen()),
      );
      return;
    }

    // MENU LAIN
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Fitur $title akan diimplementasikan berikutnya.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        title: Text(
          'SiJadwal',
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            color: primaryColor,
            onPressed: _loggingOut ? null : _logout,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isDosen ? Icons.person : Icons.school,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isDosen ? 'Dosen' : 'Mahasiswa',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Halo, ${widget.nama}!',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isDosen
                          ? 'Kelola kegiatan perkuliahan.'
                          : 'Kelola kegiatan perkuliahanmu.',
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Menu Utama',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 130,
                ),
                itemCount: menus.length,
                itemBuilder: (context, index) {
                  final menu = menus[index];

                  return Card(
                    elevation: 1,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openMenu(menu['title'] as String),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              menu['icon'] as IconData,
                              color: primaryColor,
                              size: 36,
                            ),
                            const SizedBox(height: 12),
                            Flexible(
                              child: Text(
                                menu['title'] as String,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
