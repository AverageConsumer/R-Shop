import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retro_eshop/models/system_model.dart';
import 'package:retro_eshop/services/local_folder_matcher.dart';
import 'package:retro_eshop/services/romm_api_service.dart';
import 'package:retro_eshop/services/romm_platform_matcher.dart';

void main() {
  const systems = SystemModel.supportedSystems;
  final ids = systems.map((s) => s.id);
  final model = systems.singleWhere((s) => s.id == 'switch2');
  final original = RommPlatform.fromJson({
    'id': 42,
    'slug': 'switch',
    'igdb_id': 130,
    'name': 'Nintendo Switch',
  });
  final next = RommPlatform.fromJson({
    'id': 77,
    'slug': 'switch-2',
    'igdb_id': 508,
    'name': 'Nintendo Switch 2',
  });
  Map<String, int> map(List<RommPlatform> platforms) =>
      RommPlatformMatcher.buildKnownPlatforms(ids, platforms);

  test('Switch 2 has its own catalog entry', () {
    expect(model.name, 'Nintendo Switch 2');
    expect(model.releaseYear, 2025);
    expect(model.isZipped, isFalse);
    expect(model.romExtensions, containsAll(['.nsp', '.xci']));
    expect(model.iconName,
        isNot(systems.singleWhere((s) => s.id == 'switch').iconName));
  });

  testWidgets('Switch 2 icon loads from the app bundle', (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: SvgPicture.asset(model.iconAssetPath)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  test('RomM server IDs are independent of order and IGDB IDs', () {
    expect(map([next, original]), {'switch': 42, 'switch2': 77});
    expect(map([original, next]), {'switch': 42, 'switch2': 77});
    expect(map([original]), {'switch': 42});
    expect(map([next]), {'switch2': 77});
  });

  test('Switch 2 works without standard slugs or IGDB metadata', () {
    for (final data in [
      {'slug': 'switch-2'},
      {'slug': 'switch2'},
      {'fs_slug': 'Switch_2'},
      {'fs_slug': 'Nintendo Switch 2'},
      {'name': 'Nintendo Switch 2'},
      {'slug': 'custom', 'igdb_id': 508},
      {'slug': 'switch-2', 'fs_slug': 'switch'},
      {'slug': 'custom', 'fs_slug': 'switch', 'igdb_id': 508},
    ]) {
      expect(
          map([
            RommPlatform.fromJson({'id': 20, ...data})
          ]),
          {'switch2': 20},
          reason: '$data');
    }
    expect(
        map([
          RommPlatform.fromJson(
              {'id': 9, 'slug': 'switch', 'fs_slug': 'switch-2'})
        ]),
        {'switch': 9});
  });

  test('local folders and server aliases keep generations apart', () {
    final custom = RommPlatform.fromJson(
        {'id': 6, 'slug': 'custom', 'fs_slug': 'Horizon', 'igdb_id': 508});
    String? match(String folder) =>
        LocalFolderMatcher.matchFolder(folder, systems, [custom]);
    for (final name in [
      'switch2',
      'Switch-2',
      'SWITCH_2',
      'Nintendo Switch 2',
      'ns2',
      'Horizon'
    ]) {
      expect(match(name), 'switch2', reason: name);
    }
    for (final name in ['switch', 'Nintendo Switch', 'nsp']) {
      expect(match(name), 'switch', reason: name);
    }
    expect(match('switch20'), isNull);
  });
}
