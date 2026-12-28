import 'dart:async';
import 'dart:io';
import 'dart:ui' show SemanticsRole;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:animal_island_ui/animal_island_upload_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {double width = 500}) => MaterialApp(
  locale: const Locale('zh'),
  localizationsDelegates: IslandLocalizations.delegates,
  supportedLocales: IslandLocalizations.supportedLocales,
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: width, child: child),
    ),
  ),
);

Future<void> frames(WidgetTester t, [int count = 12]) async {
  for (var i = 0; i < count; i++) {
    await t.pump(const Duration(milliseconds: 1));
  }
}

Future<void> pick(WidgetTester t) async {
  await t.tap(find.text('点击上传'));
  await frames(t);
}

/// One upload widget with a scripted picker and requests that stay open.
class UploadBench {
  UploadBench({
    this.maxCount,
    this.initialFiles = const [],
    this.beforeUpload,
    IslandUploadRequest? request,
  }) : customRequest = request;
  final int? maxCount;
  final List<IslandUploadFile> initialFiles;
  final IslandUploadBefore? beforeUpload;
  final IslandUploadRequest? customRequest;
  final transfers = <IslandUploadTransfer>[];
  final results = <Completer<Object?>>[];
  final changes = <IslandUploadChange>[];
  final rejected = <String>[];
  var selection = <IslandUploadSource>[];
  var thumbnails = 0;

  List<String> get requested => [for (final v in transfers) v.file.name];

  IslandUploadSource source(String name) => IslandUploadSource(
    name: name,
    size: 3,
    mimeType: name.endsWith('.png') ? 'image/png' : 'text/plain',
    openRead: () => Stream.value([1, 2, 3]),
    thumbnailBuilder: name.endsWith('.png')
        ? (_, _) {
            thumbnails++;
            return const SizedBox();
          }
        : null,
  );

  Widget build() => IslandUpload.uncontrolled(
    multiple: true,
    maxCount: maxCount,
    listType: IslandUploadListType.picture,
    initialFiles: initialFiles,
    beforeUpload: beforeUpload,
    pickFiles: ({required multiple, required accept}) async => selection,
    onChanged: changes.add,
    onExceed: (files, _) => rejected.addAll(files.map((f) => f.name)),
    request:
        customRequest ??
        (transfer) {
          transfers.add(transfer);
          final result = Completer<Object?>();
          results.add(result);
          return result.future;
        },
  );

  Future<void> choose(WidgetTester t, List<String> names) async {
    selection = [for (final name in names) source(name)];
    await pick(t);
  }
}

const saved = IslandUploadFile(
  id: 'saved',
  name: 'saved.txt',
  status: IslandUploadStatus.done,
);

class _CountingHttpOverrides extends HttpOverrides {
  var clients = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    clients++;
    throw const SocketException('no network in this test');
  }
}

void main() {
  uploadTests();
  notificationTests();
  tabsTests();
  otherTests();
}

