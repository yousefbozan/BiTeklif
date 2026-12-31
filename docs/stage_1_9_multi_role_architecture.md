# SanAİ360 — Aşama 1.9: Çoklu Rol, İşletme Üyeliği ve Yetki Mimarisi Planı

> **Durum:** Tasarım ve Taslak Migration/RPC Planı (Kod silme/refactor yapılmadı)  
> **Kapsam:** `profiles`, `user_roles`, `business_members`, `business_invitations` ve çoklu rol (`customer`, `mechanic`, `valet`, `business`, `tow_truck`) geçiş tasarımı.

---

## 1. Mevcut Şema ve RLS Envanteri (`202612180001`–`006`, `202612250001`, `202612270001`)

| Tablo / Fonksiyon | Mevcut Durum | Güvenlik / Kısıt | Eksik / Açık Nokta |
| :--- | :--- | :--- | :--- |
| `public.profiles` | `id`, `email`, `first_name`, `last_name`, `phone`, `phone_verified_at`, `avatar_path` | İstemci yalnız `select` ve `(first_name, last_name, phone, avatar_path)` `update` yapabilir. | Oturum kapatmadan aktif rol ve aktif işletme bağlamını tutacak sunucu kontrollü alan (`active_role`, `active_business_id`) yok. |
| `public.user_roles` | `role in ('customer', 'support', 'platform_admin')` | İstemciye yalnızca `select` açık; `insert/update/delete` kapalı. Signup'ta `customer` otomatik atanır. | `mechanic`, `valet`, `business`, `tow_truck` rolleri `CHECK` kısıtında yok; onaylı başvuru/doğrulama akışı yok. |
| `public.businesses` & `business_private_details` | `status in ('pending','active','suspended','rejected')`, `create_business(...)` RPC | İstemci doğrudan yazamaz; `business_private_details` yalnız `owner`/`admin` tarafından okunur. | İşletme türü/yetkisi (`workshop`, `car_wash`, `towing`, `valet_fleet`) ayrımı yok. |
| `public.business_members` | `role in ('owner','admin','mechanic','staff')`, `status in ('invited','active','suspended')`, `expires_at`, `invitation_cancelled_at` | `invite_business_member`, `accept_business_invitation`, `cancel_business_invitation` RPC'leri ile yönetilir. | Üye askıya alma/çıkarma (`suspend/remove`), `valet`/`tow_truck` personel rolleri ve sahiplik devri RPC'si yok. |
| `public.is_business_member` & `has_app_role` | `SECURITY DEFINER`, `set search_path = ''`, `status = 'active'` kontrolü | RLS politikalarında güvenli şekilde kullanılıyor. | Aktif rol bağlamına göre UI yönlendirmesi ve işletme bazlı yetki kontrolü için ek yardımcı RPC'ler gerekiyor. |

---

## 2. Çoklu Rol ve İzin Matrisi

Bir kullanıcı aynı `auth.users.id` altında birden fazla role ve birden fazla işletme üyeliğine sahip olabilir (`user_roles` + `business_members`). **İstemci hiçbir zaman kendi rolünü veya `active_role` değerini doğrudan tablo `UPDATE` ile değiştiremez.**

