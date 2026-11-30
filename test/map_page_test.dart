// Flutter 3.38 still provides Material through this import.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:seoul_safety_map/core/seoul_api.dart';
import 'package:seoul_safety_map/features/map/map_page.dart';
import 'package:seoul_safety_map/features/map/map_vm.dart';
import 'package:seoul_safety_map/features/map/models.dart';

const cityHall = LatLng(37.5665, 126.9780);
const wolgok = LatLng(37.601, 127.040);

class _TestMapVm extends MapVm {
  _TestMapVm() : super(api: SeoulOpenApi(apiKey: 'unused'));

  @override
  Future<void> initAndLoad() async {}
}

PoiItem _toilet(String id, String title, LatLng point) {
  return PoiItem(
    id: id,
    type: PoiType.toilet,
    point: point,
    title: title,
    address: null,
    district: null,
    extra: null,
  );
}

Future<void> _openNearest(
  WidgetTester tester,
  MapVm vm,
  LatLng mapCenter,
) async {
  await tester.pumpWidget(MaterialApp(home: MapPage(vm: vm)));
  final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
  map.mapController!.move(mapCenter, 13);
  await tester.pump();
  await tester.tap(find.byTooltip('가까운 안전시설'));
  await tester.pumpAndSettle();
}

void main() {
  late _TestMapVm vm;

  setUp(() {
    vm = _TestMapVm()
      ..toilet = [
        _toilet('city-hall', '시청 화장실', cityHall),
        _toilet('wolgok', '월곡 화장실', wolgok),
      ];
  });
  tearDown(() => vm.dispose());

  testWidgets('nearest makes the panned map center available without GPS', (
    tester,
  ) async {
    await _openNearest(tester, vm, wolgok);

    expect(find.text('지도 중심에서 가까운 안전시설'), findsOneWidget);
    final first = find.widgetWithText(ListTile, '월곡 화장실');
    final second = find.widgetWithText(ListTile, '시청 화장실');
    expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(second).dy));
    expect(
      find.descendant(of: first, matching: find.text('0m')),
      findsOneWidget,
    );
  });

  testWidgets('nearest keeps an in-Seoul device location as its origin', (
    tester,
  ) async {
    vm.myLocation = cityHall;
    await _openNearest(tester, vm, wolgok);

    expect(find.text('현재 위치에서 가까운 안전시설'), findsOneWidget);
    final first = find.widgetWithText(ListTile, '시청 화장실');
    final second = find.widgetWithText(ListTile, '월곡 화장실');
    expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(second).dy));
  });

  testWidgets('nearest asks for a Seoul map center when both are outside', (
    tester,
  ) async {
    const busan = LatLng(35.1796, 129.0756);
    vm.myLocation = busan;
    await _openNearest(tester, vm, busan);

    expect(find.text('지도를 서울로 옮기거나 구를 추가해 주세요.'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
