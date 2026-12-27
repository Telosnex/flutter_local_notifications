import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:flutter_local_notifications_windows/flutter_local_notifications_windows.dart';
import 'package:test/test.dart';
import 'package:timezone/data/latest_all.dart';
import 'package:timezone/standalone.dart';

const WindowsInitializationSettings settings = WindowsInitializationSettings(
  appName: 'Test app',
  appUserModelId: 'com.test.test',
  guid: 'a8c22b55-049e-422f-b30f-863694de08c8',
);

void main() => group('Rejected notifications', () {
  final FlutterLocalNotificationsWindows plugin =
      FlutterLocalNotificationsWindows();
  setUpAll(initializeTimeZones);
  setUpAll(() => plugin.initialize(settings: settings));
  tearDownAll(() async {
    await plugin.cancelAll();
    plugin.dispose();
  });

  TZDateTime inAnHour() =>
      TZDateTime.now(getLocation('US/Eastern')).add(const Duration(hours: 1));
  Future<bool> isPending(int id) async =>
      (await plugin.pendingNotificationRequests()).any(
        (PendingNotificationRequest request) => request.id == id,
      );

  final Matcher throwsRejected = throwsA(
    predicate((Object e) => '$e'.contains('HRESULT 0x')),
  );

  test('schedule normally when accepted', () async {
    await plugin.zonedSchedule(
      id: 700,
      title: 'Title',
      body: 'Body',
      scheduledDate: inAnHour(),
    );
    expect(await isPending(700), isTrue);
  });

  // Windows limits a scheduled notification to 5120 bytes of XML.
  test('throw when too large to schedule', () async {
    await expectLater(
      plugin.zonedSchedule(
        id: 701,
        title: 'Title',
        body: 'x' * 6000,
        scheduledDate: inAnHour(),
      ),
      throwsRejected,
    );
    expect(await isPending(701), isFalse);
  });

  // The limit for an immediate notification is higher.
  test('throw when too large to show', () async {
    await expectLater(
      plugin.show(id: 702, title: 'Title', body: 'x' * 100000),
      throwsRejected,
    );
  });

  test('throw when the XML is invalid', () async {
    await expectLater(
      plugin.zonedSchedule(
        id: 703,
        title: 'Title',
        body: 'a\u0008b',
        scheduledDate: inAnHour(),
      ),
      throwsException,
    );
    await expectLater(
      plugin.zonedScheduleRawXml(
        id: 704,
        xml: '<toast>',
        scheduledDate: inAnHour(),
      ),
      throwsArgumentError,
    );
  });
});
