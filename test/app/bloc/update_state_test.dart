import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/app/bloc/update_state.dart';

void main() {
  test('update states compare by type', () {
    expect(UpdateIdle(), const UpdateIdle());
    expect(UpdateReady(), isNot(UpdateIdle()));
    expect(const UpdateReady().props, isEmpty);
  });
}
