/// The five labels behind `kategori.tingkat_kebutuhan`. 1 means the category is easiest to cut,
/// 5 means it is essential; the SAW calculator treats this as a cost criterion.
String necessityLabel(int value) => switch (value) {
  1 => 'Tidak dibutuhkan',
  2 => 'Kurang dibutuhkan',
  3 => 'Cukup dibutuhkan',
  4 => 'Dibutuhkan',
  _ => 'Sangat dibutuhkan',
};
