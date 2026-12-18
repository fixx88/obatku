import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/riwayat.dart';
import '../widgets/app_logo.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  List<Riwayat> _riwayat = [];
  List<Riwayat> _semuaRiwayat = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _muatRiwayat();
  }

  Future<void> _muatRiwayat() async {
    final data7Hari = await DatabaseService.getRiwayat7Hari();
    final semuaData = await DatabaseService.getSemuaRiwayat();
    setState(() {
      _riwayat = data7Hari;
      _semuaRiwayat = semuaData;
      _isLoading = false;
    });
  }

  Future<void> _hapusSatuRiwayat(Riwayat r) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus riwayat ini?'),
        content: Text('Catatan ${r.namaObat} pada ${_formatTanggalJam(r.tanggal)} akan dihapus.'),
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
    if (konfirmasi == true && r.id != null) {
      await DatabaseService.hapusRiwayat(r.id!);
      _muatRiwayat();
    }
  }

  Map<int, int> _hitungPerHari() {
    final hasil = <int, int>{for (var i = 0; i < 7; i++) i: 0};
    final now = DateTime.now();
    for (final r in _riwayat) {
      if (!r.diminum) continue;
      final selisih = now.difference(r.tanggal).inDays;
      if (selisih >= 0 && selisih < 7) {
        hasil[6 - selisih] = (hasil[6 - selisih] ?? 0) + 1;
      }
    }
    return hasil;
  }

  String _formatTanggalJam(DateTime dt) {
    return DateFormat('EEEE, d MMM yyyy • HH:mm', 'id_ID').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final perHari = _hitungPerHari();
    final namaHari = List.generate(7, (i) {
      final tgl = DateTime.now().subtract(Duration(days: 6 - i));
      return ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][tgl.weekday - 1];
    });
    final maxVal = perHari.values.isEmpty ? 1 : perHari.values.reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(
        leading: const AppLogo(),
        title: const Text('Riwayat kepatuhan'),
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _muatRiwayat,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  const Text('Obat diminum 7 hari terakhir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 220,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxVal.toDouble() + 1,
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final i = value.toInt();
                                if (i < 0 || i >= namaHari.length) return const SizedBox();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(namaHari[i], style: const TextStyle(fontSize: 12)),
                                );
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: List.generate(7, (i) {
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: (perHari[i] ?? 0).toDouble(),
                                color: Colors.blue,
                                width: 18,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Total obat diminum minggu ini: ${_riwayat.where((r) => r.diminum).length}',
                      style: const TextStyle(fontSize: 14, color: Colors.grey)),
                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text('Riwayat lengkap', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 12),
                  if (_semuaRiwayat.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Belum ada riwayat.', style: TextStyle(color: Colors.grey)),
                    )
                  else
                    ..._semuaRiwayat.map((r) => Dismissible(
                          key: ValueKey(r.id),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) async {
                            await _hapusSatuRiwayat(r);
                            return false;
                          },
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          child: Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Icon(
                                r.diminum ? Icons.check_circle : Icons.cancel,
                                color: r.diminum ? Colors.blue : Colors.red,
                              ),
                              title: Text(r.namaObat),
                              subtitle: Text(_formatTanggalJam(r.tanggal)),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                tooltip: 'Hapus riwayat ini',
                                onPressed: () => _hapusSatuRiwayat(r),
                              ),
                            ),
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}