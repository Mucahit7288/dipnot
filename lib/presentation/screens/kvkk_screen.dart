import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class KvkkScreen extends StatelessWidget {
  const KvkkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Scaffold(
      appBar: AppBar(title: const Text('KVKK Aydınlatma Metni')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            'Kişisel Verilerin Korunması ve Gizlilik',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const _KvkkSection(
            title: '1. Veri İşleme ve Depolama Konumu',
            body:
                'Dipnot çevrimdışı-öncelikli çalışır. Hesap oluşturmadan kullandığında tüm notların, kitapların ve alışkanlıkların yalnızca kendi cihazında tutulur. Bulut hesabı bağladığında verilerin Avrupa Birliği bölgesi (eur3 / europe-west3) üzerindeki Google Cloud Firestore sunucularında saklanır.',
          ),
          const _KvkkSection(
            title: '2. Silme ve İçerik Boşaltma Kuralı',
            body:
                'Bir notu, kaynağı veya görevi sildiğinde içerik alanları (alıntı, yorum, sayfa, etiketler, başlık) silme anında temizlenir. Cihazlar arası senkronizasyon tutarlılığı için bırakılan boş teknik silme işareti en fazla 30 gün içinde kalıcı olarak kaldırılır.',
          ),
          const _KvkkSection(
            title: '3. Bağlı Görevlerde Alıntı Özeti',
            body:
                'Bir nottan görev veya alışkanlık türettiğinde görevin altında bağlamı kaybetmemek için tek satırlık bir alıntı özeti (linkedNotePreview) görevin parçası olarak saklanır. Kaynak not silinse bile bu özet görevle birlikte kalır; görevi sildiğinde özet de tamamen temizlenir.',
          ),
          const _KvkkSection(
            title: '4. Açık Rızaya Bağlı Analitik ve Çökme Takibi',
            body:
                'Analitik ve çökme raporlaması varsayılan olarak kapalıdır. Yalnızca açık rızanla etkinleştirilir ve Ayarlar üzerinden her an geri alınabilir. Not içerikleri, kitap adları ve kişisel yorumlar hiçbir analitik olayına eklenmez.',
          ),
          const _KvkkSection(
            title: '5. Kalıcı Hesap Silme Hakkı',
            body:
                'Ayarlar > Gizlilik & Hesap bölümünden hesabını ve tüm bulut/cihaz içi verilerini tek adımda ve geri döndürülemez biçimde silebilirsin. Uygulama yüklü değilse web silme talebi sayfası üzerinden de talep oluşturabilirsin.',
          ),
          const SizedBox(height: 8),
          Text(
            'Not: Yayım öncesinde yurt dışı veri aktarımı hükümleri kapsamında hukukçu incelemesi tamamlanacaktır.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
          ),
        ],
      ),
    );
  }
}

class _KvkkSection extends StatelessWidget {
  const _KvkkSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
              ),
              const SizedBox(height: 6),
              Text(body, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
