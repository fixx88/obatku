import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(initSettings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();
  }

  static int _buatId(String obatId, int index) {
    return (obatId.hashCode + index).abs() % 100000;
  }

  static Future<void> jadwalkanReminder({
    required String obatId,
    required String namaObat,
    required String dosis,
    required List<String> waktuList,
  }) async {
    for (int i = 0; i < waktuList.length; i++) {
      final parts = waktuList[i].split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      await _plugin.zonedSchedule(
        _buatId(obatId, i),
        'Waktunya minum obat',
        '$namaObat - $dosis',
        _jadwalBerikutnya(hour, minute),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'obat_reminder_channel',
            'Pengingat Obat',
            channelDescription: 'Notifikasi pengingat jadwal minum obat',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  static tz.TZDateTime _jadwalBerikutnya(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var jadwal = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (jadwal.isBefore(now)) {
      jadwal = jadwal.add(const Duration(days: 1));
    }
    return jadwal;
  }

  static Future<void> batalkanReminder(String obatId, int jumlahWaktu) async {
    for (int i = 0; i < jumlahWaktu; i++) {
      await _plugin.cancel(_buatId(obatId, i));
    }
  }

  static Future<void> tampilkanNotifikasiStokMenipis(String namaObat, int sisaStok) async {
    await _plugin.show(
      namaObat.hashCode,
      'Stok obat menipis',
      '$namaObat tinggal $sisaStok, segera pesan ulang.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'stok_menipis_channel',
          'Stok Menipis',
          channelDescription: 'Notifikasi saat stok obat menipis',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}