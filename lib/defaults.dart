import 'models.dart';

/// Kategori bawaan (bisa diubah, ditambah, atau dihapus oleh pengguna).
List<Category> defaultCategories() {
  final e = TxType.expense;
  final i = TxType.income;
  final list = <List<dynamic>>[
    // ---- Pengeluaran ----
    ['c_makan', 'Makan & Minum', e, 'restaurant', 0xFFEA580C],
    ['c_jajan', 'Jajan & Camilan', e, 'fastfood', 0xFFF59E0B],
    ['c_kopi', 'Kopi & Minuman', e, 'coffee', 0xFF8B5E34],
    ['c_dapur', 'Belanja Dapur', e, 'grocery', 0xFF65A30D],
    ['c_transport', 'Transportasi Umum', e, 'bus', 0xFF0284C7],
    ['c_bensin', 'Bensin', e, 'gas', 0xFFE5484D],
    ['c_ojol', 'Ojek Online', e, 'motor', 0xFF16A34A],
    ['c_parkir', 'Parkir & Tol', e, 'parking', 0xFF475569],
    ['c_servis', 'Servis Kendaraan', e, 'build', 0xFF78716C],
    ['c_kos', 'Kos / Kontrakan', e, 'home', 0xFF6366F1],
    ['c_listrik', 'Listrik / Token', e, 'bolt', 0xFFF2B33D],
    ['c_air', 'Air / Galon', e, 'water', 0xFF0891B2],
    ['c_kuliah', 'Kuliah / Sekolah', e, 'school', 0xFF0E8F6E],
    ['c_buku', 'Buku & Alat Tulis', e, 'book', 0xFF0D9488],
    ['c_print', 'Fotokopi & Print', e, 'print', 0xFF475569],
    ['c_pulsa', 'Pulsa & Kuota', e, 'phone', 0xFF3B82F6],
    ['c_wifi', 'Internet / WiFi', e, 'wifi', 0xFF0284C7],
    ['c_belanja', 'Belanja Online', e, 'bag', 0xFFDB2777],
    ['c_pakaian', 'Pakaian & Sepatu', e, 'cloth', 0xFFC026D3],
    ['c_rawat', 'Perawatan Diri', e, 'spa', 0xFFDB2777],
    ['c_nongkrong', 'Hiburan & Nongkrong', e, 'movie', 0xFF9333EA],
    ['c_game', 'Game & Top Up', e, 'game', 0xFF6366F1],
    ['c_langganan', 'Langganan Digital', e, 'subs', 0xFFE5484D],
    ['c_liburan', 'Liburan & Wisata', e, 'flight', 0xFF0891B2],
    ['c_sehat', 'Kesehatan & Obat', e, 'hospital', 0xFFE5484D],
    ['c_olahraga', 'Olahraga', e, 'fitness', 0xFF16A34A],
    ['c_sedekah', 'Sedekah / Zakat / Infaq', e, 'charity', 0xFF0E8F6E],
    ['c_kado', 'Hadiah & Kado', e, 'gift', 0xFFDB2777],
    ['c_keluarga', 'Keluarga', e, 'family', 0xFFEA580C],
    ['c_pacar', 'Pasangan', e, 'love', 0xFFE5484D],
    ['c_peliharaan', 'Hewan Peliharaan', e, 'pets', 0xFF8B5E34],
    ['c_anak', 'Kebutuhan Anak', e, 'child', 0xFFF59E0B],
    ['c_laundry', 'Laundry', e, 'laundry', 0xFF0284C7],
    ['c_cukur', 'Potong Rambut / Salon', e, 'cut', 0xFF78716C],
    ['c_kebersihan', 'Kebersihan & Rumah Tangga', e, 'clean', 0xFF0D9488],
    ['c_elektronik', 'Elektronik & Gadget', e, 'laptop', 0xFF475569],
    ['c_tagihan', 'Tagihan', e, 'receipt', 0xFF6366F1],
    ['c_cicilan', 'Cicilan / PayLater', e, 'card', 0xFFC026D3],
    ['c_asuransi', 'Asuransi / BPJS', e, 'security', 0xFF0E8F6E],
    ['c_acara', 'Acara & Kondangan', e, 'party', 0xFFF2B33D],
    ['c_admin', 'Biaya Admin & Pajak', e, 'quote', 0xFF78716C],
    ['c_bayarutang', 'Bayar Utang', e, 'undo', 0xFF475569],
    ['c_pinjamkan', 'Memberi Pinjaman', e, 'people', 0xFF9333EA],
    ['c_lainnya_out', 'Lain-lain', e, 'more', 0xFF78716C],
    // ---- Pemasukan ----
    ['c_saku', 'Uang Saku', i, 'wallet', 0xFF0E8F6E],
    ['c_kiriman', 'Kiriman Keluarga', i, 'family', 0xFF16A34A],
    ['c_gaji', 'Gaji', i, 'payments', 0xFF0D9488],
    ['c_parttime', 'Kerja Part-time', i, 'work', 0xFF3B82F6],
    ['c_freelance', 'Freelance / Proyek', i, 'computer', 0xFF6366F1],
    ['c_lomba', 'Hadiah Lomba', i, 'trophy', 0xFFF2B33D],
    ['c_beasiswa', 'Beasiswa', i, 'school', 0xFF0284C7],
    ['c_bonus', 'Bonus & THR', i, 'star', 0xFFF59E0B],
    ['c_jualan', 'Jualan / Usaha', i, 'store', 0xFFEA580C],
    ['c_investasi', 'Investasi & Bunga', i, 'trend', 0xFF16A34A],
    ['c_angpao', 'Hadiah / Angpao', i, 'redeem', 0xFFE5484D],
    ['c_cashback', 'Cashback & Refund', i, 'sell', 0xFF9333EA],
    ['c_jualbarang', 'Jual Barang Bekas', i, 'money', 0xFF8B5E34],
    ['c_pinjamandapat', 'Pinjaman Diterima', i, 'people', 0xFF475569],
    ['c_piutangkembali', 'Pelunasan Piutang', i, 'undo', 0xFF0D9488],
    ['c_lainnya_in', 'Lain-lain', i, 'more', 0xFF78716C],
  ];
  return list
      .map((r) => Category(
            id: r[0] as String,
            name: r[1] as String,
            type: r[2] as TxType,
            icon: r[3] as String,
            color: r[4] as int,
          ))
      .toList();
}

