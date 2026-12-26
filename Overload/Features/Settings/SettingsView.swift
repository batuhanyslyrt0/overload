import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("restSeconds") private var restSeconds = 90
    @AppStorage("heightCm") private var heightCm = 0.0
    @AppStorage("scaleEnabled") private var scaleEnabled = true
    @AppStorage("writeToHealth") private var writeToHealth = false
    @AppStorage("coachShareHistory") private var shareHistory = false
    @AppStorage("coachModel") private var model = ""
    @Environment(CoachSession.self) private var coach
    @State private var heightText = ""
    @State private var signOutNote: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Dinlenme süresi", selection: $restSeconds) {
                        Text("Kapalı").tag(0)
                        ForEach([60, 90, 120, 150, 180, 240], id: \.self) { seconds in
                            Text(seconds % 60 == 0 ? "\(seconds / 60) dk" : "\(seconds / 60) dk \(seconds % 60) sn").tag(seconds)
                        }
                    }
                    .pageRow()
                } header: { PageHeader(title: "Antrenman") } footer: {
                    Text("Bir seti işaretleyince sayaç başlar.").foregroundStyle(Ink.muted)
                }

                Section {
                    HStack {
                        Text("Boy")
                        Spacer()
                        TextField("cm", text: $heightText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                            .onChange(of: heightText) { _, text in heightCm = Double(text) ?? 0 }
                        Text("cm").foregroundStyle(Ink.muted)
                    }
                    .pageRow()
                    Toggle("Mi tartıyı dinle", isOn: $scaleEnabled).pageRow()
                    if HealthSync.isAvailable {
                        Toggle("Tartı ölçümlerini Sağlık'a yaz", isOn: $writeToHealth)
                            .onChange(of: writeToHealth) { _, on in
                                if on { Task { try? await HealthSync.requestAccess(write: true) } }
                            }
                            .pageRow()
                    }
                } header: { PageHeader(title: "Vücut") } footer: {
                    Text("Boy yalnızca vücut kitle indeksi için kullanılır. Desteklenen tartılar: Mi Smart Scale 2 ve Mi Body Composition Scale 2.")
                        .foregroundStyle(Ink.muted)
                }

                if CoachFeature.isAvailable, coach.account.isSignedIn || signOutNote != nil {
                    Section {
                        if coach.account.isSignedIn {
                            LabeledContent("Hesap", value: coach.account.email ?? "Bağlı").pageRow()
                            if coach.models.count > 1 {
                                Picker("Model", selection: $model) {
                                    Text("Otomatik").tag("")
                                    ForEach(coach.models) { Text($0.name).tag($0.slug) }
                                }
                                .pageRow()
                            }
                            Toggle("Antrenman ağırlıklarımı gönder", isOn: $shareHistory).pageRow()
                            Link("Kullanımı yönet", destination: CoachView.usageURL).pageRow()
                            Button("Çıkış yap", role: .destructive) {
                                Task {
                                    let confirmed = await coach.signOut()
                                    signOutNote = confirmed ? "Çıkış yapıldı."
                                        : "Bu telefonda çıkış yapıldı ama OpenAI'a ulaşılamadı. Bağlantıyı ChatGPT ayarlarından da kaldırabilirsin."
                                }
                            }
                            .pageRow()
                        }
                        if let signOutNote { Text(signOutNote).font(.footnote).foregroundStyle(Ink.muted).pageRow() }
                    } header: { PageHeader(title: "ChatGPT") }
                }

                Section {
                    Text(CoachFeature.isAvailable
                         ? "Kayıtların bu telefonda tutulur. Overload hesap istemez ve reklam içermez. ChatGPT'yi bağlarsan yalnızca mesajların, hareket listen ve izin verirsen antrenman ağırlıkların OpenAI'a gönderilir."
                         : "Tüm kayıtlar yalnızca bu telefonda tutulur. Overload hesap istemez, internete veri göndermez ve reklam içermez.")
                        .font(.subheadline).foregroundStyle(Ink.ink).pageRow()
                } header: { PageHeader(title: "Gizlilik") }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hareket çizimleri: Everkinetic (Greg Priday), CC BY-SA 4.0. Çizimlerin arka planı kaldırılıp renkleri temaya uyarlanmıştır; değiştirilmiş halleri de CC BY-SA 4.0 lisanslıdır.")
                            .font(.footnote).foregroundStyle(Ink.ink)
                        Link("Everkinetic veri deposu", destination: URL(string: "https://github.com/everkinetic/data")!)
                            .font(.footnote)
                        Link("CC BY-SA 4.0 lisansı", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/deed.tr")!)
                            .font(.footnote)
                    }
                    .pageRow()
                    Link("Kaynak kodu (GitHub)", destination: URL(string: "https://github.com/batuhanyslyrt0/overload")!)
                        .font(.footnote).pageRow()
                    LabeledContent("Sürüm", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                        .pageRow()
                } header: { PageHeader(title: "Hakkında") }
            }
            .paper()
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Tamam") { dismiss() } }
            .onAppear { heightText = heightCm > 0 ? String(Int(heightCm)) : "" }
        }
    }
}
