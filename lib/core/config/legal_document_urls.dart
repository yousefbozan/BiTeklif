/// Canonical legal-document links supplied with --dart-define-from-file.
class LegalDocumentUrls {
  const LegalDocumentUrls._();

  static const termsOfUse = String.fromEnvironment('TERMS_OF_USE_URL');
  static const kvkkNotice = String.fromEnvironment('KVKK_NOTICE_URL');
  static const privacyPolicy = String.fromEnvironment('PRIVACY_POLICY_URL');

  static String? optional(String value) =>
      value.trim().isEmpty ? null : value.trim();
}
