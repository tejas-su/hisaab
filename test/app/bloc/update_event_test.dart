import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/app/bloc/update_event.dart';

void main() {
  test('update events compare by type', () {
    expect(UpdateStarted(), const UpdateStarted());
    expect(UpdateInstallRequested(), isNot(UpdateStarted()));
    expect(const UpdateStarted().props, isEmpty);
  });
}
