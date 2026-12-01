import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/app/bloc/update_bloc.dart';
import 'package:hisaab/app/bloc/update_event.dart';
import 'package:hisaab/app/widgets/update_ready_listener.dart';
import 'package:hisaab/core/update/app_updater.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar_host.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/bloc_dispatch.dart';
import '../../helpers/fakes/fake_app_preferences_repository.dart';
import '../../helpers/fakes/fake_app_updater.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeAppUpdater updater;
  late UpdateBloc bloc;

  setUp(() {
    updater = FakeAppUpdater(found: const UpdateDownloaded());
    bloc = UpdateBloc(updater: updater, preferences: FakeAppPreferencesRepository(done: true));
  });

  tearDown(() => bloc.close());

  Future<void> pump(WidgetTester tester) => pumpApp(
        tester,
        BlocProvider<UpdateBloc>.value(
          value: bloc,
          child: const Scaffold(body: HisaabSnackbarHost(child: UpdateReadyListener(child: SizedBox.expand()))),
        ),
      );

  group('UpdateReadyListener (D248)', () {
    testWidgets('shows nothing while no update is ready', (WidgetTester tester) async {
      await pump(tester);

      expect(find.text('A new version is ready.'), findsNothing);
    });

    testWidgets('shows the ready notice with Restart once the build is downloaded', (WidgetTester tester) async {
      await pump(tester);

      bloc.add(const UpdateStarted());
      await tester.settle();

      expect(find.text('A new version is ready.'), findsOneWidget);
      expect(find.text('Restart'), findsOneWidget);
    });

    testWidgets('Restart installs the update', (WidgetTester tester) async {
      await pump(tester);
      bloc.add(const UpdateStarted());
      await tester.settle();

      await tester.tap(find.text('Restart'));
      await tester.settle();

      expect(updater.installs, 1);
    });
  });
}
