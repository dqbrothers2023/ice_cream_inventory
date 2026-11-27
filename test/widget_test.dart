import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import 'package:ice_cream_inventory/main.dart';

void main() {
  testWidgets('home screen shows inventory and filters flavors', (
    WidgetTester tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance = _FakeSharedPreferencesAsync();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.pumpWidget(const IceCreamInventoryApp());
    await tester.pumpAndSettle();

    expect(find.text('A little sweeter.'), findsOneWidget);
    expect(find.text('Madagascar Vanilla'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Belgian');
    await tester.pumpAndSettle();

    expect(find.text('Belgian Chocolate'), findsOneWidget);
    expect(find.text('Madagascar Vanilla'), findsNothing);

    await tester.tap(find.byTooltip('Edit Belgian Chocolate'));
    await tester.pumpAndSettle();

    final editFields = find.byType(TextFormField);
    expect(
      tester.widget<TextFormField>(editFields.at(0)).controller!.text,
      'Belgian Chocolate',
    );
    await tester.enterText(editFields.at(0), 'Belgian Dark Chocolate');
    await tester.enterText(editFields.at(2), '22.50');
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Belgian Dark Chocolate'), findsOneWidget);
    expect(find.textContaining('\$22.50'), findsOneWidget);
  });
}

base class _FakeSharedPreferencesAsync extends SharedPreferencesAsyncPlatform {
  final Map<String, Object> _values = {};

  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async {
    return _values[key] as String?;
  }

  @override
  Future<void> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    _values[key] = value;
  }

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) async =>
      null;

  @override
  Future<double?> getDouble(
    String key,
    SharedPreferencesOptions options,
  ) async => null;

  @override
  Future<int?> getInt(String key, SharedPreferencesOptions options) async =>
      null;

  @override
  Future<List<String>?> getStringList(
    String key,
    SharedPreferencesOptions options,
  ) async => null;

  @override
  Future<void> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) async {}

  @override
  Future<void> setDouble(
    String key,
    double value,
    SharedPreferencesOptions options,
  ) async {}

  @override
  Future<void> setInt(
    String key,
    int value,
    SharedPreferencesOptions options,
  ) async {}

  @override
  Future<void> setStringList(
    String key,
    List<String> value,
    SharedPreferencesOptions options,
  ) async {}

  @override
  Future<void> clear(
    ClearPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async {
    _values.clear();
  }

  @override
  Future<Map<String, Object>> getPreferences(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async => _values;

  @override
  Future<Set<String>> getKeys(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async => _values.keys.toSet();
}
