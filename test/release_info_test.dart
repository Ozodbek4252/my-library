import 'package:flutter_test/flutter_test.dart';
import 'package:my_library/data/update/release_info.dart';

Map<String, dynamic> release({
  String tag = 'v1.0.0+2',
  String? body = 'Fix',
  List<Map<String, dynamic>>? assets,
}) =>
    {
      'tag_name': tag,
      'body': body,
      'assets': assets ??
          [
            {
              'name': 'app.apk',
              'browser_download_url': 'https://x/app.apk',
              'size': 4,
            },
          ],
    };

void main() {
  test('reads version, build, notes and APK link from a release', () {
    final r = ReleaseInfo.tryParse(release())!;
    expect(r.versionName, '1.0.0');
    expect(r.build, 2);
    expect(r.notes, 'Fix');
    expect(r.apkUrl, Uri.parse('https://x/app.apk'));
    expect(r.size, 4);
  });

  test('a missing body becomes empty notes', () {
    expect(ReleaseInfo.tryParse(release(body: null))!.notes, '');
  });

  test('a tag without a build number gives null', () {
    expect(ReleaseInfo.tryParse(release(tag: 'latest')), isNull);
    expect(ReleaseInfo.tryParse(release(tag: 'v1.0.0')), isNull);
  });

  test('a release with no APK asset gives null', () {
    final json = release(assets: [
      {'name': 'notes.txt', 'browser_download_url': 'https://x/n.txt'},
    ]);
    expect(ReleaseInfo.tryParse(json), isNull);
  });

  test('isNewerThan compares build numbers only', () {
    final r = ReleaseInfo.tryParse(release())!;
    expect(r.isNewerThan(1), isTrue);
    expect(r.isNewerThan(2), isFalse);
    expect(r.isNewerThan(3), isFalse);
  });
}
