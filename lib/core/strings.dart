/// All user-facing copy lives here. UI code must not invent scattered strings.
abstract final class S {
  static const appName = 'Tikum';
  static const tagline = 'Temukan acara dan kegiatan di kampus.';
  static const appDescription =
      'Dari orang kampus untuk orang kampus. Temukan acara, ikut bergabung, dan bikin acara sendiri.';

  // Auth and onboarding.
  static const loginTitle = 'Selamat datang di Tikum';
  static const loginButton = 'Masuk dengan Google';
  static const loginError = 'Gagal masuk. Coba lagi.';
  static const authError = 'Sesi masuk bermasalah. Coba lagi.';
  static const logout = 'Keluar';
  static const logoutConfirm = 'Yakin ingin keluar dari Tikum?';
  static const completeProfile = 'Lengkapi profil';

  // Navigation and common actions.
  static const navCalendar = 'Kalender';
  static const navMap = 'Peta';
  static const navExplore = 'Jelajah';
  static const navProfile = 'Profil';
  static const cancel = 'Batal';
  static const save = 'Simpan';
  static const savePhoto = 'Simpan foto';
  static const delete = 'Hapus';
  static const close = 'Tutup';
  static const retry = 'Coba lagi';
  static const confirm = 'Ya';
  static const back = 'Kembali';
  static const edit = 'Ubah';
  static const done = 'Selesai';
  static const apply = 'Terapkan';
  static const clear = 'Bersihkan';
  static const loading = 'Memuat...';
  static const search = 'Cari';
  static const searchHint = 'Cari acara atau penyelenggara';
  static const optional = 'Opsional';
  static const required = 'Wajib diisi';

  // Errors.
  static const genericError = 'Terjadi kesalahan. Coba lagi.';
  static const networkError =
      'Tidak bisa terhubung. Periksa koneksi internetmu.';
  static const storageError = 'Gagal mengunggah gambar. Coba lagi.';
  static const studentNumberTaken = 'NIM sudah dipakai di kampus ini.';
  static const eventNotFound = 'Acara tidak ditemukan.';
  static const permissionDenied = 'Izin lokasi tidak diberikan.';
  static const locationUnavailable = 'Lokasi tidak tersedia.';
  static const noHandler = 'Tidak ada aplikasi yang bisa membuka tautan ini.';

  // Profile.
  static const profile = 'Profil';
  static const editProfile = 'Ubah profil';
  static const fullName = 'Nama lengkap';
  static const fullNameHint = 'Nama yang tampil di profilmu';
  static const studentNumber = 'NIM';
  static const studentNumberHint = 'Nomor induk mahasiswa';
  static const campus = 'Kampus';
  static const chooseCampus = 'Pilih kampus';
  static const major = 'Jurusan';
  static const chooseMajor = 'Pilih jurusan';
  static const faculty = 'Fakultas';
  static const facultyHint = 'Tulis nama fakultasmu';
  static const avatar = 'Foto profil';
  static const profileSaved = 'Profil tersimpan.';
  static const photoSaved = 'Foto profil tersimpan.';
  static const profileSaveError = 'Gagal menyimpan profil. Coba lagi.';
  static const noCampus = 'Kampus belum dipilih';
  static const noMajor = 'Jurusan belum dipilih';
  static const noFaculty = 'Fakultas belum diisi';
  static const notFilled = 'Belum diisi';
  static const profileMenu = 'Menu profil';
  static const email = 'Email';
  static const asGuest = 'Sebagai tamu';
  static const asHost = 'Sebagai penyelenggara';
  static const createEvent = 'Buat acara';
  static const noJoinedEvents = 'Kamu belum bergabung ke acara apa pun.';
  static const noHostedEvents = 'Kamu belum membuat acara.';

  // Filters.
  static const filter = 'Filter';
  static const filterTitle = 'Filter acara';
  static const categories = 'Kategori';
  static const campuses = 'Kampus';
  static const majors = 'Jurusan';
  static const allCategories = 'Semua kategori';
  static const allCampuses = 'Semua kampus';
  static const allMajors = 'Semua jurusan';
  static const sort = 'Urutkan';
  static const sortDistance = 'Jarak terdekat';
  static const sortTime = 'Waktu';
  static const sortGuests = 'Jumlah tamu';
  static const dateRange = 'Rentang tanggal';
  static const dateFrom = 'Dari tanggal';
  static const dateTo = 'Sampai tanggal';
  static const clearDates = 'Hapus tanggal';

  // Calendar.
  static const noEventsDay = 'Belum ada acara di hari ini. Yuk cari hari lain!';
  static const noEventsFiltered =
      'Tidak ada acara yang cocok dengan filtermu. Coba longgarkan filter.';
  static const today = 'Hari ini';
  static const tomorrow = 'Besok';

  // Map.
  static const noEventsMap = 'Belum ada acara dengan lokasi di rentang ini.';
  static const openMap = 'Buka peta';
  static const thisWeek = 'Minggu ini';
  static const thisMonth = 'Bulan ini';
  static const nextMonth = 'Bulan depan';
  static const osmAttribution = 'OpenStreetMap contributors';

  // Explore.
  static const noEventsSearch = 'Acara yang kamu cari belum ada.';
  static const loadMore = 'Muat lebih banyak';
  static const noMoreEvents = 'Semua acara sudah ditampilkan.';

