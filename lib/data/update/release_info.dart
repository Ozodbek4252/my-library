/// One published build, read from a GitHub release.
///
/// The tag looks like `v1.0.0+2`: the version name, then the build number.
/// Only the build number decides if a release is newer.
class ReleaseInfo {
  const ReleaseInfo({
    required this.versionName,
    required this.build,
    required this.notes,
    required this.apkUrl,
    this.size = 0,
  });

  final String versionName;
  final int build;
  final String notes;
  final Uri apkUrl;

  /// Size of the APK in bytes, or 0 when GitHub did not say.
  final int size;

  static final _tag = RegExp(r'^v?(\d+\.\d+\.\d+)\+(\d+)$');

  /// Returns null when the release cannot be installed: a tag in another
  /// format, or no `.apk` file attached.
  static ReleaseInfo? tryParse(Map<String, dynamic> json) {
    final match = _tag.firstMatch('${json['tag_name'] ?? ''}');
    if (match == null) return null;

    final assets = json['assets'];
    if (assets is! List) return null;
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = '${asset['name'] ?? ''}';
      final url = Uri.tryParse('${asset['browser_download_url'] ?? ''}');
      if (name.endsWith('.apk') && url != null && url.hasScheme) {
        return ReleaseInfo(
          versionName: match.group(1)!,
          build: int.parse(match.group(2)!),
          notes: '${json['body'] ?? ''}',
          apkUrl: url,
          size: asset['size'] is int ? asset['size'] as int : 0,
        );
      }
    }
    return null;
  }

  bool isNewerThan(int installedBuild) => build > installedBuild;
}
