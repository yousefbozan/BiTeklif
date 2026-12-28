import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

enum FailureKind { offline, unauthorized, signedOut, configuration, server }

class FriendlyFailure {
  const FriendlyFailure(this.kind, this.message);

  final FailureKind kind;
  final String message;
}

/// Turkish text for [error], safe to show to a user: raw server messages,
/// table names and stack traces are never returned.
String friendlyError(Object error, {String? fallback}) =>
    describeError(error, fallback: fallback).message;

FriendlyFailure describeError(Object? error, {String? fallback}) {
  final text = error.toString();

  if (error is StateError) {
    if (error.message.contains('yapılandırması')) {
      return FriendlyFailure(FailureKind.configuration, error.message);
    }
    if (error.message.contains('oturumu bulunamadı') ||
        error.message.contains('oturum bulunamadı')) {
      return const FriendlyFailure(
          FailureKind.signedOut, 'Devam etmek için hesabınıza giriş yapın.');
    }
    if (error.message.contains('yetki')) {
      return FriendlyFailure(FailureKind.unauthorized, error.message);
    }
    return FriendlyFailure(FailureKind.server, error.message);
  }

  if (error is SocketException ||
      error is TimeoutException ||
      error is AuthRetryableFetchException ||
      text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('Failed host lookup') ||
      text.contains('RealtimeSubscribeException')) {
    return const FriendlyFailure(FailureKind.offline,
        'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edip tekrar deneyin.');
  }

  for (final entry in _serverMessages.entries) {
    if (text.contains(entry.key)) return entry.value;
  }

  if (error is PostgrestException) {
    switch (error.code) {
      case '42501':
        return const FriendlyFailure(
            FailureKind.unauthorized, 'Bu işlem için yetkiniz bulunmuyor.');
      case 'PGRST301':
      case 'PGRST303':
      case '401':
        return const FriendlyFailure(FailureKind.signedOut,
            'Oturumunuzun süresi doldu. Lütfen yeniden giriş yapın.');
      case 'PGRST202':
      case 'PGRST204':
      case 'PGRST205':
      case '42883':
      case '42P01':
      case '42703':
        // The migration behind this feature has not been applied yet.
        return const FriendlyFailure(FailureKind.configuration,
            'Beklemede: Bu işlem için sunucu güncellemesi henüz uygulanmadı.');
      case '23503':
        return const FriendlyFailure(FailureKind.server,
            'Bu kayda bağlı işlemler olduğu için işlem tamamlanamadı.');
      case '23505':
        return const FriendlyFailure(
            FailureKind.server, 'Bu kayıt zaten mevcut.');
      case '23514':
      case '22P02':
      case '22003':
        return const FriendlyFailure(FailureKind.server,
            'Girilen bilgiler geçerli değil. Lütfen kontrol edin.');
    }
  }
  if (error is StorageException) {
    if (error.statusCode == '413') {
      return const FriendlyFailure(
          FailureKind.server, 'Dosya boyutu izin verilen sınırı aşıyor.');
    }
    if (error.statusCode == '403' || error.statusCode == '401') {
      return const FriendlyFailure(
          FailureKind.unauthorized, 'Bu dosyaya erişim yetkiniz bulunmuyor.');
    }
    return const FriendlyFailure(
        FailureKind.server, 'Dosya işlemi tamamlanamadı.');
  }
  return FriendlyFailure(FailureKind.server,
      fallback ?? 'İşlem şu anda tamamlanamadı. Lütfen tekrar deneyin.');
}

const _denied = FailureKind.unauthorized;
const _server = FailureKind.server;

