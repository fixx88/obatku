import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/dokter.dart';
import '../services/database_service.dart';

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  final _nomorApotekController = TextEditingController();
  List<Dokter> _daftarDokter = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _muatSemuaData();
  }

  Future<void> _muatSemuaData() async {
    final prefs = await SharedPreferences.getInstance();
    final dokter = await DatabaseService.getSemuaDokter();
    setState(() {
      _nomorApotekController.text = prefs.getString('nomor_apotek') ?? '';
      _daftarDokter = dokter;
      _loaded = true;
    });
  }

  Future<void> _simpanNomorApotek() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nomor_apotek', _nomorApotekController.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor apotek disimpan')),
      );
    }
  }

  Future<void> _dialogTambahDokter() async {
    final namaController = TextEditingController();
    final spesialisasiController = TextEditingController();
    final nomorController = TextEditingController();

    final hasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tambah dokter',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: namaController,
              decoration: const InputDecoration(
                labelText: 'Nama dokter',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: spesialisasiController,
              decoration: const InputDecoration(
                labelText: 'Spesialisasi (misal: Dokter umum, Jantung)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nomorController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WhatsApp',
                hintText: 'contoh: 6281234567890',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text('Simpan dokter'),
              ),
            ),
          ],
        ),
      ),
    );

    if (hasil == true &&
        namaController.text.trim().isNotEmpty &&
        nomorController.text.trim().isNotEmpty) {
      final dokterBaru = Dokter(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        nama: namaController.text.trim(),
        spesialisasi: spesialisasiController.text.trim(),
        nomor: nomorController.text.trim(),
      );
      await DatabaseService.tambahDokter(dokterBaru);
      _muatSemuaData();
    }
  }

  Future<void> _hapusDokter(Dokter dokter) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus dokter?'),
        content: Text('Kontak ${dokter.nama} akan dihapus.'),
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
      await DatabaseService.hapusDokter(dokter.id);
      _muatSemuaData();
    }
  }

  Future<void> _teleponDokter(Dokter dokter) async {
    final url = Uri(scheme: 'tel', path: dokter.nomor);
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  Future<void> _whatsappDokter(Dokter dokter, {bool darurat = false}) async {
    final pesan = Uri.encodeComponent(
      darurat
          ? 'Halo Dok, saya mengalami kondisi darurat terkait pengobatan saya. Mohon bantuannya segera.'
          : 'Halo Dok, saya ingin berkonsultasi terkait pengobatan saya.',
    );
    final url = Uri.parse('https://wa.me/${dokter.nomor}?text=$pesan');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa membuka WhatsApp')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                if (_daftarDokter.isNotEmpty) _buildBannerDarurat(),
                if (_daftarDokter.isNotEmpty) const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Dokter / kontak darurat',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    TextButton.icon(
                      onPressed: _dialogTambahDokter,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_daftarDokter.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.local_hospital_outlined, size: 40, color: Colors.grey.shade400),
                        const SizedBox(height: 10),
                        const Text(
                          'Belum ada dokter tersimpan.\nTambahkan kontak dokter untuk akses cepat saat darurat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else
                  ..._daftarDokter.map(_buildKartuDokter),

                const SizedBox(height: 28),
                const Divider(),
                const SizedBox(height: 12),
                const Text(
                  'Nomor WhatsApp apotek',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Dipakai untuk fitur pesan ulang obat saat stok menipis.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nomorApotekController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: 'contoh: 6281234567890',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _simpanNomorApotek,
                  child: const Text('Simpan nomor apotek'),
                ),
              ],
            ),
    );
  }

  Widget _buildBannerDarurat() {
    final dokterUtama = _daftarDokter.first;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emergency, color: Colors.red, size: 22),
              const SizedBox(width: 8),
              const Text(
                'Butuh bantuan darurat?',
                style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Hubungi ${dokterUtama.nama} sekarang juga.',
            style: const TextStyle(fontSize: 12.5, color: Colors.black87),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () => _whatsappDokter(dokterUtama, darurat: true),
                  icon: const Icon(Icons.chat, size: 18),
                  label: const Text('WhatsApp darurat'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                onPressed: () => _teleponDokter(dokterUtama),
                child: const Icon(Icons.call, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKartuDokter(Dokter dokter) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.teal.withValues(alpha: 0.15),
            child: const Icon(Icons.person, color: Colors.teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dokter.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (dokter.spesialisasi.isNotEmpty)
                  Text(
                    dokter.spesialisasi,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                Text(
                  dokter.nomor,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.call, color: Colors.teal, size: 20),
            tooltip: 'Telepon',
            onPressed: () => _teleponDokter(dokter),
          ),
          IconButton(
            icon: const Icon(Icons.chat, color: Colors.green, size: 20),
            tooltip: 'WhatsApp',
            onPressed: () => _whatsappDokter(dokter),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
            tooltip: 'Hapus',
            onPressed: () => _hapusDokter(dokter),
          ),
        ],
      ),
    );
  }
}