class Riwayat {
  final int? id;
  final String obatId;
  final String namaObat;
  final DateTime tanggal;
  final bool diminum;

  Riwayat({
    this.id,
    required this.obatId,
    required this.namaObat,
    required this.tanggal,
    required this.diminum,
  });

  Map<String, dynamic> toMap() {
    return {
      'obatId': obatId,
      'namaObat': namaObat,
      'tanggal': tanggal.toIso8601String(),
      'diminum': diminum ? 1 : 0,
    };
  }

  factory Riwayat.fromMap(Map<String, dynamic> map) {
    return Riwayat(
      id: map['id'],
      obatId: map['obatId'],
      namaObat: map['namaObat'],
      tanggal: DateTime.parse(map['tanggal']),
      diminum: map['diminum'] == 1,
    );
  }
}