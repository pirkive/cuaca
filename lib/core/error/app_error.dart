enum AppErrorType {
  network,
  timeout,
  notFound,
  rateLimited,
  server,
  invalidData,
  locationPermissionDenied,
  locationPermissionPermanentlyDenied,
  locationServiceDisabled,
  locationNotFound,
  database,
  unknown,
}

class AppError implements Exception {
  final AppErrorType type;
  final String message;
  final int? statusCode;
  final Duration? retryAfter;
  final Object? cause;

  const AppError({
    required this.type,
    required this.message,
    this.statusCode,
    this.retryAfter,
    this.cause,
  });

  factory AppError.network([Object? cause]) => AppError(
    type: AppErrorType.network,
    message: 'Tidak ada koneksi internet. Periksa jaringanmu lalu coba lagi.',
    cause: cause,
  );

  factory AppError.timeout([Object? cause]) => AppError(
    type: AppErrorType.timeout,
    message: 'Koneksi habis waktu. Sinyal sedang lambat.',
    cause: cause,
  );

  factory AppError.notFound([String? customMessage]) => AppError(
    type: AppErrorType.notFound,
    message:
        customMessage ??
        'Data BMKG untuk kelurahan ini belum tersedia, pilih lokasi lain.',
    statusCode: 404,
  );

  factory AppError.rateLimited({Duration? retryAfter}) => AppError(
    type: AppErrorType.rateLimited,
    message: 'Server BMKG sedang sibuk, menampilkan data terakhir.',
    statusCode: 429,
    retryAfter: retryAfter,
  );

  factory AppError.server([int? code, Object? cause]) => AppError(
    type: AppErrorType.server,
    message: 'Server BMKG sedang mengalami gangguan. Coba beberapa saat lagi.',
    statusCode: code ?? 500,
    cause: cause,
  );

  factory AppError.invalidData([Object? cause]) => AppError(
    type: AppErrorType.invalidData,
    message: 'Format data dari server tidak sesuai.',
    cause: cause,
  );

  factory AppError.database([Object? cause]) => AppError(
    type: AppErrorType.database,
    message: 'Gagal membaca data lokasi dari penyimpanan lokal.',
    cause: cause,
  );

  @override
  String toString() => 'AppError($type, code: $statusCode, message: $message)';
}
