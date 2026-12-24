import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:itbox/theme/app_theme.dart';
import 'package:itbox/widgets/common_widgets.dart';

Widget _wrap(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? buildTheme(neutralRamp: 'graphite', dark: false),
    home: child,
  );
}

void main() {
  group('Unified Technical UI Blocks', () {
    testWidgets('TechnicalSearchSelectionBar morphs between search and selection cleanly', (tester) async {
      final ctrl = TextEditingController();
      bool selectionActive = false;
      bool deleted = false;
      bool cleared = false;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (ctx, setState) => Scaffold(
              appBar: const TechnicalAppBar(title: 'Test Screen', subtitle: 'Subtitle'),
              body: Column(
                children: [
                  TechnicalSearchSelectionBar(
                    controller: ctrl,
                    hint: 'Search items...',
                    selectionActive: selectionActive,
                    selectedCount: selectionActive ? 2 : 0,
                    totalCount: 5,
                    onClearSelection: () => setState(() {
                      cleared = true;
                      selectionActive = false;
                    }),
                    onDeleteSelected: () => deleted = true,
                    onSelectAll: () {},
                    onDeselectAll: () {},
                  ),
                  ElevatedButton(
                    onPressed: () => setState(() => selectionActive = true),
                    child: const Text('Enter Select'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Test Screen'), findsOneWidget);
      expect(find.text('Search items...'), findsOneWidget);
      expect(find.text('2 selected'), findsNothing);

      await tester.tap(find.text('Enter Select'));
      await tester.pumpAndSettle();

      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pump();
      expect(deleted, isTrue);

      await tester.tap(find.byTooltip('Clear selection'));
      await tester.pumpAndSettle();
      expect(cleared, isTrue);
      expect(find.text('Search items...'), findsOneWidget);

      ctrl.dispose();
    });

    testWidgets('TechnicalGridCard handles tap, long-press, and opens 4-action inspector sheet', (tester) async {
      bool longPressed = false;
      bool edited = false;

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => Scaffold(
              body: GridView.count(
                crossAxisCount: 2,
                children: [
                  TechnicalGridCard(
                    tag: '#LT-01',
                    title: 'ThinkPad X1',
                    spec: '16GB · 512GB',
                    footer: 'Alice',
                    statusDotColor: TechnicalPalette.of(ctx).positive,
                    onLongPress: () => longPressed = true,
                    onTap: () {
                      showTechnicalInspectorSheet(
                        context: ctx,
                        tag: '#LT-01',
                        title: 'ThinkPad X1',
                        subtitle: 'Assigned to Alice',
                        rows: const [
                          TechnicalSpecRow(label: 'RAM', value: '16GB', monospace: true),
                          TechnicalSecretRow(label: 'Password', secret: 's3cr3t!'),
                        ],
                        actions: [
                          TechnicalInspectorAction(label: 'Custody Slip', onPressed: () {}),
                          TechnicalInspectorAction(label: 'Maintenance', onPressed: () {}),
                          TechnicalInspectorAction(
                            label: 'Edit',
                            isPrimary: true,
                            onPressed: () {
                              Navigator.pop(ctx);
                              edited = true;
                            },
                          ),
                          TechnicalInspectorAction(
                            label: 'Delete',
                            isDestructive: true,
                            onPressed: () {},
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          theme: buildTheme(neutralRamp: 'ink', dark: true, amoled: true),
        ),
      );

      expect(find.text('#LT-01'), findsOneWidget);
      expect(find.text('ThinkPad X1'), findsOneWidget);

      await tester.longPress(find.text('ThinkPad X1'));
      await tester.pump();
      expect(longPressed, isTrue);

      await tester.tap(find.text('ThinkPad X1'));
      await tester.pumpAndSettle();

      expect(find.text('Assigned to Alice'), findsOneWidget);
      expect(find.text('16GB'), findsOneWidget);
      expect(find.text('••••••••'), findsOneWidget);
      expect(find.text('Custody Slip'), findsOneWidget);
      expect(find.text('Maintenance'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(edited, isTrue);
    });

    testWidgets('TechnicalBottomSlotBar, TechnicalSegmentedControl, TechnicalDropdown, and TechnicalCapacityBar work', (tester) async {
      int bottomIdx = 0;
      int segIdx = 0;
      String dropVal = 'A';

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (ctx, setState) => Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TechnicalSegmentedControl<int>(
                    selectedValue: segIdx,
                    items: const [
                      TechnicalSegmentItem(value: 0, label: 'Active', badge: '3'),
                      TechnicalSegmentItem(value: 1, label: 'History', badge: '7'),
                    ],
                    onValueChanged: (v) => setState(() => segIdx = v),
                  ),
                  const SizedBox(height: 12),
                  TechnicalSectionCard(
                    title: 'Capacity',
                    children: [
                      const TechnicalCapacityBar(value: 12, total: 18),
                      const SizedBox(height: 12),
                      TechnicalDropdown<String>(
                        labelText: 'Choice',
                        value: dropVal,
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('Option A')),
                          DropdownMenuItem(value: 'B', child: Text('Option B')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => dropVal = v);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
              bottomNavigationBar: Padding(
                padding: const EdgeInsets.all(12),
                child: TechnicalBottomSlotBar(
                  labels: const ['Speed', 'Storage', 'RF Power'],
                  selectedIndex: bottomIdx,
                  onChanged: (i) => setState(() => bottomIdx = i),
                ),
              ),
            ),
          ),
          theme: buildTheme(neutralRamp: 'warm', dark: false),
        ),
      );

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(segIdx, 1);

      await tester.tap(find.text('Storage'));
      await tester.pumpAndSettle();
      expect(bottomIdx, 1);
    });

    testWidgets('TechnicalGridCard renders without overflow at 360dp width, 1.15 ratio, and 1.3x text scale', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrap(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: GridView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 2,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.15,
                ),
                itemBuilder: (ctx, i) => TechnicalGridCard(
                  tag: '#EMP-001',
                  title: 'Alexander Montgomery-Williams',
                  spec: '+20 100 123 4567',
                  footer: 'IT Operations Dept',
                  statusDotColor: TechnicalPalette.of(ctx).positive,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('#EMP-001'), findsNWidgets(2));
    });

    testWidgets('showTechnicalInspectorSheet handles 320dp width, long tag, 5 actions, and null tag with statusLabel', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    onPressed: () => showTechnicalInspectorSheet(
                      context: ctx,
                      tag: 'CUST-20261223-LONG-SERIAL-NUMBER-9999',
                      title: 'Very Long Hardware Asset Name',
                      statusLabel: 'Maintenance Required',
                      statusDotColor: TechnicalPalette.of(ctx).caution,
                      rows: const [TechnicalSpecRow(label: 'Owner', value: 'Alice')],
                      actions: [
                        TechnicalInspectorAction(label: 'Call', onPressed: () {}),
                        TechnicalInspectorAction(label: 'Email', onPressed: () {}),
                        TechnicalInspectorAction(label: 'Portal', onPressed: () {}),
                        TechnicalInspectorAction(label: 'Edit', isPrimary: true, onPressed: () {}),
                        TechnicalInspectorAction(label: 'Delete', isDestructive: true, onPressed: () {}),
                      ],
                    ),
                    child: const Text('Open Long Tag'),
                  ),
                  ElevatedButton(
                    onPressed: () => showTechnicalInspectorSheet(
                      context: ctx,
                      title: 'No Tag Item',
                      statusLabel: 'Overdue',
                      statusDotColor: TechnicalPalette.of(ctx).negative,
                      rows: const [TechnicalSpecRow(label: 'Item', value: 'Router')],
                    ),
                    child: const Text('Open Null Tag'),
                  ),
                ],
              ),
            ),
          ),
          theme: buildTheme(neutralRamp: 'graphite', dark: true, amoled: true),
        ),
      );

      await tester.tap(find.text('Open Long Tag'));
      await tester.pumpAndSettle();
      expect(find.text('Maintenance Required'), findsOneWidget);
      expect(find.text('Portal'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Null Tag'));
      await tester.pumpAndSettle();
      expect(find.text('Overdue'), findsOneWidget);
    });
  });
}
