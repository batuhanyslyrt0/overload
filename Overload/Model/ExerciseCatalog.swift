import Foundation
import SwiftData

/// Built-in exercises. Drawings come from Everkinetic (CC BY-SA 4.0); names and
/// texts are written for this app.
struct CatalogExercise {
    let id: String
    let name: String
    let muscle: MuscleGroup
    let equipment: String
    let howTo: String
    let caution: String
}

enum ExerciseCatalog {
    static let all: [CatalogExercise] = [
        // Göğüs
        .init(id: "0042", name: "Bench press", muscle: .chest, equipment: "Bar",
              howTo: "Sehpaya sırtüstü uzan, barı omuz genişliğinden biraz geniş tut. Barı göğsün alt kısmına kontrollü indir, sonra yukarı it.",
              caution: "Kürek kemiklerini geriye ve aşağı sıkıştır, ayaklar yere bassın. Barı göğüste sektirme."),
        .init(id: "0043", name: "Eğimli bench press", muscle: .chest, equipment: "Bar",
              howTo: "Sehpayı 30–45 dereceye ayarla. Barı köprücük kemiğinin biraz altına indir ve yukarı it.",
              caution: "Eğim arttıkça yük omuza kayar; 45 dereceyi geçme. Dirsekler gövdeye 45–60 derece açıyla dursun."),
        .init(id: "0055", name: "Dambıl bench press", muscle: .chest, equipment: "Dambıl",
              howTo: "Sehpada sırtüstü uzan, dambılları göğüs hizasından yukarı it ve üstte birbirine yaklaştır.",
              caution: "İnişte dambılları göğüs hizasında durdur, omuzların öne düşmesine izin verme."),
        .init(id: "0061", name: "Eğimli dambıl press", muscle: .chest, equipment: "Dambıl",
              howTo: "Sehpayı 30–45 dereceye ayarla, dambılları üst göğüs hizasından yukarı it.",
              caution: "Belini sehpadan kaldırma; kalça ve sırt temas halinde kalsın."),
        .init(id: "0056", name: "Dambıl fly", muscle: .chest, equipment: "Dambıl",
              howTo: "Dirsekler hafif bükük halde kolları yanlara aç, göğüste gerilme hissedince geri topla.",
              caution: "Hafif kiloyla çalış; dirsekleri kilitleme ve kolları omuz hizasının altına indirme."),
        .init(id: "0048", name: "Kablo crossover", muscle: .chest, equipment: "Kablo",
              howTo: "İki makaranın ortasında hafif öne eğil, kolları yay çizerek önde birleştir ve yavaşça aç.",
              caution: "Hareket omuzdan gelsin, dirsek açısı sabit kalsın. Gövdeni sallayarak çekme."),
        .init(id: "0054", name: "Göğüs dips", muscle: .chest, equipment: "Paralel bar",
              howTo: "Paralel barda gövdeni hafif öne eğerek aşağı in, sonra kolları düzleştirerek yüksel.",
              caution: "Omuzda ağrı varsa derine inme; üst kol yere paralel olunca dur."),
        .init(id: "0077", name: "Şınav", muscle: .chest, equipment: "Vücut ağırlığı",
              howTo: "Eller omuz genişliğinde, vücut baştan topuğa düz bir çizgide. Göğüs yere yaklaşana kadar in ve it.",
              caution: "Kalçanı düşürme ya da kaldırma; karnını sıkı tut."),

        .init(id: "0066", name: "Göğüs press makinesi", muscle: .chest, equipment: "Makine",
              howTo: "Koltuğu tutamaklar göğüs ortasına gelecek şekilde ayarla, tutamakları öne it ve kontrollü geri bırak.",
              caution: "Sırtın desteğe yaslı kalsın; geri dönüşte ağırlık plakalarının birbirine çarpmasına izin verme."),
        .init(id: "0078", name: "Smith bench press", muscle: .chest, equipment: "Smith makinesi",
              howTo: "Sehpayı barın altına göğüs hizasına koy, barı kancalardan çıkar, göğsüne indir ve it.",
              caution: "Bar sabit bir rayda gider; sehpanın yerini ilk setten önce kontrol et, bar boyun hizasına inmesin."),
        .init(id: "0057", name: "Kablo fly (düz sehpa)", muscle: .chest, equipment: "Kablo",
              howTo: "İki alt makaranın arasındaki sehpaya uzan, kolları hafif bükük halde yanlardan yukarıda birleştir.",
              caution: "Kolları omuz hizasının altına indirme; dirsek açısını hareket boyunca sabit tut."),
        .init(id: "0060", name: "Eğimli kablo fly", muscle: .chest, equipment: "Kablo",
              howTo: "Eğimli sehpada, alt makaraların kablolarını yay çizerek üst göğsün üstünde birleştir.",
              caution: "Hafif kiloyla çalış; omzunda sıkışma hissedersen açıyı küçült."),

        // Sırt
        .init(id: "0087", name: "Barfiks", muscle: .back, equipment: "Barfiks barı",
              howTo: "Barı avuçlar öne bakacak şekilde tut, çene barı geçene kadar çekil, kontrollü in.",
              caution: "Sallanarak destek alma. Her tekrarda kollar neredeyse tam açılsın."),
        .init(id: "0093", name: "Lat pulldown (ters tutuş)", muscle: .back, equipment: "Kablo",
              howTo: "Barı avuçlar sana bakacak şekilde tut, göğsünün üst kısmına çek, yavaşça bırak.",
              caution: "Geriye yaslanarak çekme; hareketi dirsekleri aşağı indirerek yap."),
        .init(id: "0025", name: "Oturarak kablo row", muscle: .back, equipment: "Kablo",
              howTo: "Dik otur, tutamağı karnına doğru çek ve kürek kemiklerini birbirine yaklaştır.",
              caution: "Sırtın yuvarlanmasın; gövdeyle ileri geri sallanma."),
        .init(id: "0029", name: "T-bar row", muscle: .back, equipment: "Bar",
              howTo: "Kalçadan öne eğil, sırt düz; barı göğsünün altına doğru çek ve indir.",
              caution: "Bel nötr kalsın. Kilo arttıkça gövde dikleşmeye başlıyorsa kilo fazladır."),
        .init(id: "0024", name: "Tek kol dambıl row", muscle: .back, equipment: "Dambıl",
              howTo: "Bir el ve diz sehpada, dambılı kalçana doğru çek, kontrollü indir.",
              caution: "Gövdeni döndürmeden çek; dirsek vücuduna yakın gitsin."),
        .init(id: "0099", name: "Deadlift", muscle: .back, equipment: "Bar",
              howTo: "Bar ayak ortasının üstünde, kalçadan eğilip barı tut. Göğsü kaldır, bacaklarla iterek ayağa kalk.",
              caution: "Sırtın asla yuvarlanmasın; bar bacaklarına yakın yükselsin. Formun bozulursa seti bitir."),
        .init(id: "0103", name: "Hiperekstansiyon", muscle: .back, equipment: "Makine",
              howTo: "Kalça pede dayalı, gövdeni öne indir ve vücut düz bir çizgi olana kadar yüksel.",
              caution: "Üstte belini fazla bükme; düz çizgide dur."),

        .init(id: "0096", name: "Lat pulldown (V tutamak)", muscle: .back, equipment: "Kablo",
              howTo: "V tutamağı göğsünün üst kısmına çek, dirsekleri aşağı ve geriye indir, yavaşça bırak.",
              caution: "Geriye fazla yaslanma; çekerken omuzlarını kulaklarından uzak tut."),
        .init(id: "0092", name: "Düz kol pushdown", muscle: .back, equipment: "Kablo",
              howTo: "Kollar düz, barı yukarıdan kalçana doğru yay çizerek indir ve kontrollü bırak.",
              caution: "Dirsekleri bükerek triceps'e kaçırma; hareket omuzdan olsun."),

        // Omuz
        .init(id: "0004", name: "Oturarak military press", muscle: .shoulders, equipment: "Bar",
              howTo: "Sırt destekli otur, barı çene hizasından başının üstüne it ve geri indir.",
              caution: "Belini kavislendirme; karnını sıkı tut. Barı başının arkasına indirme."),
        .init(id: "0018", name: "Yana açış (lateral raise)", muscle: .shoulders, equipment: "Dambıl",
              howTo: "Dambılları yanlardan omuz hizasına kaldır, yavaşça indir.",
              caution: "Hafif kilo yeterli. Omuz hizasını geçme, gövdeyle savurma."),
        .init(id: "0033", name: "Öne kaldırış (front raise)", muscle: .shoulders, equipment: "Dambıl",
              howTo: "Dambılı kollar hafif bükük halde önden omuz hizasına kaldır, yavaşça indir.",
              caution: "Geriye yaslanma; hareket yalnızca omuzdan olsun."),
        .init(id: "0023", name: "Yüzüstü arka omuz açış", muscle: .shoulders, equipment: "Dambıl",
              howTo: "Sehpaya yüzüstü uzan, dambılları yanlara açarak omuz hizasına kaldır.",
              caution: "Kürek kemiklerini sıkıştırmak yerine arka omuzla kaldırmaya odaklan; hafif kilo kullan."),
        .init(id: "0030", name: "Barbell shrug", muscle: .shoulders, equipment: "Bar",
              howTo: "Barı önde tut, omuzlarını kulaklarına doğru kaldır, kısa bekle ve indir.",
              caution: "Omuzlarını döndürme; düz yukarı ve aşağı hareket et."),

        .init(id: "0035", name: "Kablo arka omuz açış", muscle: .shoulders, equipment: "Kablo",
              howTo: "Oturarak öne eğil, alt makaraların kablolarını yanlara açarak omuz hizasına kaldır.",
              caution: "Kürek kemiklerini değil arka omzu çalıştırmaya odaklan; hafif kilo yeterli."),
        .init(id: "0008", name: "Kablo öne kaldırış", muscle: .shoulders, equipment: "Kablo",
              howTo: "Alt makaraya sırtın dönük, tutamağı kol hafif bükük halde önden omuz hizasına kaldır.",
              caution: "Gövdenle savurma, omuz hizasını geçme."),
        .init(id: "0015", name: "Kablo upright row", muscle: .shoulders, equipment: "Kablo",
              howTo: "Barı alt makaradan tut, dirsekleri yanlara açarak barı göğüs hizasına çek.",
              caution: "Barı çeneye kadar çekme; omuzda sıkışma olursa daha aşağıda dur."),

        // Bacak
        .init(id: "0122", name: "Squat", muscle: .legs, equipment: "Bar",
              howTo: "Bar omuzlarının arkasında, ayaklar omuz genişliğinde. Sandalyeye oturur gibi in, topuklardan iterek kalk.",
              caution: "Dizler ayak uçlarıyla aynı yöne baksın, topuklar yerden kalkmasın. Sırt nötr kalsın."),
        .init(id: "0138", name: "Front squat", muscle: .legs, equipment: "Bar",
              howTo: "Bar omuzların önünde, dirsekler yukarıda. Gövde dik kalarak çömel ve kalk.",
              caution: "Dirsekler düşerse bar öne kayar; dirsekleri her tekrarda yukarıda tut."),
        .init(id: "0127", name: "Leg press", muscle: .legs, equipment: "Makine",
              howTo: "Ayaklar platformda omuz genişliğinde, platformu dizler 90 dereceye gelene kadar indir ve it.",
              caution: "Kalçan pedden kalkmasın, üstte dizlerini kilitleme."),
        .init(id: "0118", name: "Romanian deadlift", muscle: .legs, equipment: "Bar",
              howTo: "Dizler hafif bükük, kalçanı geriye iterek barı bacakların boyunca indir, kalçayı sıkarak kalk.",
              caution: "Arka bacakta gerilme hissedince dur; sırt yuvarlanmadan inebildiğin kadar in."),
        .init(id: "0115", name: "Dambıl lunge", muscle: .legs, equipment: "Dambıl",
              howTo: "Bir adım öne at, iki diz de yaklaşık 90 dereceye gelene kadar in, öndeki topuktan iterek geri dön.",
              caution: "Öndeki diz içe kaçmasın; gövden dik kalsın."),
        .init(id: "0142", name: "Leg extension", muscle: .legs, equipment: "Makine",
              howTo: "Makinede otur, bacaklarını düzleşene kadar kaldır ve yavaşça indir.",
              caution: "Kiloyu savurma; üstte bir an bekle, inişi yavaş yap."),
        .init(id: "0117", name: "Yatarak leg curl", muscle: .legs, equipment: "Makine",
              howTo: "Yüzüstü uzan, pedi topuklarını kalçana yaklaştıracak şekilde çek ve yavaşça bırak.",
              caution: "Kalçanı pedden kaldırma; hareket dizden olsun."),
        .init(id: "0119", name: "Oturarak leg curl", muscle: .legs, equipment: "Makine",
              howTo: "Makinede otur, pedi bacaklarınla aşağı ve geriye doğru it, yavaşça geri bırak.",
              caution: "Sırtın desteğe yaslı kalsın, ağırlığı bırakırken kontrolü kaybetme."),
        .init(id: "0281", name: "Ayakta calf raise", muscle: .legs, equipment: "Bar",
              howTo: "Ayak uçlarında yüksel, üstte kısa bekle ve topukları kontrollü indir.",
              caution: "Hızlı zıplar gibi yapma; tam aşağı inip tam yüksel."),
        .init(id: "0109", name: "Kalça köprüsü", muscle: .legs, equipment: "Vücut ağırlığı",
              howTo: "Sırtüstü uzan, dizler bükük. Kalçanı sıkarak vücudun düz bir çizgi olana kadar kaldır.",
              caution: "Yukarıda belini değil kalçanı sık; bel fazla kavislenmesin."),

        .init(id: "0123", name: "Hack squat makinesi", muscle: .legs, equipment: "Makine",
              howTo: "Omuzlar pedlerin altında, ayaklar platformda omuz genişliğinde; dizleri bükerek in ve it.",
              caution: "Dizler içe kaçmasın, topuklar platformdan kalkmasın. Üstte dizleri kilitleme."),
        .init(id: "0124", name: "Smith squat", muscle: .legs, equipment: "Smith makinesi",
              howTo: "Bar omuzlarının arkasında, ayaklar biraz önde; çömel ve topuklardan iterek kalk.",
              caution: "Ayak yerini ilk tekrardan önce ayarla; dizler ayak uçlarıyla aynı yöne baksın."),
        .init(id: "0156", name: "Abduktör makinesi", muscle: .legs, equipment: "Makine",
              howTo: "Makinede otur, pedleri bacaklarınla dışa doğru it ve yavaşça geri bırak.",
              caution: "Hareketi kalçanla yap, gövdeni öne arkaya sallama."),
        .init(id: "0157", name: "Adduktör makinesi", muscle: .legs, equipment: "Makine",
              howTo: "Makinede otur, pedleri bacaklarınla içe doğru sık ve yavaşça aç.",
              caution: "Başlangıçta açıklığı zorlama; iç bacakta rahat gerilme yeterli."),
        .init(id: "0273", name: "Leg press'te calf raise", muscle: .legs, equipment: "Makine",
              howTo: "Leg press'te ayak uçların platformun alt kenarında, bacaklar düz; platformu ayak bileğinle it.",
              caution: "Dizlerini kilitleme ama bükme de; ayakların platformdan kaymayacak şekilde dursun."),
        .init(id: "0279", name: "Oturarak calf raise", muscle: .legs, equipment: "Makine",
              howTo: "Makinede otur, ped dizlerinin üstünde; topuklarını kaldırıp yavaşça indir.",
              caution: "Tam aşağı inip tam yüksel; zıplar gibi hızlı yapma."),
        .init(id: "0282", name: "Makinede ayakta calf raise", muscle: .legs, equipment: "Makine",
              howTo: "Omuzlar pedlerin altında, ayak uçlarında yüksel ve kontrollü in.",
              caution: "Dizler hafif bükük ve sabit kalsın; hareket yalnızca ayak bileğinden olsun."),
        .init(id: "0112", name: "Kablo kalça kickback", muscle: .legs, equipment: "Kablo",
              howTo: "Ayak bileğine kablo bağla, bacağını düz halde geriye it ve yavaşça geri getir.",
              caution: "Belini kavislendirme; hareketi kalçayı sıkarak yap."),

        // Kol
        .init(id: "0211", name: "Barbell biceps curl", muscle: .arms, equipment: "Bar",
              howTo: "Barı avuçlar öne bakacak şekilde tut, dirsekleri bükerek omuzlara kaldır ve indir.",
              caution: "Dirsekler gövdenin yanında sabit kalsın; gövdeyle savurma."),
        .init(id: "0224", name: "Dambıl biceps curl", muscle: .arms, equipment: "Dambıl",
              howTo: "Dambılları yanlarda tut, avuçları yukarı çevirerek kaldır ve yavaşça indir.",
              caution: "Aşağıda kolları tam aç, yukarıda dirsek öne kaymasın."),
        .init(id: "0227", name: "Hammer curl", muscle: .arms, equipment: "Dambıl",
              howTo: "Avuçlar birbirine bakacak şekilde dambılları kaldır ve indir.",
              caution: "Bilekler düz kalsın; omuzla yardım etme."),
        .init(id: "0239", name: "Preacher curl", muscle: .arms, equipment: "Bar",
              howTo: "Kolların preacher sehpasında, barı yukarı kaldır ve kontrollü indir.",
              caution: "Aşağıda kolları zorla kilitleme; son noktaya yavaş in."),
        .init(id: "0205", name: "Triceps pushdown", muscle: .arms, equipment: "Kablo",
              howTo: "Dirsekler gövdeye yakın, barı kollar düzleşene kadar aşağı it ve geri bırak.",
              caution: "Dirseklerin ileri geri gitmesin; yalnızca ön kol hareket etsin."),
        .init(id: "0206", name: "Halatla triceps pushdown", muscle: .arms, equipment: "Kablo",
              howTo: "Halatı aşağı it, en altta uçları hafifçe dışa aç ve geri bırak.",
              caution: "Omuzlarını öne düşürme; dirsekler yanında sabit kalsın."),
        .init(id: "0183", name: "Skull crusher", muscle: .arms, equipment: "Bar",
              howTo: "Sırtüstü uzan, barı alnına doğru dirsekleri bükerek indir ve kolları düzleştir.",
              caution: "Dirsekler dışa açılmasın; hafif kiloyla başla ve kontrolü bırakma."),
        .init(id: "0172", name: "Triceps dips", muscle: .arms, equipment: "Paralel bar",
              howTo: "Gövde dik, dirsekleri bükerek aşağı in ve kolları düzleştirerek yüksel.",
              caution: "Omuz önünde baskı hissedersen daha az in."),

        .init(id: "0253", name: "Biceps curl makinesi", muscle: .arms, equipment: "Makine",
              howTo: "Kolların pedin üstünde, tutamakları omuzlarına doğru kaldır ve yavaşça indir.",
              caution: "Koltuğu dirseklerin makinenin dönme noktasıyla aynı hizada olacak şekilde ayarla."),
        .init(id: "0236", name: "Preacher curl makinesi", muscle: .arms, equipment: "Makine",
              howTo: "Kolların pedde, tutamakları yukarı kaldır ve kontrollü indir.",
              caution: "Aşağıda kolları zorla kilitleme; omzunla yardım etme."),
        .init(id: "0212", name: "Kablo biceps curl", muscle: .arms, equipment: "Kablo",
              howTo: "Alt makaradaki barı avuçlar yukarı bakacak şekilde omuzlarına doğru kaldır.",
              caution: "Dirsekler gövdenin yanında sabit kalsın, gövdeyle savurma."),
        .init(id: "0216", name: "Halatla hammer curl", muscle: .arms, equipment: "Kablo",
              howTo: "Halatı alt makaradan avuçlar birbirine bakacak şekilde tut, yukarı kaldır ve indir.",
              caution: "Bilekler düz kalsın; dirsekler ileri kaymasın."),
        .init(id: "0210", name: "Triceps extension makinesi", muscle: .arms, equipment: "Makine",
              howTo: "Dirsekler pedde, tutamakları kollar düzleşene kadar it ve yavaşça geri bırak.",
              caution: "Dirseklerin makinenin dönme noktasıyla hizalı olsun; omuzlarını kaldırma."),
        .init(id: "0171", name: "Dips makinesi", muscle: .arms, equipment: "Makine",
              howTo: "Oturup tutamakları kollar düzleşene kadar aşağı it, yavaşça geri bırak.",
              caution: "Omuzlarını öne düşürme; gövden dik kalsın."),

        // Karın
        .init(id: "0291", name: "Mekik (crunch)", muscle: .core, equipment: "Vücut ağırlığı",
              howTo: "Sırtüstü uzan, dizler bükük. Omuzlarını yerden kaldırarak karnını sık ve yavaşça in.",
              caution: "Boynundan çekme; eller başı yalnızca desteklesin."),
        .init(id: "0286", name: "Ab rollout", muscle: .core, equipment: "Bar",
              howTo: "Dizlerinin üstünde, barı öne yuvarla ve karnını sıkarak geri çek.",
              caution: "Belin çökmeye başladığı noktada dur; kısa mesafeyle başla."),
        .init(id: "0113", name: "Yan plank", muscle: .core, equipment: "Vücut ağırlığı",
              howTo: "Dirseğinin üstünde yan dur, kalçanı kaldırıp vücudu düz çizgide tut.",
              caution: "Kalçan aşağı düşmesin. Tekrar yerine süre yazabilirsin (ör. 30 sn)."),
        .init(id: "0021", name: "Bacak kaldırma", muscle: .core, equipment: "Vücut ağırlığı",
              howTo: "Sırtüstü uzan, bacakları düz halde dik olana kadar kaldır ve yavaşça indir.",
              caution: "Belin yerden kalkmasın; zorlanırsan dizleri hafif bük."),
        .init(id: "0288", name: "Kablolu crunch (diz üstü)", muscle: .core, equipment: "Kablo",
              howTo: "Halatı başının yanında tut, diz üstünde karnını sıkarak gövdeni aşağı kıvır ve yavaşça kalk.",
              caution: "Hareketi kalçadan oturarak değil, karnını bükerek yap; halatı kollarla çekme."),
    ]

