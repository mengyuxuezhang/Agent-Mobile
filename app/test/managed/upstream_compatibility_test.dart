import 'package:dsh_app/managed/brand.dart';
import 'package:dsh_app/state/hosts_state.dart';
import 'package:dsh_app/state/onboarding_state.dart';
import 'package:dsh_app/ui/onboarding/onboarding_flow.dart';
import 'package:dsh_app/ui/shell/root_gate.dart';
import 'package:dsh_app/update/release.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:flutter_test/flutter_test.dart';

import '../onboarding/local_optional_support.dart' show missingStatus, stoppedStatus;

void main() {
  test('managed installs and upgrades never redirect to upstream distribution channels', () {
    const prefs = OnboardingPrefs(loaded: true, welcomeSeen: true);
    final fresh = initialOnboardingStep(status: missingStatus, hasApiKey: false, prefs: prefs);
    final upgraded = initialOnboardingStep(
      status: stoppedStatus,
      hasApiKey: false,
      hasCustomProvider: true,
      prefs: prefs,
    );
    if (ManagedBrand.isConfigured) {
      expect(fresh, OnboardingStep.runtime);
      expect(upgraded, isNull);
    } else {
      expect(fresh, OnboardingStep.officialChannels);
      expect(upgraded, OnboardingStep.officialChannels);
    }
  });

  test('a saved desktop pairing stays distinct from an upstream computer with the same id', () {
    final restored = HostRef.decode('{"kind":"desktop","id":"office","name":"Office PC"}');
    const computer = HostRef.computer('office');
    expect(restored, const HostRef.desktop('office'));
    expect(restored.name, 'Office PC');
    expect(HostRef.decode(restored.encode()).name, 'Office PC');
    expect(HostRef.decode(computer.encode()), computer);
    expect({restored, computer}, hasLength(2));
  });

  test('only the configured HTTPS project feed can supply update metadata', () {
    const raw = String.fromEnvironment('AGENT_UPDATE_FEED');
    final uri = Uri.tryParse(raw);
    final sources = defaultUpdateSources();
    expect(sources.useGithubApi, isFalse);
    expect(sources.channel, isNull);
    expect(sources.mirrors, isEmpty);
    final endpoints = sources.metadataEndpoints(preferred: 'github');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      expect(endpoints, isEmpty);
    } else {
      expect(endpoints.single.url, uri);
      expect(endpoints.single.kind, EndpointKind.manifest);
    }
  });

  test('the project manifest keeps the Android download route, build number and checksum', () {
    final route = Uri.https('example.invalid', '/api/client/android-download/office/file');
    final digest = 'ab' * 32;
    final release = parseUpdateManifest({
      'schema': 1,
      'version': '0.1.13+12242253',
      'tag': 'v0.1.13',
      'assets': {
        'arm64': {'name': 'android-arm64.apk', 'url': route.toString(), 'size': 1234, 'sha256': digest},
      },
    });
    final asset = release.apkFor(ApkFlavor.arm64)!;
    expect(release.version.toString(), '0.1.13+12242253');
    expect(asset.sha256, digest);
    expect(asset.size, 1234);
    final request = defaultUpdateSources().downloadUrls([asset.url]).single;
    expect(request.url, route);
    expect(request.headers, isEmpty);
  });
}
