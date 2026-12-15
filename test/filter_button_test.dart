import 'package:flutter/gestures.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tableview2/tableview2.dart';

void main() {
  testWidgets('filter icon taps without an InkWell hover target', (
    tester,
  ) async {
    TableColumnConfig? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TableView2(
            dataRowHeight: 48,
            headingRowHeight: 48,
            tableHeaderColor: const Color(0xFFE9E9E9),
            headingTextStyle: const TextStyle(color: Color(0xFF334155)),
            listViewConfig: const ListViewConfigModel(
              name: 'employees',
              fixedLeftColumns: 0,
              columns: [
                TableColumnConfig(
                  title: 'Họ tên',
                  key: 'name',
                  width: 180,
                  isFilter: true,
                ),
              ],
            ),
            onConfigUpdated: (_) {},
            onFilter: (column) => tapped = column,
            rows: const [
              DataRowTableView(cells: [Text('Nguyễn Văn An')]),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final filter = find.byType(SvgPicture);
    expect(filter, findsOneWidget);
    expect(
      find.ancestor(of: filter, matching: find.byType(InkWell)),
      findsNothing,
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(filter));
    await tester.pump();

    await tester.tap(filter);
    await tester.pump();
    expect(tapped?.key, 'name');
  });
}
