import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/obat.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/kategori_service.dart';

const String _nilaiTambahKategori = '__tambah_kategori__';

class TambahObatScreen extends StatefulWidget {
  const TambahObatScreen({super.key});

  @override
  State<TambahObatScreen> createState() => _TambahObatScreenState();
}

class _TambahObatScreenState extends State<TambahObatScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _dosisController = TextEditingController();
  final _jumlahPerMinumController = TextEditingController(text: '1');
  final _stokController = TextEditingController();
  final List<TimeOfDay> _waktuMinum = [];

  List<String> _daftarKategori = [];
  String? _kategoriTerpilih;
  bool _kategoriLoading = true;

  @override
  void initState() {
    super.initState();
    _muatKategori();
  }

  Future<void> _muatKategori() async {
    final data = await KategoriService.getSemuaKategori();
    setState(() {
      _daftarKategori = data;
      _kategoriTerpilih ??= data.first;
      _kategoriLoading = false;
    });
  }

  Future<void> _dialogTambahKategori() async {
    final controller = TextEditingController();
    final hasil = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tambah kategori penyakit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Contoh: Maag, Migrain, dll',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final nama = controller.text.trim();
              if (nama.isNotEmpty) Navigator.pop(ctx, nama);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );

    if (hasil != null && hasil.isNotEmpty) {
      await KategoriService.tambahKategori(hasil);
      await _muatKategori();
      setState(() => _kategoriTerpilih = hasil);
    }
  }

  Future<void> _pilihWaktu() async {
    final waktu = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (waktu != null) {
      setState(() => _waktuMinum.add(waktu));
    }
  }

  String _formatWaktu(TimeOfDay waktu) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, waktu.hour, waktu.minute);
    return DateFormat('HH:mm').format(dt);
  }

  int get _totalPerHari =>
      (int.tryParse(_jumlahPerMinumController.text) ?? 1) * _waktuMinum.length;

  Future<void> _simpanObat() async {
    if (!_formKey.currentState!.validate()) return;
    if (_waktuMinum.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 waktu minum obat')),
      );
      return;
    }

    final obatBaru = Obat(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nama: _namaController.text,
      kategori: _kategoriTerpilih ?? 'Lainnya',
      dosis: _dosisController.text,
      jumlahPerMinum: int.tryParse(_jumlahPerMinumController.text) ?? 1,
      stok: int.parse(_stokController.text),
      waktuMinum: _waktuMinum.map(_formatWaktu).toList(),
    );

    await DatabaseService.tambahObat(obatBaru);
    await NotificationService.jadwalkanReminder(
      obatId: obatBaru.id,
      namaObat: obatBaru.nama,
      dosis: obatBaru.dosis,
      waktuList: obatBaru.waktuMinum,
    );
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah obat')),
      body: _kategoriLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _kategoriTerpilih,
                      decoration: const InputDecoration(labelText: 'Kategori penyakit'),
                      items: [
                        ..._daftarKategori.map((k) => DropdownMenuItem(value: k, child: Text(k))),
                        const DropdownMenuItem(
                          value: _nilaiTambahKategori,
                          child: Row(
                            children: [
                              Icon(Icons.add, size: 18, color: Colors.blue),
                              SizedBox(width: 6),
                              Text('Tambah kategori baru', style: TextStyle(color: Colors.blue)),
                            ],
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == _nilaiTambahKategori) {
                          _dialogTambahKategori();
                        } else {
                          setState(() => _kategoriTerpilih = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _namaController,
                      decoration: const InputDecoration(labelText: 'Nama obat'),
                      validator: (value) =>
                          (value == null || value.isEmpty) ? 'Nama obat wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _dosisController,
                      decoration: const InputDecoration(labelText: 'Dosis (misal: 500 mg)'),
                      validator: (value) =>
                          (value == null || value.isEmpty) ? 'Dosis wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _jumlahPerMinumController,
                            decoration: const InputDecoration(labelText: 'Tablet per minum'),
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Wajib diisi';
                              if (int.tryParse(value) == null) return 'Harus angka';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _stokController,
                            decoration: const InputDecoration(labelText: 'Stok awal'),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Wajib diisi';
                              if (int.tryParse(value) == null) return 'Harus angka';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Waktu minum:', style: Theme.of(context).textTheme.titleMedium),
                    Wrap(
                      spacing: 8,
                      children: _waktuMinum
                          .map((w) => Chip(
                                label: Text(_formatWaktu(w)),
                                onDeleted: () => setState(() => _waktuMinum.remove(w)),
                              ))
                          .toList(),
                    ),
                    TextButton.icon(
                      onPressed: _pilihWaktu,
                      icon: const Icon(Icons.add_alarm),
                      label: const Text('Tambah waktu'),
                    ),
                    if (_waktuMinum.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, size: 18, color: Colors.blue),
                            const SizedBox(width: 8),
                            Text(
                              'Total $_totalPerHari tablet per hari',
                              style: const TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _simpanObat,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Simpan obat'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}