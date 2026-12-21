# Share to Sustain: bağımsız site

Bu klasör, Share to Sustain sitesinin Lovable'dan bağımsız çalışan sürümüdür. Görünüm ve akışlar ikiz prototiple aynıdır. Veriler, ücretsiz katmanı olan **Supabase** üzerinde tutulur. Sunucu yazmanız ya da yönetmeniz gerekmez.

## Klasörde ne var

| Dosya | Ne işe yarar |
|---|---|
| `index.html` | Sitenin kendisi: giriş, How it works, Kırkyama, harita, Our story, ekip |
| `moderation.html` | Ekibin katkıları onayladığı ya da reddettiği inceleme ekranı |
| `config.js` | Supabase bağlantı ayarları (boşsa site demo modunda çalışır) |
| `supabase/schema.sql` | Veritabanını ve güvenlik kurallarını bir kerede kuran dosya |
| `media/` | Video, görseller, logolar, ekip fotoğrafları |

## 1. Bilgisayarınızda açmak (VS Code)

1. Klasörü VS Code'da açın: **File → Open Folder**.
2. **Live Server** eklentisini kurun. Ardından `index.html` dosyasına sağ tıklayıp **Open with Live Server** seçin.
   Eklenti kurmak istemezseniz terminalde `python3 -m http.server 8000` yazıp tarayıcıda `http://localhost:8000` adresini açabilirsiniz.

`config.js` boşken site **demo modunda** çalışır. Sol altta "Demo mode · nothing is saved" yazar. Eklenen parçalar ve tepkiler yalnızca o tarayıcıda kalır, hiçbir yere gönderilmez.

## 2. Supabase'i kurmak (bir kez, yaklaşık 15 dakika)

1. https://supabase.com adresinde ücretsiz bir hesap açın ve **New project** oluşturun.
   - Bölge olarak Avrupa'yı seçin, örneğin **Frankfurt (eu-central-1)**. Verilerin nerede tutulduğu etik başvurusu ve KVKK açısından önemli.
   - Veritabanı şifresini güvenli bir yere kaydedin.
2. **SQL Editor → New query** açın. `supabase/schema.sql` dosyasının içeriğini yapıştırıp **Run**'a basın.
3. Aynı yerde kendinizi ve ekibi inceleyici olarak ekleyin. E-postaları küçük harfle yazın:
   ```sql
   insert into public.moderators (email) values ('ad.soyad@ozu.edu.tr');
   ```
4. **Project Settings → API** sayfasından iki bilgiyi alıp `config.js` dosyasına yazın:
   - **Project URL** → `supabaseUrl`
   - **anon public** anahtarı → `supabaseAnonKey`

   > `anon` anahtarı herkese açık olmak üzere tasarlanmıştır; güvenliği `schema.sql` içindeki kurallar sağlar. **`service_role` anahtarını asla bu dosyaya ya da siteye koymayın.**
5. **Anonim girişi açın.** Supabase'de Authentication ayarlarında, giriş yöntemleri (Sign In / Providers) arasındaki **Anonymous sign-ins** seçeneğini etkinleştirin.
   Site her ziyaretçiye görünmez, isimsiz bir oturum açar. Tepkiler bu oturuma bağlanır; böylece kimse başkasının yerine tepki veremez ya da sahte kimliklerle sayıları şişiremez. Bu açık değilse site çalışır, ama tepki düğmeleri "şu an kullanılamıyor" der.
6. Siteyi yayınladıktan sonra (3. adım) **Authentication → URL Configuration** sayfasına gidin:
   - **Site URL**: sitenizin adresi.
   - **Redirect URLs**: `https://SITENIZ/moderation.html`.

   Bu ayar, inceleme ekranına e-postayla gelen giriş bağlantısının çalışması için gerekli.

## 3. Yayınlamak

En kolay iki yol:

- **Netlify:** https://app.netlify.com/drop adresine klasörü sürükleyip bırakın. Size bir adres verir; site ayarlarından adı değiştirebilirsiniz. Güncellemek için klasörü yeniden sürüklersiniz.
- **GitHub Pages:** Klasörü bir GitHub deposuna yükleyin, ardından **Settings → Pages** altında `main` dalını seçin. VS Code'dan her `git push` sonrası site kendiliğinden güncellenir.

