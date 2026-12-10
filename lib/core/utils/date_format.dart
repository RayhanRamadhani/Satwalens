const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatTanggalId(DateTime value) {
  if (value.millisecondsSinceEpoch == 0) return '-';
  final local = value.toLocal();
  final jam = local.hour.toString().padLeft(2, '0');
  final menit = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${_bulan[local.month - 1]} ${local.year}, $jam:$menit';
}
