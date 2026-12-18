import 'package:shared_preferences/shared_preferences.dart';
import '../models/kategori_penyakit.dart';

class KategoriService {
  static const _key = 'kategori_custom';

  static Future<List<String>> getSemuaKategori() async {
    final prefs = await SharedPreferences.getInstance();
    final custom = prefs.getStringList(_key) ?? [];
    final tetap = daftarKategoriPenyakit.where((k) => k != 'Lainnya').toList();
    final gabungan = [...tetap, ...custom];
    gabungan.add('Lainnya');
    return gabungan.toSet().toList();
  }

  static Future<void> tambahKategori(String nama) async {
    final prefs = await SharedPreferences.getInstance();
    final custom = prefs.getStringList(_key) ?? [];
    if (!custom.contains(nama) && !daftarKategoriPenyakit.contains(nama)) {
      custom.add(nama);
      await prefs.setStringList(_key, custom);
    }
  }
}