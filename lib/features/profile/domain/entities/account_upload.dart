/// Upload values independent of the HTTP client used by the data layer.
class AccountUpload {
  AccountUpload.fromMap(Map<String, dynamic> values)
    : fields = values.entries
          .map((entry) => MapEntry(entry.key, '${entry.value}'))
          .toList();
  final List<MapEntry<String, String>> fields;
  final List<MapEntry<String, AccountUploadFile>> files = [];
}

class AccountUploadFile {
  const AccountUploadFile({required this.bytes, required this.filename});
  final List<int> bytes;
  final String filename;
}