void uploadTests() {
  for (final earlierFinishesFirst in [true, false]) {
    testWidgets(
      'with one file allowed only the newest selection uploads when the '
      'earlier check finishes ${earlierFinishesFirst ? 'first' : 'last'}',
      (t) async {
        final a = Completer<bool>(), b = Completer<bool>();
        final bench = UploadBench(
          maxCount: 1,
          beforeUpload: (file, _) async =>
              await (file.name == 'a.png' ? a : b).future ? file : null,
        );
        await t.pumpWidget(host(bench.build()));
        await bench.choose(t, ['a.png']);
        await bench.choose(t, ['b.txt']);
        for (final check in earlierFinishesFirst ? [a, b] : [b, a]) {
          check.complete(true);
          await frames(t);
        }
        expect(find.text('b.txt'), findsOneWidget);
        expect(find.text('a.png'), findsNothing);
        expect(bench.requested, ['b.txt']);
        expect(bench.changes, hasLength(1));
        expect(bench.thumbnails, 0);
      },
    );
  }

  testWidgets(
    'a newer selection that fails its check keeps the existing file and does '
    'not bring back the superseded one',
    (t) async {
      final a = Completer<bool>();
      final bench = UploadBench(
        maxCount: 1,
        initialFiles: const [saved],
        beforeUpload: (file, _) async =>
            file.name == 'a.txt' && await a.future ? file : null,
      );
      await t.pumpWidget(host(bench.build()));
      await bench.choose(t, ['a.txt']);
      await bench.choose(t, ['b.txt']);
      a.complete(true);
      await frames(t, 24);
      printOnFailure(
        'files now: ${bench.changes.lastOrNull?.files.map((f) => f.name)}, '
        'requested: ${bench.requested}',
      );
      expect(find.text('saved.txt'), findsOneWidget);
      expect(find.text('a.txt'), findsNothing);
      expect(bench.requested, isEmpty);
    },
  );

  testWidgets(
    'removing the widget while selections wait for a check starts nothing',
    (t) async {
      final a = Completer<bool>();
      final checked = <String>[];
      final bench = UploadBench(
        maxCount: 2,
        beforeUpload: (file, _) async {
          checked.add(file.name);
          return file.name != 'a.txt' || await a.future ? file : null;
        },
      );
      await t.pumpWidget(host(bench.build()));
      await bench.choose(t, ['a.txt']);
      await bench.choose(t, ['b.png']);
      final before = List.of(checked);
      expect(before, contains('a.txt'));
      await t.pumpWidget(const SizedBox());
      a.complete(true);
      await frames(t);
      expect(checked, before);
      expect(bench.thumbnails, 0);
      expect(bench.requested, isEmpty);
      expect(bench.changes, isEmpty);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'a later selection does not cancel one still being checked and both keep '
    'the order in which they were chosen',
    (t) async {
      final a = Completer<bool>();
      final bench = UploadBench(
        maxCount: 2,
        beforeUpload: (file, _) async =>
            file.name != 'a.txt' || await a.future ? file : null,
      );
      await t.pumpWidget(host(bench.build()));
      await bench.choose(t, ['a.txt']);
      await bench.choose(t, ['b.txt']);
      a.complete(true);
      await frames(t, 24);
      expect(bench.requested, ['a.txt', 'b.txt']);
      expect(bench.changes.last.files.map((f) => f.name), ['a.txt', 'b.txt']);
      expect(find.text('a.txt'), findsOneWidget);
      expect(find.text('b.txt'), findsOneWidget);
    },
  );

  for (final valid in [true, false]) {
    testWidgets(
      'the last free slot goes to the ${valid ? 'first' : 'second'} selection '
      'when the first ${valid ? 'passes' : 'fails'} its check',
      (t) async {
        final a = Completer<bool>();
        final bench = UploadBench(
          maxCount: 2,
          initialFiles: const [saved],
          beforeUpload: (file, _) async =>
              file.name != 'a.txt' || await a.future ? file : null,
        );
        await t.pumpWidget(host(bench.build()));
        await bench.choose(t, ['a.txt']);
        await bench.choose(t, ['b.png']);
        expect(bench.requested, isEmpty);
        expect(bench.thumbnails, 0);
        a.complete(valid);
        await frames(t, 24);
        final winner = valid ? 'a.txt' : 'b.png';
        expect(bench.requested, [winner]);
        expect(bench.changes, hasLength(1));
        expect(bench.changes.single.files.map((f) => f.name), [
          'saved.txt',
          winner,
        ]);
        expect(bench.rejected, valid ? ['b.png'] : isEmpty);
        if (valid) expect(bench.thumbnails, 0);
      },
    );
  }

  for (final (name, endpoint) in <(String, FutureOr<Uri> Function())>[
    ('is empty', () => Uri.parse('')),
    ('resolves to empty later', () async => Uri.parse('')),
    ('cannot be parsed', () => Uri.parse('http://[bad')),
  ]) {
    testWidgets('an upload address that $name puts the file in error', (
      t,
    ) async {
      final bench = UploadBench(
        request: islandHttpUpload(endpoint: (_) => endpoint()),
      );
      await t.pumpWidget(host(bench.build()));
      await bench.choose(t, ['e.txt']);
      await frames(t);
      expect(bench.changes.last.file.status, IslandUploadStatus.error);
      expect(bench.changes.last.file.error, isNotNull);
      expect(t.takeException(), isNull);
    });
  }

  for (final synchronous in [true, false]) {
    testWidgets(
      'a request that throws ${synchronous ? 'at once' : 'after starting'} '
      'puts the file in error and releases the transfer',
      (t) async {
        final error = StateError('send');
        late IslandUploadTransfer transfer;
        final bench = UploadBench(
          request: (v) {
            transfer = v;
            if (synchronous) throw error;
            return Future.delayed(
              const Duration(milliseconds: 1),
              () => throw error,
            );
          },
        );
        await t.pumpWidget(host(bench.build()));
        await bench.choose(t, ['a.txt']);
        await frames(t);
        expect(bench.changes.last.file.status, IslandUploadStatus.error);
        expect(bench.changes.last.file.error, same(error));
        bench.changes.clear();
        transfer.onProgress(50);
        await frames(t);
        expect(bench.changes, isEmpty);
        await t.pumpWidget(const SizedBox());
        expect(transfer.cancellation.isCancelled, isFalse);
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final whileHidden in [true, false]) {
    testWidgets('hiding the widget keeps its request, which completes '
        '${whileHidden ? 'while hidden' : 'after it returns'}', (t) async {
      final bench = UploadBench();
      final hidden = ValueNotifier(false);
      addTearDown(hidden.dispose);
      final child = bench.build();
      await t.pumpWidget(
        host(
          ValueListenableBuilder(
            valueListenable: hidden,
            builder: (_, value, _) =>
                Visibility(visible: !value, maintainState: true, child: child),
          ),
        ),
      );
      await bench.choose(t, ['a.png']);
      expect(bench.requested, ['a.png']);
      hidden.value = true;
      await frames(t);
      expect(find.text('a.png'), findsNothing);
      expect(bench.transfers.single.cancellation.isCancelled, isFalse);
      if (whileHidden) {
        bench.results.single.complete(null);
        await frames(t);
      }
      hidden.value = false;
      await frames(t);
      if (!whileHidden) {
        bench.results.single.complete(null);
        await frames(t);
      }
      expect(bench.requested, ['a.png']);
      expect(bench.changes.last.file.status, IslandUploadStatus.done);
      expect(find.text('a.png'), findsOneWidget);
    });
  }

  testWidgets(
    'removing the widget during a check stops the rest of that selection',
    (t) async {
      final check = Completer<bool>();
      var checks = 0;
      final bench = UploadBench(
        beforeUpload: (file, _) async {
          checks++;
          return await check.future ? file : null;
        },
      );
      await t.pumpWidget(host(bench.build()));
      await bench.choose(t, ['a.png', 'b.txt']);
      expect(checks, 1);
      await t.pumpWidget(const SizedBox());
      check.complete(true);
      await frames(t);
      expect(checks, 1);
      expect(bench.thumbnails, 0);
      expect(bench.requested, isEmpty);
      expect(bench.changes, isEmpty);
      expect(t.takeException(), isNull);
    },
  );

  for (final stage in ['address', 'form data']) {
    for (final removed in [true, false]) {
      testWidgets(
        removed
            ? 'removing the widget while waiting for the $stage opens no connection'
            : 'a widget that stays opens one connection after the $stage',
        (t) async {
          final overrides = _CountingHttpOverrides();
          final previous = HttpOverrides.current;
          HttpOverrides.global = overrides;
          try {
            final wait = Completer<void>();
            var dataCalls = 0;
            final address = Uri.parse('http://upload.test/');
            final bench = UploadBench(
              request: islandHttpUpload(
                endpoint: (_) async {
                  if (stage == 'address') await wait.future;
                  return address;
                },
                data: (_) async {
                  dataCalls++;
                  if (stage == 'form data') await wait.future;
                  return {'sign': 'ready'};
                },
              ),
            );
            await t.pumpWidget(host(bench.build()));
            await bench.choose(t, ['a.txt']);
            expect(dataCalls, stage == 'address' ? 0 : 1);
            expect(overrides.clients, 0);
            if (removed) await t.pumpWidget(const SizedBox());
            wait.complete();
            await frames(t, 24);
            expect(dataCalls, removed && stage == 'address' ? 0 : 1);
            expect(overrides.clients, removed ? 0 : 1);
            expect(t.takeException(), isNull);
          } finally {
            HttpOverrides.global = previous;
          }
        },
      );
    }
  }

  for (final fails in [true, false]) {
    testWidgets(
      'removing the widget cancels its request and ignores late progress and '
      'a late ${fails ? 'failure' : 'success'}',
      (t) async {
        final bench = UploadBench();
        await t.pumpWidget(host(bench.build()));
        await bench.choose(t, ['a.png']);
        expect(bench.requested, ['a.png']);
        await t.pumpWidget(const SizedBox());
        expect(bench.transfers.single.cancellation.isCancelled, isTrue);
        bench.changes.clear();
        bench.transfers.single.onProgress(60);
        if (fails) {
          bench.results.single.completeError(StateError('late'));
        } else {
          bench.results.single.complete(null);
        }
        await frames(t);
        expect(bench.changes, isEmpty);
        expect(t.takeException(), isNull);
      },
    );
  }
}

void notificationTests() {
  // The overlay appears one frame after its host rebuilds; no time passes here.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.pump();
    }
  }

  Future<IslandNotificationsController> mount(WidgetTester t) async {
    final controller = IslandNotificationsController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      host(
        IslandNotifications(
          controller: controller,
          child: const SizedBox(height: 400),
        ),
      ),
    );
    return controller;
  }

  testWidgets(
    'a leave already under way cannot remove a new notification with that id',
    (t) async {
      final controller = await mount(t);
      var closed = 0;
      controller.show(
        IslandNotification(
          message: const Text('old'),
          duration: const Duration(seconds: 1),
          onClose: () => closed++,
        ),
        id: 'job',
      );
      await settle(t);
      expect(find.text('old'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      controller.show(
        const IslandNotification(message: Text('new'), duration: Duration.zero),
        id: 'job',
      );
      // Timers due in this interval run before the next frame is built.
      await t.pump(const Duration(milliseconds: 300));
      await settle(t);
      expect(find.text('new'), findsOneWidget);
      expect(closed, 0);
    },
  );

  testWidgets(
    'showing the same id while it leaves cancels the leave and restarts the '
    'countdown',
    (t) async {
      final controller = await mount(t);
      var oldClosed = 0, newClosed = 0;
      final first = controller.show(
        IslandNotification(
          message: const Text('old'),
          duration: const Duration(seconds: 1),
          onClose: () => oldClosed++,
        ),
        id: 'job',
      );
      await settle(t);
      await t.pump(const Duration(seconds: 1));
      expect(first.isOpen, isFalse);
      final second = controller.show(
        IslandNotification(
          message: const Text('new'),
          duration: const Duration(seconds: 1),
          onClose: () => newClosed++,
        ),
        id: 'job',
      );
      await settle(t);
      expect(find.text('new'), findsOneWidget);
      expect(second.isOpen, isTrue);
      await t.pump(const Duration(milliseconds: 999));
      expect(find.text('new'), findsOneWidget);
      expect(second.isOpen, isTrue);
      expect(newClosed, 0);
      await t.pump(const Duration(milliseconds: 1));
      await t.pump(const Duration(milliseconds: 300));
      await settle(t);
      expect(find.text('new'), findsNothing);
      expect(oldClosed, 0);
      expect(newClosed, 1);
    },
  );
}

void tabsTests() {
  List<IslandTab<String>> tabs(List<String> values) => [
    for (final value in values)
      IslandTab(
        value: value,
        label: Text('tab $value'),
        child: Text('panel $value'),
      ),
  ];

  testWidgets(
    'tabs loaded later start on the first, and removing the current tab falls '
    'back without another change callback',
    (t) async {
      final changes = <String>[];
      Future<void> show(List<String> values) async {
        await t.pumpWidget(
          host(
            IslandTabs.uncontrolled(
              items: tabs(values),
              onChanged: changes.add,
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await show([]);
      await show(['a', 'b', 'c']);
      expect(find.text('panel a'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      expect(find.text('panel b'), findsOneWidget);
      await show(['c']);
      expect(find.text('panel c'), findsOneWidget);
      expect(changes, ['b']);
    },
  );

  testWidgets('an explicit initial tab is kept when tabs are loaded later', (
    t,
  ) async {
    final changes = <String>[];
    for (final values in [
      <String>[],
      ['a', 'b', 'c'],
    ]) {
      await t.pumpWidget(
        host(
          IslandTabs.uncontrolled(
            items: tabs(values),
            initialValue: 'b',
            onChanged: changes.add,
          ),
        ),
      );
      await t.pumpAndSettle();
    }
    expect(find.text('tab b'), findsOneWidget);
    printOnFailure(
      'open panel: ${t.widget<Text>(find.textContaining('panel')).data}',
    );
    expect(find.text('panel b'), findsOneWidget);
    expect(changes, isEmpty);
  });

  testWidgets('controlled tabs with an unknown value select nothing', (
    t,
  ) async {
    final changes = <String>[];
    for (final values in [
      <String>[],
      ['a', 'b', 'c'],
    ]) {
      await t.pumpWidget(
        host(
          IslandTabs(
            items: tabs(values),
            value: 'missing',
            onChanged: changes.add,
          ),
        ),
      );
      await t.pumpAndSettle();
    }
    expect(find.text('tab a'), findsOneWidget);
    expect(find.textContaining('panel'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.selected == true,
      ),
      findsNothing,
    );
    expect(changes, isEmpty);
  });
}

void otherTests() {
  testWidgets(
    'radio keys skip a disabled first option, and one Tab stop remains when '
    'the selected option becomes disabled',
    (t) async {
      final before = FocusNode(), after = FocusNode();
      addTearDown(before.dispose);
      addTearDown(after.dispose);
      String? value;
      var lastDisabled = false;
      late StateSetter update;
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, set) {
              update = set;
              return Column(
                children: [
                  Focus(focusNode: before, child: const Text('before')),
                  IslandRadioGroup<String>(
                    options: [
                      const IslandOption(
                        value: 'c',
                        label: 'Cherry',
                        disabled: true,
                      ),
                      const IslandOption(value: 'a', label: 'Apple'),
                      IslandOption(
                        value: 'b',
                        label: 'Banana',
                        disabled: lastDisabled,
                      ),
                    ],
                    value: value,
                    onChanged: (next) => set(() => value = next),
                  ),
                  Focus(focusNode: after, child: const Text('after')),
                ],
              );
            },
          ),
        ),
      );
      bool focused(String label) {
        final box =
            FocusManager.instance.primaryFocus!.context!.findRenderObject()!
                as RenderBox;
        final rect = box.localToGlobal(Offset.zero) & box.size;
        return rect.width < 300 && rect.contains(t.getCenter(find.text(label)));
      }

      Future<void> press(LogicalKeyboardKey key) async {
        await t.sendKeyEvent(key);
        await t.pumpAndSettle();
      }

      before.requestFocus();
      await t.pump();
      await press(LogicalKeyboardKey.tab);
      expect(focused('Apple'), isTrue);
      await press(LogicalKeyboardKey.arrowRight);
      expect(value, 'b');
      expect(focused('Banana'), isTrue);
      await press(LogicalKeyboardKey.arrowRight);
      expect(value, 'a', reason: 'wrapping skips the disabled first option');
      await press(LogicalKeyboardKey.arrowLeft);
      expect(value, 'b');

      update(() => lastDisabled = true);
      await t.pumpAndSettle();
      before.requestFocus();
      await t.pumpAndSettle();
      await press(LogicalKeyboardKey.tab);
      expect(focused('Apple'), isTrue);
      expect(value, 'b');
      await press(LogicalKeyboardKey.tab);
      expect(after.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets(
    'the clock names days and months in its own language inside a French app',
    (t) async {
      late BuildContext inside;
      Future<void> show(IslandTimeLocale locale) => t.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: const [Locale('fr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                inside = context;
                return IslandTime(
                  now: () => DateTime(2026, 6, 8, 9, 30),
                  locale: locale,
                );
              },
            ),
          ),
        ),
      );
      void appStaysFrench() {
        expect(Localizations.localeOf(inside), const Locale('fr'));
        expect(
          MaterialLocalizations.of(inside).formatMonthYear(DateTime(2026, 6)),
          'juin 2026',
        );
      }

      await show(IslandTimeLocale.en);
      await t.pump();
      expect(find.text('MONDAY'), findsOneWidget);
      expect(find.text('Jun 8'), findsOneWidget);
      appStaysFrench();
      await show(IslandTimeLocale.zhCn);
      await t.pump();
      expect(find.text('星期一'), findsOneWidget);
      appStaysFrench();
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('with reduced motion the snow is still, visible and spread out', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const IslandLoading(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    List<(Offset, double, double)> flakes() {
      for (final element in find.byType(CustomPaint).evaluate()) {
        final painter = (element.widget as CustomPaint).painter;
        if (painter == null) continue;
        final canvas = TestRecordingCanvas();
        painter.paint(canvas, element.size!);
        final circles = [
          for (final call in canvas.invocations)
            if (call.invocation.memberName == #drawCircle)
              (
                call.invocation.positionalArguments[0] as Offset,
                call.invocation.positionalArguments[1] as double,
                (call.invocation.positionalArguments[2] as Paint).color.a,
              ),
        ];
        if (circles.length >= 50) return circles;
      }
      fail('No snow is painted.');
    }

    final size = t.getSize(find.byType(MaterialApp));
    final snow = flakes();
    expect(snow.every((flake) => flake.$3 == 1), isTrue);
    // Positions are random over the fall, which starts and ends 30px outside
    // the 600px view, so about one flake in eleven rests out of sight.
    final visible = [
      for (final (center, radius, _) in snow)
        if ((Offset.zero & size).inflate(radius).contains(center)) center,
    ];
    printOnFailure('visible flakes: ${visible.length} of ${snow.length}');
    expect(visible.length, greaterThan(snow.length ~/ 2));
    for (var quarter = 0; quarter < 4; quarter++) {
      expect(
        visible.where((p) => (p.dy / size.height * 4).floor() == quarter),
        isNotEmpty,
      );
    }
    await t.pump(const Duration(seconds: 2));
    expect(flakes().map((flake) => flake.$1), snow.map((flake) => flake.$1));
  });

  testWidgets(
    'table size limits bound the table and its scroll area, not the pagination',
    (t) async {
      Future<void> show(double minWidth, double maxHeight) async {
        await t.pumpWidget(
          host(
            IslandTable<int>(
              minWidth: minWidth,
              maxHeight: maxHeight,
              columns: [
                IslandTableColumn(
                  id: 'name',
                  title: const Text('Name'),
                  cellBuilder: (_, row, _) => Text('row $row'),
                ),
              ],
              rows: List.generate(30, (i) => i),
              rowKey: (row) => row,
              pagination: const IslandTablePagination(
                initialValue: IslandPaginationValue(pageSize: 20),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      final table = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.role == SemanticsRole.table,
      );
      final areas = find.descendant(
        of: find.byType(IslandTable<int>),
        matching: find.byType(SingleChildScrollView),
      );
      for (final (minWidth, maxHeight) in [(920.0, 240.0), (1120.0, 200.0)]) {
        await show(minWidth, maxHeight);
        expect(t.getSize(table).width, minWidth);
        expect(t.getSize(areas.first).height, maxHeight);
        expect(
          find.ancestor(of: find.byType(IslandPagination), matching: areas),
          findsNothing,
        );
        final pagination = t.getRect(find.byType(IslandPagination));
        expect(
          pagination.top,
          greaterThanOrEqualTo(t.getRect(areas.first).bottom),
        );
        final tableTop = t.getTopLeft(table).dy;
        await t.drag(areas.first, const Offset(0, -80));
        await t.pumpAndSettle();
        expect(t.getTopLeft(table).dy, lessThan(tableTop));
        expect(t.getRect(find.byType(IslandPagination)), pagination);
      }
    },
  );
}
