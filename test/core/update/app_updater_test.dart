import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/update/app_updater.dart';

void main() {
  group('UpdateCheck', () {
    test('an offer compares by its build', () {
      expect(UpdateOffered(5), const UpdateOffered(5));
      expect(UpdateOffered(5), isNot(const UpdateOffered(6)));
      expect(const UpdateOffered(5).props, <Object?>[5]);
    });

    test('none and downloaded compare by type', () {
      expect(UpdateNone(), const UpdateNone());
      expect(UpdateDownloaded(), isNot(UpdateNone()));
      expect(const UpdateDownloaded().props, isEmpty);
      expect(UpdateDownloading(), isNot(const UpdateDownloaded()));
    });
  });
}