  // Event detail.
  static const eventCancelled = 'Dibatalkan';
  static const eventCancelledReason = 'Acara sudah dibatalkan.';
  static const eventEndedReason = 'Acara sudah berakhir.';
  static const registrationClosedReason = 'Pendaftaran sudah ditutup.';
  static const eventFullReason = 'Acara sudah penuh.';
  static const distance = 'Jarak';
  static const joinEvent = 'Ikut acara';
  static const leaveEvent = 'Keluar dari acara';
  static const joinTitle = 'Ikut acara ini?';
  static const leaveTitle = 'Keluar dari acara?';
  static const leaveConfirm = 'Kamu akan keluar dari daftar tamu acara ini.';
  static const message = 'Pesan';
  static const messageHint = 'Tulis pesan untuk penyelenggara (opsional)';
  static const formConsent = 'Saya sudah mengisi semua formulir';
  static const formLink = 'Buka formulir';
  static const formNotCompleted = 'Formulir belum selesai';
  static const formCompleted = 'Formulir sudah selesai';
  static const guestFallback = 'Tamu';
  static const guestList = 'Tamu yang bergabung';
  static const noGuests = 'Belum ada tamu. Jadi yang pertama bergabung!';
  static const joinedSuccess = 'Kamu berhasil bergabung.';
  static const leftSuccess = 'Kamu keluar dari acara.';
  static const joinError = 'Gagal bergabung. Coba lagi.';
  static const leaveError = 'Gagal keluar dari acara. Coba lagi.';
  static const addToCalendar = 'Tambah ke kalender';
  static const directions = 'Petunjuk arah';
  static const registrationDeadline = 'Batas pendaftaran';
  static const schedule = 'Jadwal';
  static const location = 'Lokasi';
  static const description = 'Deskripsi';
  static const hostAlias = 'Penyelenggara';
  static const category = 'Kategori';
  static const targetMajors = 'Target jurusan';
  static const occupancyFull = 'Penuh';
  static const occupancyAlmostFull = 'Hampir penuh';
  static const guestDetails = 'Detail tamu';
  static const kickGuest = 'Keluarkan tamu';
  static const kickConfirm = 'Keluarkan tamu ini dari acara?';
  static const kickSuccess = 'Tamu dikeluarkan.';
  static const kickError = 'Gagal mengeluarkan tamu. Coba lagi.';
  static const editEvent = 'Ubah acara';
  static const deleteEvent = 'Hapus acara';
  static const deleteConfirm =
      'Acara ini akan dihapus permanen beserta daftar tamunya. Lanjutkan?';
  static const deleteSuccess = 'Acara dihapus.';
  static const deleteError = 'Gagal menghapus acara. Coba lagi.';
  static const eventMenu = 'Menu acara';
  static const joinedAt = 'Bergabung pada';

  // Event form.
  static const title = 'Judul acara';
  static const titleHint = 'Contoh: Basket Bareng Fakultas';
  static const descriptionHint = 'Ceritakan acara kamu';
  static const hostAliasHint = 'Contoh: Dari Wisnu, ketua Basket Commun';
  static const locationName = 'Nama lokasi';
  static const locationNameHint = 'Contoh: Lapangan Basket Kampus';
  static const locationDetail = 'Detail lokasi';
  static const locationDetailHint = 'Gedung, lantai, atau ruangan';
  static const pickLocation = 'Pilih titik lokasi';
  static const removeLocation = 'Hapus titik';
  static const startAt = 'Mulai';
  static const endAt = 'Selesai';
  static const startDate = 'Tanggal mulai';
  static const startTime = 'Jam mulai';
  static const endDate = 'Tanggal selesai';
  static const endTime = 'Jam selesai';
  static const time = 'Jam';
  static const startRequired = 'Tanggal dan jam mulai wajib diisi.';
  static const endRequired = 'Tanggal dan jam selesai wajib diisi.';
  static const capacity = 'Kapasitas';
  static const capacityHint = 'Kosongkan jika tidak dibatasi';
  static const formUrl = 'Tautan formulir';
  static const formUrlHint = 'https://...';
  static const requiresForm = 'Wajib isi formulir';
  static const cancelEvent = 'Batalkan acara';
  static const saveEvent = 'Simpan acara';
  static const eventSaved = 'Acara tersimpan.';
  static const eventSaveError = 'Gagal menyimpan acara. Coba lagi.';
  static const poster = 'Poster acara';
  static const uploadPoster = 'Unggah poster';
  static const saveEventFirst = 'Simpan acara dulu untuk mengunggah poster';
  static const posterSaved = 'Poster tersimpan.';
  static const posterError = 'Gagal mengunggah poster. Coba lagi.';
  static const invalidEndTime = 'Waktu selesai harus setelah waktu mulai.';
  static const invalidCapacity = 'Kapasitas harus lebih dari 0.';
  static const invalidFormUrl = 'Isi tautan formulir terlebih dahulu.';
  static const invalidCoordinates = 'Titik lokasi harus lengkap.';
  static const titleRequired = 'Judul acara wajib diisi.';
  static const locationRequired = 'Nama lokasi wajib diisi.';
  static const fullNameRequired = 'Nama lengkap wajib diisi.';
  static const campusRequired = 'Pilih kampus terlebih dahulu.';
  static const notEventHost =
      'Hanya penyelenggara yang bisa mengubah acara ini.';

  // Date and time.
  static const wib = 'WIB';
  static const allDay = 'Sepanjang hari';

  static String joinedCount(int n) => '$n bergabung';
  static String occupancy(int n, int capacity) => '$n/$capacity';
  static String moreEvents(String title, int n) => '$title dan $n lainnya';
}