| Rol | Atanma / Onay Yöntemi | Müşteri Verisi (`vehicles`, `service_requests`) | İşletme / Teklif / İş Emri (`service_quotes`, `service_jobs`) | Vale / Çekici Akışı (`inspection_valet`, `towing`) | İşletme Yönetimi (`invite`, `cancel`, `suspend`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`customer`** | Signup trigger (`handle_new_auth_user`) | Kendi araç/talep/bakım verisi (Tam CRUD / RPC) | Yalnız kendi talebine gelen teklifi okuma ve `accept_service_quote` | Kendi talebini oluşturma ve okuma | Yok |
| **`mechanic`** | `mechanic_profiles` + `business_members(role='mechanic')` veya platform onayı | Yok (yalnız eşleşen talep özeti) | Eşleşen taleplere teklif, iş emri ilerletme (`advance_service_job`) | Yok | Yok |
| **`business`** (`owner` / `admin` / `staff`) | `create_business` (`owner`) veya `invite_business_member` + `accept` | Yok | `owner`/`admin`: teklif & iş emri; `staff`: salt-okunur / sınırlı operasyon | İşletme filo ataması (planlı) | `owner`: `admin/mechanic/staff` davet & iptal; `admin`: `mechanic/staff` davet & iptal |
| **`valet`** | Platform/işletme doğrulaması + `user_roles` / `business_members` | Yok | Yok (yalnız atanan işin teslimat özeti) | Atanan vale görevini görüntüleme, teslim/iade RPC'si (planlı) | Yok |
| **`tow_truck`** | `towing_providers` + işletme/platform onayı | Yok | Yok | Çekici talebi görme ve `towing_offers` teklifi verme | İşletme `owner`/`admin` ise sürücü daveti |

---

## 3. Oturum Kapatmadan Aktif Rol Değiştirme Tasarımı

1. **Veri Modeli:** `public.profiles` tablosuna `active_role text not null default 'customer'` ve `active_business_id uuid references public.businesses(id) on delete set null` kolonları eklenir. Bu kolonlar için `authenticated` rolüne **kesinlikle `UPDATE` kolonu yetkisi verilmez**.
2. **Sunucu Doğrulamalı RPC (`switch_active_role(p_role text, p_business_id uuid default null)`):**
   * `auth.uid() is null` ise hata fırlatır.
   * `p_role = 'customer'` ise `user_roles` içinde `'customer'` varlığını doğrular, `active_business_id = null` yapar.
   * `p_role in ('mechanic', 'valet', 'tow_truck')` ise hem `user_roles` hem ilgili onaylı profil/üyelik kaydını doğrular.
   * `p_role = 'business'` ise `p_business_id` zorunludur ve `is_business_member(p_business_id, array['owner', 'admin', 'mechanic', 'staff'])` ile `businesses.status = 'active'` kontrolü yapılır.
   * Doğrulama başarısızsa hata (`42501` / `P0001`) döner; sahte rol/üyelik yükseltmesi DB katmanında engellenir.
3. **İstemci Entegrasyonu:** Flutter tarafında oturum kapatmadan rol değiştirildiğinde `switch_active_role` RPC'si çağrılır; başarılı olursa profil/rol provider'ı yenilenir ve ilgili modül yönlendirmesi açılır (RLS yine her sorguda `auth.uid()` + gerçek üyelik/rol tablolarını kontrol etmeye devam eder; `active_role` yalnızca UI bağlamıdır, tek başına yetki kaynağı değildir).

---

## 4. Taslak Migration ve RPC Planı (Aşama 1.9 Uygulama Sırası)

1. **Migration A — Rol ve Profil Bağlamı:**
   * `user_roles.role` `CHECK` kısıtını `('customer', 'mechanic', 'valet', 'business', 'tow_truck', 'support', 'platform_admin')` olarak genişlet.
   * `profiles.active_role` ve `profiles.active_business_id` kolonlarını ekle (client `UPDATE` yetkisi olmadan).
   * `business_members.role` kısıtına gerekirse `'valet'` / `'driver'` ekle.
2. **Migration B — Çoklu Rol & Üyelik RPC'leri (`SECURITY DEFINER`, `set search_path = ''`):**
   * `switch_active_role(p_role text, p_business_id uuid default null)`
   * `get_my_role_contexts()` (kullanıcının sahip olduğu roller + aktif işletme üyeliklerini tek seferde güvenli döner)
   * `suspend_business_member(p_business_id uuid, p_user_id uuid)` ve `remove_business_member(p_business_id uuid, p_user_id uuid)` (`owner` kendi dışındaki `admin/mechanic/staff` üyeleri yönetir; son `owner` silinemez)
   * `request_partner_role_onboarding(...)` (kullanıcı kendi kendine rol atayamaz; `'pending'` başvuru kaydı açar, onay yalnız `platform_admin` / `service_role` tarafından yapılır).
3. **pgTAP Test Genişletmesi:**
   * `profiles.active_role` doğrudan `UPDATE` denemesinin `42501` ile reddedilmesi.
   * Yetkisiz kullanıcının `switch_active_role('business', other_business_id)` veya `user_roles` `INSERT` ile rol yükseltme denemesinin reddedilmesi.
   * Süresi dolmuş/iptal edilmiş `business_members` davetinin `accept_business_invitation` ile kabul edilememesi.

---

## 5. Açık Riskler ve Eksik RPC İhtiyaçları

* **`reject_service_quote` RPC eksikliği:** `service_quotes` üzerinde `update` yetkisi `authenticated` rolünden kaldırıldığı için müşterinin teklif reddetme akışı (`ServiceRequestRepository.rejectOffer`) sunucu RPC'si yazılana kadar Supabase modunda çalışamaz.
* **`confirm_pickup` / `confirm_return` RPC eksikliği:** `inspection_valet_requests` ve `vehicle_handover_records` tablolarında istemci `insert/update` yetkisi kapalıdır; vale teslim alma ve geri teslim onayları (`ValetRepository.confirmPickup`, `confirmReturn`) için `SECURITY DEFINER` RPC'ler tanımlanmalıdır.
* **`valet_assignments.driver_id` iş kuralı belirsizliği:** Tek bir vale/çekici sürücüsünün aynı anda birden fazla aktif göreve atanıp atanamayacağı veya sürücü–işletme ilişkisinin 1-1 mi çoklu mu olacağı iş kuralı henüz netleşmediği için veritabanında ek tekillik kısıtı konulmamıştır.
* **Çoklu rol onay mekanizması:** `mechanic`, `valet` ve `tow_truck` rollerinin kim tarafından ve hangi belge doğrulamasıyla onaylanacağı (`platform_admin` paneli vs backend servis) netleştirilmeden self-service rol aktivasyonu açılmamalıdır.
