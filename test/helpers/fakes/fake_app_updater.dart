import 'dart:async';

import 'package:hisaab/core/update/app_updater.dart';

/// An [AppUpdater] with canned answers that records what was asked of it (D248).
final class FakeAppUpdater implements AppUpdater {
  FakeAppUpdater({
    this.found = const UpdateNone(),
    this.downloadResult = UpdateDownload.done,
    this.finishResult = UpdateDownload.done,
  });

  /// What [check] answers.
  UpdateCheck found;

  /// What [download] answers.
  UpdateDownload downloadResult;

  /// What [finishDownload] answers.
  UpdateDownload finishResult;

  /// When set, [download] waits for it, so a test can overlap two starts.
  Completer<void>? downloadGate;

  int checks = 0;
  int downloads = 0;
  int finishes = 0;
  int installs = 0;

  @override
  Future<UpdateCheck> check() async {
    checks++;
    return found;
  }

  @override
  Future<UpdateDownload> download() async {
    downloads++;
    await downloadGate?.future;
    return downloadResult;
  }

  @override
  Future<UpdateDownload> finishDownload() async {
    finishes++;
    return finishResult;
  }

  @override
  void install() => installs++;
}
