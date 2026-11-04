# SAW — Prioritas Penghematan Kategori

Decision-support feature added for the final project *Sistem Pendukung Keputusan Penentuan
Prioritas Penghematan Kategori Pengeluaran Karyawan Dealer Honda Motor Duta Victory Raya Karawang
Menggunakan Metode Simple Additive Weighting (SAW)*.

## 1. Decision problem

| Element | Definition |
|---|---|
| Alternatives (A) | Expense categories with at least one expense in the selected month |
| Criteria (C) | C1–C4 below |
| Period | One calendar month; C2 compares it with the preceding calendar month |
| Output | Categories ranked by savings priority, highest `V` first |

## 2. Criteria and weights

The weights come from a 14-respondent questionnaire. Each statement used a five-point Likert
scale (`Sangat tidak setuju` = 1 … `Sangat setuju` = 5). A criterion's weight is its total score
divided by the sum of all four totals.

| Code | Criterion | Questionnaire statement | Direction | Score | Weight |
|---|---|---|---|---|---|
| C1 | Porsi terhadap total pengeluaran bulan berjalan | "Saya akan mulai berhemat dari pengeluaran dengan jumlah terbesar." | Benefit | 57 | 0.2651 |
| C2 | Kenaikan nominal dibanding bulan sebelumnya | "Saya akan mulai berhemat dari pengeluaran yang meningkat dibanding bulan lalu." | Benefit | 53 | 0.2465 |
| C3 | Frekuensi transaksi | "Saya akan mulai berhemat dari pengeluaran yang paling sering saya lakukan." | Benefit | 52 | 0.2419 |
| C4 | Tingkat kebutuhan kategori (1–5) | "Saya akan mulai berhemat dari pengeluaran yang sebenarnya kurang saya butuhkan." | Cost | 53 | 0.2465 |
| | **Total** | | | **215** | **1.0000** |

### Why Likert means, not the forced-choice item

The questionnaire also asked respondents to pick one first action. Seven of fourteen (50%) chose
"sebenarnya kurang saya butuhkan". That item measures a forced first choice; the four Likert items
measure each consideration independently. The Likert mean is used because it uses all fourteen
responses for all four criteria and is the common weighting method in SAW work. The forced-choice
result is recorded as a descriptive finding, not as the weight vector. If the examiner requires
C4 to dominate, the alternative vector from the forced choice is C1 0.1429, C2 0.1429, C3 0.2143,
C4 0.5000. Do not mix the two methods.

## 3. Decision matrix

For category `i` in the selected month:

| Code | Raw value `x` | Source |
|---|---|---|
| C1 | `total_i / total_month` | `transaksi` aggregate |
| C2 | `max(0, total_i_now − total_i_prev)` | `transaksi` aggregate for two months |
| C3 | `count_i_now` | `transaksi` aggregate |
| C4 | `tingkat_kebutuhan_i` (1–5) | `kategori.tingkat_kebutuhan`, user input |

`total_month` is the sum of all expense rows in the selected month, including uncategorised
rows. A category with no expense in the selected month is not an alternative.

C2 is zero for every category when the preceding month has no expense row at all. A category
that did not exist in the preceding month has `total_i_prev = 0`, so its whole current total
counts as an increase.

## 4. Normalisation and score

`i` indexes the categories (alternatives), `j` indexes the criteria, and `n` is the number of
categories with an expense in the selected month. `x_ij` is the raw value, `max_i(x_ij)` and
`min_i(x_ij)` are the maximum and minimum over all categories for criterion `j`, `r_ij` is the
normalised value, `w_j = skor_j / 215` is the weight, and `V_i` is the final score.

```
benefit: r_ij = x_ij / max_i(x_ij)
cost:    r_ij = min_i(x_ij) / x_ij
score:   V_i  = Σ_j w_j × r_ij
```

When a benefit criterion's maximum is zero, every `r` for that criterion is zero. C4 values are
at least 1, so its denominator is never zero.

Ranking is descending `V`. Ties are broken by current total descending, then by category name.
`V` is in `[0, 1]` because every `r` is in `[0, 1]` and the weights sum to 1.

The full variable table and a two-category worked example are in `docs/LAPORAN.md` §3.4.

### Porsi vs nominal

With benefit normalisation, using the share instead of the nominal total produces the same
normalised value and the same ranking:

```
x_i = total_i / T,  max(x) = max(total) / T
r_i = x_i / max(x) = total_i / max(total)
```

`T` cancels. The share is used because the raw table is easier to read and compare across months;
it does not change the decision.

## 5. Edge cases

| Case | Behaviour |
|---|---|
| No expense in the selected month | Empty state; no ranking |
| Category has no expense this month | Not an alternative |
| Uncategorised expense | Alternative named "Tanpa Kategori", necessity 3 |
| No expense last month | C2 = 0 for every alternative; UI says so |
| One alternative only | It ranks first; `V` still computed |
| Deleted category | Its transactions become uncategorised and join that alternative |

## 6. Flow

```
transaksi + kategori
        │  PriorityRepository.loadMonth(month)
        ▼
SawAlternative[] + totalMonth + hasPreviousMonthData
        │  SawCalculator.calculate(...)
        ▼
SawResult[] (raw, normalised, score, rank)
        │
        ▼
PriorityScreen
```

`domain/` is pure Dart, so the calculator is tested without a database or widget tree.

## 7. Demo dataset

The 90 sample transactions are applied only with `--dart-define=CAQU_DEMO_DATA=true`: 30 rows in
the running month and 30 in each of the two previous months. Each month has one Rp 5.000.000
salary and about Rp 4.3 million of expenses. They are the simulation dataset used in the course
report, not data that ships in a default install.

For the running month, the demo data ranks as follows. The weights are the Likert weights in §2.

| Rank | Category | Score |
|---|---|---|
| 1 | Tagihan | 0.6068 |
| 2 | Makanan | 0.6056 |
| 3 | Tempat Tinggal | 0.3662 |
| 4 | Transport | 0.3644 |
| 5 | Hiburan | 0.3465 |
| 6 | Belanja | 0.3171 |
| 7 | Kesehatan | 0.2732 |
| 8 | Cicilan | 0.2590 |
| 9 | Kebutuhan Keluarga | 0.2514 |
| 10 | Lainnya | 0.2209 |
| 11 | Pendidikan | 0.2062 |

## 8. Limitations

- 14 respondents is a small sample; validity and reliability testing should be reported as a
  limitation.
- The weights are fixed at build time. There is no in-app weight editor in this version.
- C4 is a self-assessment per category. It is not derived from transaction data.
- C1 (share), C2 (increase) and C3 (frequency) are correlated because all three come from the
  same spending record. The ranking should be read as decision support, not as a prediction.
