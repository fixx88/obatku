class Obat {
  String id;
  String nama;
  String kategori;
  String dosis;
  int jumlahPerMinum;
  int stok;
  List<String> waktuMinum;
  int batasStokMenipis;

  Obat({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.dosis,
    required this.stok,
    required this.waktuMinum,
    this.jumlahPerMinum = 1,
    this.batasStokMenipis = 5,
  });

  int get totalPerHari => jumlahPerMinum * waktuMinum.length;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'kategori': kategori,
      'dosis': dosis,
      'jumlahPerMinum': jumlahPerMinum,
      'stok': stok,
      'waktuMinum': waktuMinum.join(','),
      'batasStokMenipis': batasStokMenipis,
    };
  }

  factory Obat.fromMap(Map<String, dynamic> map) {
    return Obat(
      id: map['id'],
      nama: map['nama'],
      kategori: map['kategori'] ?? 'Lainnya',
      dosis: map['dosis'],
      jumlahPerMinum: map['jumlahPerMinum'] ?? 1,
      stok: map['stok'],
      waktuMinum: (map['waktuMinum'] as String).split(','),
      batasStokMenipis: map['batasStokMenipis'],
    );
  }
}