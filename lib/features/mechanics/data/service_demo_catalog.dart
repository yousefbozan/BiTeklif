/// Shared service metadata for the frontend prototype.
/// Prices are illustrative, not quotations from real businesses.
class ServiceDemoCatalog {
  const ServiceDemoCatalog._();

  static const labels = <String, String>{
    'bodywork': 'Kaporta & Boya',
    'tires': 'Lastik',
    'electrical': 'Oto Elektrik',
    'wash': 'Oto Yıkama',
    'towing': 'Çekici',
    'inspection': 'Ekspertiz',
    'maintenance': 'Periyodik Bakım',
  };

  static const tags = <String, List<String>>{
    'bodywork': ['Kaporta', 'Boya'],
    'tires': ['Lastik', 'Rot balans', 'Jant'],
    'electrical': ['Oto Elektrik', 'Akü', 'Elektrik'],
    'wash': ['Oto Yıkama', 'Araç yıkama', 'Detaylı temizlik'],
    'towing': ['Çekici', 'Yol yardım', 'Araç taşıma'],
    'inspection': ['Ekspertiz', 'Araç kontrolü'],
    'maintenance': ['Bakım'],
  };

  static const descriptions = <String, String>{
    'Kaporta & Boya': 'Kaportada çizik ve göçük var. Boya onarımı gerekiyor.',
    'Lastik': 'Lastiklerin kontrol edilmesini ve gerekirse değiştirilmesini istiyorum.',
    'Oto Elektrik': 'Araçta elektrik arızası var. Akü ve elektrik sistemi kontrol edilsin.',
    'Oto Yıkama': 'Aracın iç ve dış temizliğini yaptırmak istiyorum.',
    'Çekici': 'Aracım çalışmıyor. Güvenli şekilde servise taşınmasını istiyorum.',
    'Ekspertiz': 'Aracın mekanik, elektronik ve kaporta durumunun kontrol edilmesini istiyorum.',
    'Periyodik Bakım': 'Bakım zamanı geldi, frenlerden ses geliyor.',
  };

  static const details = <String, String>{
    'Kaporta & Boya': 'Onarım + boya + işçilik',
    'Lastik': 'Lastik kontrolü + montaj + balans',
    'Oto Elektrik': 'Arıza tespiti + elektrik kontrolü + işçilik',
    'Oto Yıkama': 'İç + dış temizlik',
    'Çekici': 'Araç taşıma + yol yardım',
    'Ekspertiz': 'Mekanik + kaporta + elektronik kontrol',
    'Periyodik Bakım': 'Yağ + filtre + işçilik',
  };

  static const prices = <String, double>{
    'demo-maslak': 4250,
    'demo-istinye': 4650,
    'demo-ayazaga': 3950,
  };
}
