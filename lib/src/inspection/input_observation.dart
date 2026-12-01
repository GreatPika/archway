import 'dart:convert';

class InputObservation {
  // Original absolute route is factual replay input, independent of URI output.
  final String native;
  final String kind;
  final String observed;
  // Admitted present endpoint or safely expanded terminal-absence endpoint.
  final String? canonical;
  final String? hash;
  final String role;
  final String? project;
  final List<Map<String, String>> symlinkHops;
  InputObservation(
    this.native,
    this.kind,
    this.observed,
    this.canonical,
    this.hash,
    this.role, [
    this.project,
    List<Map<String, String>> symlinkHops = const [],
  ]) : symlinkHops = List.unmodifiable(
         symlinkHops.map((hop) => Map<String, String>.unmodifiable(hop)),
       );
  String get contentIdentity => jsonEncode([kind, canonical, hash]);
  String get identity => jsonEncode([kind, canonical, hash, symlinkHops]);
}