Kalıcı adresi belirledikten sonra sunumdaki, dossier'deki ve basılı materyallerdeki karekodları bu adrese göre güncelleyin.

## 4. İnceleme (moderasyon)

`https://SITENIZ/moderation.html` adresini açın ve e-postanızı yazın. Gelen bağlantıyla giriş yaparsınız. Yalnızca `moderators` listesindeki e-postalar katkıları görebilir.

- **Pending:** Yeni katkılar burada görünür. Onaylamak için bir **10R kategorisi** seçmek zorunlu; isterseniz yamada görünecek kısa bir başlık da yazabilirsiniz. Metinde isim, adres ya da başka kişisel bilgi olmadığını kontrol edin.
- **Approved:** Sitede görünen parçalar. Başlığı ya da kategoriyi değiştirebilir veya parçayı yeniden beklemeye alabilirsiniz.
- **Rejected:** Reddedilenler. Kalıcı silme yalnızca buradan yapılır.
- **Download research CSV:** Bütün katkıları, durumlarını, kategorilerini ve tepki sayılarını Excel'de açılabilen bir dosya olarak indirir. Dosya analiz için hazırdır.

> Supabase'in hazır e-posta servisi saatte gönderebileceği giriş e-postası sayısını sınırlar. Ekip büyürse ya da bağlantılar gecikirse Supabase'in Authentication ayarlarındaki SMTP bölümünden üniversite e-postası veya başka bir e-posta servisi bağlanabilir.

## Nasıl çalışıyor, güvenlik

- Ziyaretçiler yalnızca **onay bekleyen** parça ekleyebilir. Onaylanmamış parçaları, inceleme bilgilerini ve onay kutusunu göremezler.
- Sitede yalnızca onaylanmış parçalar ve tepki sayıları görünür (`public_practices`).
- Her ziyaretçi bir parçaya tek bir tepki verebilir; tepkisini değiştirebilir ya da geri alabilir. Ziyaretçi sunucu tarafında anonim oturumuyla tanınır; sayfa kendi kimliğini uyduramaz.
- Tepki kaydedilemezse (örneğin bağlantı koparsa) ekran eski hâline döner ve ziyaretçiye mesaj gösterilir. Sayfa açılırken ziyaretçinin tepkileri sunucudan okunur; ekrandaki sayılar her zaman sunucuyla aynıdır.
- Tepki sayıları bir **ilgi göstergesidir, kesin ölçüm değildir.** Biri tarayıcı verilerini silip yeni bir anonim oturum açarak tekrar tepki verebilir. Supabase anonim oturum açmayı IP başına sınırlar, gerekirse CAPTCHA da açılabilir. Analizde bu sınırlamayı belirtmek iyi olur.
- Araştırma CSV'sinde `=`, `+`, `-`, `@` ile başlayan hücrelerin başına `'` eklenir. Böylece Excel ya da Google Sheets katılımcı metnini formül olarak çalıştırmaz.
- Konum şehir düzeyindedir. Harita noktası yaklaşık 1 km'ye yuvarlanır. Şehir araması OpenStreetMap'in Nominatim servisini kullanır; az kullanım için ücretsizdir ve kaynak gösterimi formda yer alır.
- Formda bota karşı gizli bir tuzak alanı var. Spam olursa Supabase'in Authentication ayarlarından CAPTCHA korumasını açabilirsiniz.
- `showSamples: true` olduğu sürece 24 örnek parça ("Sample practice") gerçek katkılarla birlikte görünür. Gerçek katkılar yeterince birikince `config.js` içinde `false` yapabilirsiniz. Araştırma verisine örnekler karışmaz; CSV yalnızca gerçek katkıları içerir.

## Lovable sürümünden farklar

- Konum araması tek kutuda yapılıyor. Haritada nokta seçme adımı yok; nokta şehir merkezine göre yaklaşık konuluyor.
- Fotoğraf yükleme yok. İleride eklenebilir; depolama ve etik onayı ayrıca düşünülmeli.
- İnceleme ekranı sade bir sayfa. Kullanıcı yönetimi Supabase panelinden yapılıyor.

## Değişiklik yapmak

Bütün sayfa `index.html` içinde: önce stiller, sonra içerik, en sonda kod. Metinleri doğrudan bu dosyada değiştirebilirsiniz. VS Code'da Claude Code kullanırsanız değişiklikleri Lovable kredisi harcamadan yaptırabilirsiniz.
