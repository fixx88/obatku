class Dokter {
  String id;
  String nama;
  String spesialisasi;
  String nomor;

  Dokter({
    required this.id,
    required this.nama,
    required this.spesialisasi,
    required this.nomor,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'spesialisasi': spesialisasi,
      'nomor': nomor,
    };
  }

  factory Dokter.fromMap(Map<String, dynamic> map) {
    return Dokter(
      id: map['id'],
      nama: map['nama'],
      spesialisasi: map['spesialisasi'] ?? '',
      nomor: map['nomor'],
    );
  }
}