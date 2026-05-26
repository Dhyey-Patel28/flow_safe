class ExportManifest {
  const ExportManifest({
    required this.appName,
    required this.schemaVersion,
    required this.createdAt,
    required this.exportType,
  });

  final String appName;
  final int schemaVersion;
  final DateTime createdAt;
  final String exportType;
}