/// Exceptions raised on purpose by the RPCs in `supabase/migrations`.
const _serverMessages = <String, FriendlyFailure>{
  'Authentication required': FriendlyFailure(
      FailureKind.signedOut, 'Devam etmek için hesabınıza giriş yapın.'),
  'Quote is not available':
      FriendlyFailure(_server, 'Teklif artık geçerli değil.'),
  'Request is not owned by this user':
      FriendlyFailure(_denied, 'Bu talebe erişim yetkiniz yok.'),
  'Request cannot be submitted':
      FriendlyFailure(_server, 'Bu talep daha önce gönderilmiş.'),
  'Select between 1 and 10 businesses':
      FriendlyFailure(_server, 'En az 1, en fazla 10 işletme seçin.'),
  'Business is not eligible for matching': FriendlyFailure(_server,
      'Seçilen işletmelerden biri şu anda talep kabul etmiyor. Seçiminizi güncelleyin.'),
  'Service request is not accepting quotes':
      FriendlyFailure(_server, 'Bu talep artık teklif kabul etmiyor.'),
  'Business membership required':
      FriendlyFailure(_denied, 'Bu kayıt için işletme yetkisi gerekli.'),
  'Business administrator access required': FriendlyFailure(
      _denied, 'Bu işlem için işletme sahibi veya yöneticisi olmalısınız.'),
  'Working hours are invalid': FriendlyFailure(
      _server, 'Çalışma saatlerinde açılış, kapanıştan önce olmalıdır.'),
  'Mechanic profile not found':
      FriendlyFailure(_denied, 'Hesabınıza bağlı bir usta profili bulunamadı.'),
  'Invalid service-job status transition':
      FriendlyFailure(_server, 'Bu durum geçişi geçerli değil.'),
  'Customer approval is required':
      FriendlyFailure(_server, 'Onarım için müşteri onayı gerekli.'),
  'Customer rejection must be recorded': FriendlyFailure(
      _server, 'Ek iş kapanmadan önce müşterinin kararı gerekli.'),
  'Delivery cannot be confirmed': FriendlyFailure(
      _server, 'Teslim bu aşamada veya bu hesapla onaylanamaz.'),
  'Delivery record not found':
      FriendlyFailure(_server, 'Teslim kaydı bulunamadı.'),
  'Approval is not pending':
      FriendlyFailure(_server, 'Bu onay artık beklemede değil.'),
  'Only delivered service jobs can be reviewed': FriendlyFailure(
      _server, 'Yalnızca teslim edilmiş servis işleri değerlendirilebilir.'),
  'Service job is not owned by this user':
      FriendlyFailure(_denied, 'Bu servis kaydına erişim yetkiniz yok.'),
  'Assigned mechanic is not configured': FriendlyFailure(
      _server, 'Bu işe henüz usta atanmadığı için mesajlaşma başlatılamıyor.'),
  'Service-job membership required':
      FriendlyFailure(_denied, 'Bu servis kaydına erişim yetkiniz yok.'),
  'Conversation membership required':
      FriendlyFailure(_denied, 'Bu görüşmeye erişim yetkiniz yok.'),
  'Valet role required':
      FriendlyFailure(_denied, 'Bu işlem için vale rolü gerekli.'),
  'Valet assignment required':
      FriendlyFailure(_denied, 'Bu vale görevi size atanmamış.'),
  'Valet request is not available': FriendlyFailure(
      _server, 'Bu vale talebi başka bir görevli tarafından alınmış.'),
  'Invalid valet status transition':
      FriendlyFailure(_server, 'Vale görevinin aşaması bu işleme uygun değil.'),
  'Mileage is invalid': FriendlyFailure(
      _server, 'Kilometre geçersiz veya teslim alma kilometresinden düşük.'),
  'Key handover is required':
      FriendlyFailure(_server, 'Teslim alma için anahtar devri onaylanmalı.'),
  'Handover record is not pending':
      FriendlyFailure(_server, 'Bu teslim kaydı zaten onaylanmış.'),
  'Towing provider access required': FriendlyFailure(
      _denied, 'Hesabınız aktif bir çekici işletmesine bağlı değil.'),
  'Towing request is not available':
      FriendlyFailure(_server, 'Bu çekici talebi artık teklif kabul etmiyor.'),
  'An offer is already pending':
      FriendlyFailure(_server, 'Bu talep için bekleyen bir teklifiniz var.'),
  'Offer values are invalid':
      FriendlyFailure(_server, 'Fiyat ve varış süresini kontrol edin.'),
  'Offer is not available':
      FriendlyFailure(_server, 'Teklif artık geçerli değil.'),
  'Accepted towing offer required':
      FriendlyFailure(_denied, 'Bu talepte kabul edilmiş teklifiniz yok.'),
  'Invalid towing status transition':
      FriendlyFailure(_server, 'Çekici aşaması bu işleme uygun değil.'),
  'Vehicle is not owned by this user':
      FriendlyFailure(_denied, 'Bu araca erişim yetkiniz yok.'),
  'Reservation time must be in the future':
      FriendlyFailure(_server, 'Geçmiş bir saat için rezervasyon yapılamaz.'),
  'Reservation slot is not available': FriendlyFailure(
      _server, 'Seçtiğiniz saat dolu. Lütfen başka bir saat seçin.'),
  'Car wash service is not available':
      FriendlyFailure(_server, 'Bu yıkama hizmeti şu anda sunulmuyor.'),
};
