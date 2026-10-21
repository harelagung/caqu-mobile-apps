/// Pure Dart. No Flutter, no sqflite — see `AGENTS.md` §4.
///
/// The icon and colour are stored as raw integers rather than as `IconData` and `Color` so this
/// file stays unit testable without a widget tree. Turning them back into Flutter types is the
/// presentation layer's job.
class Category {
  const Category({
    required this.id,
    required this.nama,
    required this.iconCode,
    required this.colorValue,
    required this.createdAt,
    this.tingkatKebutuhan = 3,
  }) : assert(
         tingkatKebutuhan >= 1 && tingkatKebutuhan <= 5,
         'tingkatKebutuhan must be between 1 and 5',
       );

  final int id;
  final String nama;
  final int iconCode;
  final int colorValue;
  final int createdAt;

  /// 1 (not needed) to 5 (essential). Higher means a lower savings priority, which is why C4 is
  /// a cost criterion in the SAW calculation.
  final int tingkatKebutuhan;

  factory Category.fromDb(Map<String, Object?> row) => Category(
    id: row['id']! as int,
    nama: row['nama']! as String,
    iconCode: row['icon_code']! as int,
    colorValue: row['color_value']! as int,
    createdAt: row['created_at']! as int,
    tingkatKebutuhan: row['tingkat_kebutuhan'] as int? ?? 3,
  );

  Map<String, Object?> toDb() => {
    if (id != 0) 'id': id,
    'nama': nama,
    'icon_code': iconCode,
    'color_value': colorValue,
    'created_at': createdAt,
    'tingkat_kebutuhan': tingkatKebutuhan,
  };

  Category copyWith({
    String? nama,
    int? iconCode,
    int? colorValue,
    int? tingkatKebutuhan,
  }) => Category(
    id: id,
    nama: nama ?? this.nama,
    iconCode: iconCode ?? this.iconCode,
    colorValue: colorValue ?? this.colorValue,
    createdAt: createdAt,
    tingkatKebutuhan: tingkatKebutuhan ?? this.tingkatKebutuhan,
  );
}
