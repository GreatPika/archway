import 'package:archway/src/core/plan/reachability_glob.dart';
import 'package:test/test.dart';

void main() {
  test('literal prefix rejection preserves zero-segment globstar matches', () {
    final pattern = ReachabilityGlob('lib/base/**');
    expect(pattern.matches('lib/base'), isTrue);
    expect(pattern.matches('lib/base/deep/a.dart'), isTrue);
    expect(pattern.matches('lib/basement/a.dart'), isFalse);
    expect(pattern.matches('LIB/base/a.dart'), isFalse);
  });

  test('ordinary stars stay in one component and match Unicode text', () {
    final pattern = ReachabilityGlob('lib/**/档*😀.dart');
    expect(pattern.matches('lib/档😀.dart'), isTrue);
    expect(pattern.matches('lib/deep/档案😀.dart'), isTrue);
    expect(pattern.matches('lib/deep/档/😀.dart'), isFalse);
    expect(pattern.matches('lib/deep/档案😀.dart.bak'), isFalse);
  });
}