/// Pilihan dompet saat pertama kali membuka aplikasi.
class WalletPreset {
  final String name;
  final String icon;
  final int color;
  final bool selected;
  const WalletPreset(this.name, this.icon, this.color, [this.selected = false]);
}

const walletPresets = <WalletPreset>[
  WalletPreset('Tunai', 'money', 0xFF16A34A, true),
  WalletPreset('DANA', 'smartphone', 0xFF0284C7, true),
  WalletPreset('ShopeePay', 'bag', 0xFFEA580C, true),
  WalletPreset('GoPay', 'smartphone', 0xFF0D9488),
  WalletPreset('OVO', 'smartphone', 0xFF9333EA),
  WalletPreset('LinkAja', 'smartphone', 0xFFE5484D),
  WalletPreset('Bank BRI', 'bank', 0xFF3B82F6),
  WalletPreset('Bank BCA', 'bank', 0xFF0284C7),
  WalletPreset('Bank Mandiri', 'bank', 0xFFF2B33D),
  WalletPreset('Bank BNI', 'bank', 0xFFEA580C),
  WalletPreset('Bank Jago', 'bank', 0xFFF59E0B),
  WalletPreset('SeaBank', 'bank', 0xFFEA580C),
];

const kDebtCatHutangIn = 'c_pinjamandapat';
const kDebtCatHutangPay = 'c_bayarutang';
const kDebtCatPiutangOut = 'c_pinjamkan';
const kDebtCatPiutangBack = 'c_piutangkembali';
