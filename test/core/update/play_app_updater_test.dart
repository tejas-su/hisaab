import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/update/app_updater.dart';
import 'package:hisaab/core/update/play_app_updater.dart';
import 'package:in_app_update/in_app_update.dart';

/// The in_app_update plugin's channel, which carries Play Core's raw values.
const MethodChannel _channel = MethodChannel('de.ffuf.in_app_update/methods');
const EventChannel _statuses = EventChannel('de.ffuf.in_app_update/stateEvents');
final int _notAvailable = UpdateAvailability.updateNotAvailable.value;
final int _available = UpdateAvailability.updateAvailable.value;
final int _statusUnknown = InstallStatus.unknown.value;
final int _statusDownloaded = InstallStatus.downloaded.value;
final int _statusDownloading = InstallStatus.downloading.value;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<String> calls;

  void answer(Object? Function(MethodCall call) reply) {
    calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (MethodCall call) async {
      calls.add(call.method);
      return reply(call);
    });
  }

  /// Play's install-status stream: [send] runs once the updater starts listening.
  void stream(void Function(MockStreamHandlerEventSink events) send) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockStreamHandler(
        _statuses,
        MockStreamHandler.inline(onListen: (Object? _, MockStreamHandlerEventSink events) => send(events)),
      );

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(_channel, null)
      ..setMockStreamHandler(_statuses, null);
  });

  Map<String, Object?> info({int? availability, int? status, bool flexible = true, int? versionCode = 5}) =>
      <String, Object?>{
        'updateAvailability': availability ?? _available,
        'immediateAllowed': true,
        'flexibleAllowed': flexible,
        'availableVersionCode': versionCode,
        'installStatus': status ?? _statusUnknown,
        'packageName': 'app.hisaab',
        'clientVersionStalenessDays': null,
        'updatePriority': 0,
      };

  group('PlayAppUpdater.check', () {
    test('offers the build Play has', () async {
      answer((MethodCall _) => info());
      expect(await const PlayAppUpdater().check(), const UpdateOffered(5));
    });

    test('a finished download only needs a restart', () async {
      answer((MethodCall _) => info(availability: _notAvailable, status: _statusDownloaded));
      expect(await const PlayAppUpdater().check(), const UpdateDownloaded());
    });

    final Map<String, Map<String, Object?>> none = <String, Map<String, Object?>>{
      'no update': info(availability: _notAvailable),
      'a flexible update is not allowed': info(flexible: false),
      'Play gives no version code': info(versionCode: null),
    };
    for (final MapEntry<String, Map<String, Object?>> entry in none.entries) {
      test('finds nothing when ${entry.key}', () async {
        answer((MethodCall _) => entry.value);
        expect(await const PlayAppUpdater().check(), const UpdateNone());
      });
    }

    final Map<String, Map<String, Object?>> running = <String, Map<String, Object?>>{
      'Play says an update is in progress': info(availability: UpdateAvailability.developerTriggeredUpdateInProgress.value),
      'the download is going': info(status: _statusDownloading),
      'the download is queued': info(status: InstallStatus.pending.value),
    };
    for (final MapEntry<String, Map<String, Object?>> entry in running.entries) {
      test('finds a download from an earlier start when ${entry.key}', () async {
        answer((MethodCall _) => entry.value);
        expect(await const PlayAppUpdater().check(), const UpdateDownloading());
      });
    }

    test('finds nothing when Play refuses a build it did not install', () async {
      answer((MethodCall _) => throw PlatformException(code: 'TASK_FAILURE'));
      expect(await const PlayAppUpdater().check(), const UpdateNone());
    });
  });

  test('check finds nothing when Play sends a value the plugin does not know', () async {
    answer((MethodCall _) => info(availability: 99));
    expect(await const PlayAppUpdater().check(), const UpdateNone());
  });

  test('check and download do nothing when the plugin is missing', () async {
    calls = <String>[];
    expect(await const PlayAppUpdater().check(), const UpdateNone());
    expect(await const PlayAppUpdater().download(), UpdateDownload.failed);
  });

  group('PlayAppUpdater.download', () {
    final Map<String, (Object? Function(MethodCall), UpdateDownload)> cases = <String, (Object? Function(MethodCall), UpdateDownload)>{
      'is done when Play finishes the download': ((MethodCall _) => null, UpdateDownload.done),
      'is declined on No thanks': ((MethodCall _) => throw PlatformException(code: 'USER_DENIED_UPDATE'), UpdateDownload.declined),
      'fails when Play cannot update': ((MethodCall _) => throw PlatformException(code: 'IN_APP_UPDATE_FAILED'), UpdateDownload.failed),
      'fails on an install error mid-download': ((MethodCall _) => throw PlatformException(code: 'Error during installation'), UpdateDownload.failed),
    };
    for (final MapEntry<String, (Object? Function(MethodCall), UpdateDownload)> entry in cases.entries) {
      test(entry.key, () async {
        answer(entry.value.$1);
        expect(await const PlayAppUpdater().download(), entry.value.$2);
        expect(calls, <String>['startFlexibleUpdate']);
      });
    }
  });

  group('PlayAppUpdater.finishDownload', () {
    final Map<String, (List<InstallStatus>, UpdateDownload)> cases = <String, (List<InstallStatus>, UpdateDownload)>{
      'is done when Play reports the download finished': (
        <InstallStatus>[InstallStatus.downloading, InstallStatus.downloaded],
        UpdateDownload.done,
      ),
      'fails when the download fails': (<InstallStatus>[InstallStatus.downloading, InstallStatus.failed], UpdateDownload.failed),
      'fails when the download is cancelled': (<InstallStatus>[InstallStatus.canceled], UpdateDownload.failed),
    };
    for (final MapEntry<String, (List<InstallStatus>, UpdateDownload)> entry in cases.entries) {
      test(entry.key, () async {
        answer((MethodCall _) => info(status: _statusDownloading));
        stream((MockStreamHandlerEventSink events) {
          for (final InstallStatus status in entry.value.$1) {
            events.success(status.value);
          }
        });
        expect(await const PlayAppUpdater().finishDownload(), entry.value.$2);
      });
    }

    test('is done when the download finished before it started listening', () async {
      answer((MethodCall _) => info(availability: _notAvailable, status: _statusDownloaded));
      stream((MockStreamHandlerEventSink _) {});
      expect(await const PlayAppUpdater().finishDownload(), UpdateDownload.done);
    });

    test('fails when Play no longer has a download going', () async {
      answer((MethodCall _) => info(availability: _notAvailable));
      stream((MockStreamHandlerEventSink _) {});
      expect(await const PlayAppUpdater().finishDownload(), UpdateDownload.failed);
    });

    test('fails when the status stream errors', () async {
      answer((MethodCall _) => info(status: _statusDownloading));
      stream((MockStreamHandlerEventSink events) => events.error(code: 'TASK_FAILURE'));
      expect(await const PlayAppUpdater().finishDownload(), UpdateDownload.failed);
    });

    test('fails when the status stream ends', () async {
      answer((MethodCall _) => info(status: _statusDownloading));
      stream((MockStreamHandlerEventSink events) => events.endOfStream());
      expect(await const PlayAppUpdater().finishDownload(), UpdateDownload.failed);
    });
  });

  test('PlayAppUpdater.install survives Play refusing to install', () async {
    answer((MethodCall _) => throw PlatformException(code: 'REQUIRE_CHECK_FOR_UPDATE'));
    const PlayAppUpdater().install();
    await pumpEventQueue();
    expect(calls, <String>['completeFlexibleUpdate']);
  });

  test('PlayAppUpdater.install asks Play to complete the update', () async {
    answer((MethodCall _) => null);
    const PlayAppUpdater().install();
    await pumpEventQueue();
    expect(calls, <String>['completeFlexibleUpdate']);
  });
}
