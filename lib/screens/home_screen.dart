import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/obat.dart';
import '../models/riwayat.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_logo.dart';
import 'tambah_obat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Obat> _daftarObat = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _muatDataObat();
  }

  Future<void> _muatDataObat() async {
    setState(() => _isLoading = true);
    final data = await DatabaseService.getSemuaObat();
    setState(() {
      _daftarObat = data;
      _isLoading = false;
    });
  }

  Future<void> _tandaiSudahMinum(Obat obat) async {
    if (obat.stok <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stok obat ini sudah habis!')),
      );
      return;
    }
    obat.stok -= 1;
    await DatabaseService.updateObat(obat);
    await DatabaseService.tambahRiwayat(Riwayat(
      obatId: obat.id,
      namaObat: obat.nama,
      tanggal: DateTime.now(),
      diminum: true,
    ));
    await _muatDataObat();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.blue,
        content: Text('${obat.nama} ditandai sudah diminum'),
        duration: const Duration(seconds: 2),
      ),
    );

    if (obat.stok <= obat.batasStokMenipis) {
      await NotificationService.tampilkanNotifikasiStokMenipis(obat.nama, obat.stok);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stok ${obat.nama} tinggal ${obat.stok}, segera pesan ulang!')),
        );
      }
    }
  }

  Future<void> _hapusObat(Obat obat) async {
    await DatabaseService.hapusObat(obat.id);
    await NotificationService.batalkanReminder(obat.id, obat.waktuMinum.length);
    _muatDataObat();
  }

  Future<void> _konfirmasiHapus(Obat obat) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus obat?'),
        content: Text('${obat.nama} akan dihapus beserta jadwal reminder-nya.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi == true) {
      await _hapusObat(obat);
    }
  }

  Future<void> _pesanUlang(Obat obat) async {
    final prefs = await SharedPreferences.getInstance();
    final nomor = prefs.getString('nomor_apotek') ?? '';
    if (nomor.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Atur dulu nomor apotek di halaman Pengaturan')),
      );
      return;
    }
    final pesan = Uri.encodeComponent(
      'Halo, saya mau pesan ulang obat ${obat.nama} (${obat.dosis}). Terima kasih.',
    );
    final url = Uri.parse('https://wa.me/$nomor?text=$pesan');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa membuka WhatsApp')),
      );
    }
  }

  Color _warnaKategori(String kategori) {
    switch (kategori) {
      case 'Hipertensi':
        return Colors.redAccent;
      case 'Diabetes':
        return Colors.indigo;
      case 'Kolesterol':
        return Colors.orangeAccent;
      case 'Asam urat':
        return Colors.purpleAccent;
      case 'Jantung':
        return Colors.pinkAccent;
      case 'Asma':
        return Colors.lightBlue;
      default:
        return Colors.blue;
    }
  }

  Widget _buildDaftarPerKategori() {
    final Map<String, List<Obat>> grup = {};
    for (final obat in _daftarObat) {
      grup.putIfAbsent(obat.kategori, () => []).add(obat);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 90),
      children: grup.entries.map((entry) {
        final warna = _warnaKategori(entry.key);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 10, left: 2),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: warna.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.medication_liquid, size: 14, color: warna),
                        const SizedBox(width: 6),
                        Text(
                          entry.key,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: warna),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${entry.value.length} obat', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            ...entry.value.map((obat) => _buildKartuObat(obat, warna)),
            const SizedBox(height: 6),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildKartuObat(Obat obat, Color warna) {
    final stokMenipis = obat.stok <= obat.batasStokMenipis;
    final habis = obat.stok <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: warna.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.medication, color: warna, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(obat.nama, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(obat.dosis, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          ...obat.waktuMinum.map((w) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.schedule, size: 11, color: Colors.grey),
                                    const SizedBox(width: 3),
                                    Text(w, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                  ],
                                ),
                              )),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.local_pharmacy, size: 11, color: Colors.blue),
                                const SizedBox(width: 3),
                                Text(
                                  '${obat.jumlahPerMinum}x/minum • ${obat.totalPerHari} tablet/hari',
                                  style: const TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.more_vert, size: 20),
                      tooltip: 'Hapus obat',
                      onPressed: () => _konfirmasiHapus(obat),
                      visualDensity: VisualDensity.compact,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: stokMenipis ? Colors.red.withValues(alpha: 0.12) : Colors.blue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Stok ${obat.stok}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: stokMenipis ? Colors.red : Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (stokMenipis)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _pesanUlang(obat),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      const Icon(Icons.chat, size: 16, color: Colors.red),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('Stok menipis — pesan ulang sekarang',
                            style: TextStyle(fontSize: 12.5, color: Colors.red, fontWeight: FontWeight.w500)),
                      ),
                      const Icon(Icons.chevron_right, size: 16, color: Colors.red),
                    ],
                  ),
                ),
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
              onTap: habis ? null : () => _tandaiSudahMinum(obat),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: habis ? Colors.grey.withValues(alpha: 0.15) : warna,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(habis ? Icons.block : Icons.check_circle_outline, size: 20, color: habis ? Colors.grey.shade600 : Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      habis ? 'Stok habis' : 'Tandai sudah diminum',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: habis ? Colors.grey.shade600 : Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppLogo(),
        title: const Text('ObatKu'),
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _daftarObat.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.medication_outlined, size: 56, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      const Text('Belum ada obat.\nTekan tombol + untuk menambah.',
                          textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : _buildDaftarPerKategori(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (context) => const TambahObatScreen()));
          _muatDataObat();
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah obat'),
      ),
    );
  }
}