    static func entry(_ id: String) -> CatalogExercise? { all.first { $0.id == id } }

    /// Adds new built-in exercises and refreshes texts of existing ones.
    static func seed(into context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { $0.catalogID != nil }))) ?? []
        var byID: [String: Exercise] = [:]
        for exercise in existing { if let id = exercise.catalogID { byID[id] = exercise } }
        for item in all {
            if let exercise = byID[item.id] {
                exercise.name = item.name
                exercise.muscle = item.muscle
                exercise.equipment = item.equipment
                exercise.howTo = item.howTo
                exercise.caution = item.caution
            } else {
                context.insert(Exercise(catalogID: item.id, name: item.name, muscle: item.muscle,
                                        equipment: item.equipment, howTo: item.howTo, caution: item.caution))
            }
        }
        try? context.save()
    }
}

/// Starter programs offered when the user has none.
enum ProgramTemplates {
    struct Item { let exercise: String; let sets: Int; let low: Int; let high: Int }
    struct Day { let name: String; let items: [Item] }
    struct Template: Identifiable { let id: String; let name: String; let summary: String; let days: [Day] }

    static let all: [Template] = [
        Template(id: "fullbody", name: "Tam vücut", summary: "Haftada 2–3 gün, A ve B sırayla. Yeni başlayanlar için.", days: [
            Day(name: "A günü", items: [
                Item(exercise: "0122", sets: 3, low: 8, high: 10),
                Item(exercise: "0042", sets: 3, low: 8, high: 10),
                Item(exercise: "0025", sets: 3, low: 10, high: 12),
                Item(exercise: "0018", sets: 2, low: 12, high: 15),
                Item(exercise: "0291", sets: 2, low: 15, high: 15),
            ]),
            Day(name: "B günü", items: [
                Item(exercise: "0118", sets: 3, low: 8, high: 10),
                Item(exercise: "0093", sets: 3, low: 10, high: 12),
                Item(exercise: "0061", sets: 3, low: 8, high: 12),
                Item(exercise: "0127", sets: 3, low: 10, high: 12),
                Item(exercise: "0227", sets: 2, low: 10, high: 12),
            ]),
        ]),
        Template(id: "ppl", name: "Push / Pull / Legs", summary: "İtme, çekme ve bacak günleri. Haftada 3 veya 6 gün.", days: [
            Day(name: "Push", items: [
                Item(exercise: "0042", sets: 4, low: 6, high: 10),
                Item(exercise: "0061", sets: 3, low: 8, high: 12),
                Item(exercise: "0004", sets: 3, low: 8, high: 10),
                Item(exercise: "0018", sets: 3, low: 12, high: 15),
                Item(exercise: "0205", sets: 3, low: 10, high: 12),
            ]),
            Day(name: "Pull", items: [
                Item(exercise: "0093", sets: 3, low: 8, high: 12),
                Item(exercise: "0025", sets: 3, low: 8, high: 12),
                Item(exercise: "0024", sets: 3, low: 10, high: 12),
                Item(exercise: "0023", sets: 3, low: 12, high: 15),
                Item(exercise: "0211", sets: 3, low: 8, high: 12),
            ]),
            Day(name: "Legs", items: [
                Item(exercise: "0122", sets: 4, low: 6, high: 10),
                Item(exercise: "0118", sets: 3, low: 8, high: 10),
                Item(exercise: "0127", sets: 3, low: 10, high: 12),
                Item(exercise: "0117", sets: 3, low: 10, high: 12),
                Item(exercise: "0281", sets: 3, low: 12, high: 15),
            ]),
        ]),
    ]

    @discardableResult
    static func create(_ template: Template, in context: ModelContext) -> Program {
        let exercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let program = Program(name: template.name)
        context.insert(program)
        for (dayIndex, dayTemplate) in template.days.enumerated() {
            let day = ProgramDay(name: dayTemplate.name, order: dayIndex)
            context.insert(day)
            day.program = program
            for (index, item) in dayTemplate.items.enumerated() {
                guard let exercise = exercises.first(where: { $0.catalogID == item.exercise }) else { continue }
                let planned = PlannedExercise(order: index, sets: item.sets, repsLow: item.low, repsHigh: item.high)
                context.insert(planned)
                planned.exercise = exercise
                exercise.isFavorite = true
                planned.day = day
            }
        }
        try? context.save()
        return program
    }
}
