import SwiftData
import SwiftUI

struct CoachView: View {
    @Environment(CoachSession.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    private var showsChat: Bool {
        #if DEBUG
        if Demo.screen == "coach" { return true }
        #endif
        return session.account.isSignedIn
    }

    var body: some View {
        NavigationStack {
            Group {
                if showsChat { CoachChat() } else { CoachSignIn() }
            }
            .background(Ink.paper.ignoresSafeArea())
            .navigationTitle(showsChat ? "Program hazırla" : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() } }
                if showsChat, !session.messages.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Yeni sohbet", systemImage: "square.and.pencil") { confirmReset = true }
                    }
                }
            }
            .confirmationDialog("Bu sohbet silinip yenisi başlasın mı?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Yeni sohbet", role: .destructive) { session.reset() }
            }
        }
    }
}

/// Says what is sent and to whom before the sign-in starts.
private struct CoachSignIn: View {
    @Environment(CoachSession.self) private var session
    @AppStorage("coachShareHistory") private var shareHistory = false
    @State private var error: ChatGPTError?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Programını ChatGPT ile konuşarak hazırla")
                        .font(.display(.largeTitle, weight: .heavy)).foregroundStyle(Ink.ink)
                    Text("Kendi ChatGPT hesabınla girersin. Yanıtlar senin planının kullanımından düşer; Overload ayrıca ücret almaz. ChatGPT Plus veya Pro gerekir.")
                        .foregroundStyle(Ink.ink)
                }
                VStack(alignment: .leading, spacing: 10) {
                    PageHeader(title: "OpenAI'a ne gönderilir")
                    Text("Yazdığın mesajlar ve hareket listen (hareket adları ve favorilerin) ChatGPT'yi işleten OpenAI'a gider.")
                    Toggle("Son antrenmanlarımdaki ağırlıkları da gönder", isOn: $shareHistory)
                    Text("Vücut kilon ve fotoğrafların gönderilmez. Overload, ChatGPT'deki eski sohbetlerini göremez.")
                        .foregroundStyle(Ink.muted)
                    Link("OpenAI gizlilik politikası", destination: URL(string: "https://openai.com/policies/privacy-policy/")!)
                        .foregroundStyle(Ink.action)
                }
                .font(.subheadline)
                .foregroundStyle(Ink.ink)

                VStack(spacing: 12) {
                    Button { signIn() } label: {
                        if session.account.isSigningIn { ProgressView().tint(Ink.onInk) } else { Text("ChatGPT ile devam et") }
                    }
                    .buttonStyle(InkButtonStyle())
                    if session.account.knowsAccount {
                        Button("Başka hesapla gir") { signIn(newAccount: true) }.foregroundStyle(Ink.action)
                    }
                    if let error, error != .cancelled {
                        Text(error.message).font(.subheadline).foregroundStyle(Ink.danger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .disabled(session.account.isSigningIn)
                Text("Devam edersen yukarıdaki bilgilerin OpenAI'a gönderilmesini kabul etmiş olursun. İstediğin an Ayarlar'dan çıkış yapabilirsin.")
                    .font(.footnote).foregroundStyle(Ink.muted)
            }
            .padding(20)
        }
    }

    private func signIn(newAccount: Bool = false) {
        error = nil
        Task {
            do { try await session.account.signIn(newAccount: newAccount) } catch { self.error = ChatGPTError(error) }
        }
    }
}

private struct CoachChat: View {
    @Environment(CoachSession.self) private var session
    @Environment(\.modelContext) private var context
    @AppStorage("coachShareHistory") private var shareHistory = false
    @AppStorage("coachModel") private var model = ""
    @AppStorage("coachPlanNoticeSeen") private var noticeSeen = false
    @State private var text = ""
    @State private var showNotice = false
    @FocusState private var writing: Bool

    private let ideas = ["Haftada 3 gün, 1 saat. Kas kazanmak istiyorum.",
                         "Bugün 45 dakikam var, sadece makinelerle tüm vücut.",
                         "Salona yeni başlıyorum, sade bir program."]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if session.messages.isEmpty { opening }
                    ForEach(session.messages) { message in
                        MessageView(message: message).id(message.id)
                    }
                    if session.isThinking {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Hazırlanıyor").foregroundStyle(Ink.muted)
                            Spacer()
                            Button("Durdur") { session.stop() }.foregroundStyle(Ink.action)
                        }
                        .id("thinking")
                    }
                    if let error = session.error { failure(error).id("error") }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: session.messages.count) { _, _ in
                if let last = session.messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .top) } }
            }
            .onChange(of: session.isThinking) { _, thinking in
                if thinking { withAnimation { proxy.scrollTo("thinking", anchor: .bottom) } }
            }
        }
        .safeAreaInset(edge: .bottom) { composer }
        .alert("ChatGPT planını kullanıyorsun", isPresented: $showNotice) {
            Button("Anladım") { noticeSeen = true }
        } message: {
            Text("Overload'daki program istekleri ChatGPT planının kullanımından düşer. Kullanımı ve sınırı ChatGPT ayarlarından yönetebilirsin.")
        }
        .task {
            #if DEBUG
            if Demo.screen == "coach" { session.loadDemo(in: context); return }
            #endif
            if !noticeSeen { showNotice = true }
            if session.models.isEmpty { try? await session.loadModels() }
        }
    }

    private var opening: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nasıl bir program istiyorsun?").font(.display(.title, weight: .heavy)).foregroundStyle(Ink.ink)
            Text("Kaç gün, ne kadar süre, hangi aletler, ağrıyan bir yerin varsa o. Sonra “şunu değiştir” diyerek düzeltebilirsin.")
                .foregroundStyle(Ink.muted)
            ForEach(ideas, id: \.self) { idea in
                Button { text = idea; writing = true } label: {
                    Text(idea).multilineTextAlignment(.leading)
                }
                .foregroundStyle(Ink.action)
            }
        }
    }

    private func failure(_ error: ChatGPTError) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(error.message).foregroundStyle(Ink.danger)
            if error == .limitReached {
                Link("Kullanımı yönet", destination: CoachView.usageURL).foregroundStyle(Ink.action)
            } else if session.account.isSignedIn, error != .notEligible {
                Button("Yeniden dene") { session.retry(shareHistory: shareHistory, model: model, in: context) }
                    .foregroundStyle(Ink.action)
            }
        }
        .font(.subheadline)
    }

    private var composer: some View {
        VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Mesaj yaz", text: $text, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($writing)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Ink.field, in: RoundedRectangle(cornerRadius: 8))
                Button {
                    session.send(text, shareHistory: shareHistory, model: model, in: context)
                    text = ""
                    writing = false
                } label: {
                    Image(systemName: "arrow.up").font(.headline)
                        .foregroundStyle(Ink.onInk)
                        .frame(width: 42, height: 42)
                        .background(Ink.ink, in: RoundedRectangle(cornerRadius: 8))
                }
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || session.isThinking)
                .accessibilityLabel("Gönder")
            }
            HStack {
                Text("ChatGPT planın kullanılıyor").foregroundStyle(Ink.muted)
                Spacer()
                Link("Kullanımı yönet", destination: CoachView.usageURL).foregroundStyle(Ink.action)
            }
            .font(.footnote)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Ink.card)
    }
}

extension CoachView {
    static let usageURL = URL(string: "https://chatgpt.com/settings/usage")!
}

private struct MessageView: View {
    let message: CoachMessage

    var body: some View {
        switch message.author {
        case .person:
            Text(message.text)
                .foregroundStyle(Ink.onInk)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(Ink.ink, in: RoundedRectangle(cornerRadius: 12))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.leading, 48)
        case .chatGPT:
            VStack(alignment: .leading, spacing: 14) {
                Text(message.text).foregroundStyle(Ink.ink).textSelection(.enabled)
                if let draft = message.draft { DraftView(draft: draft) }
            }
        }
    }
}

private struct DraftView: View {
    let draft: ProgramDraft
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.finishedAt == nil }) private var open: [Workout]
    @Query private var programs: [Program]
    @State private var workout: Workout?
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(draft.name).font(.display(.title2, weight: .heavy)).foregroundStyle(Ink.ink)
            ForEach(draft.days) { day in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(day.name).font(.display(.headline)).foregroundStyle(Ink.ink)
                        Spacer()
                        if draft.days.count > 1 {
                            Button("Bugün yap") { train(day) }
                                .font(.display(.subheadline)).foregroundStyle(Ink.action)
                                .disabled(!open.isEmpty)
                        }
                    }
                    ForEach(day.items) { item in
                        HStack(spacing: 10) {
                            ExerciseThumb(exercise: item.exercise, size: 40)
                            Text(item.exercise.name).foregroundStyle(Ink.ink)
                            Spacer(minLength: 8)
                            Text(item.target).font(.display(.subheadline).monospacedDigit()).foregroundStyle(Ink.muted)
                        }
                    }
                }
            }
            VStack(spacing: 10) {
                if draft.days.count == 1 {
                    Button("Bugün bunu yap") { train(draft.days[0]) }
                        .buttonStyle(InkButtonStyle(live: true))
                        .disabled(!open.isEmpty)
                }
                Button(saved ? "Programlarına eklendi" : programs.contains { $0.name == draft.name } ? "“\(draft.name)” programını güncelle" : "Programlarıma ekle") {
                    draft.save(in: context)
                    saved = true
                }
                .buttonStyle(InkButtonStyle())
                .disabled(saved)
                .opacity(saved ? 0.5 : 1)
                if !open.isEmpty {
                    Text("Açık bir antrenmanın var. Yenisini açmak için önce onu bitir.")
                        .font(.footnote).foregroundStyle(Ink.muted)
                }
            }
        }
        .padding(16)
        .background(Ink.card, in: RoundedRectangle(cornerRadius: 8))
        .fullScreenCover(item: $workout) { WorkoutView(workout: $0) }
    }

    private func train(_ day: ProgramDraft.Day) {
        guard open.isEmpty else { return }
        let workout = WorkoutFactory.prepare(day: nil, in: context)
        workout.title = draft.days.count == 1 ? draft.name : "\(day.name), \(draft.name)"
        for (order, item) in day.items.enumerated() {
            WorkoutFactory.add(item.exercise, to: workout, order: order, sets: item.sets, reps: item.low, target: item.target, in: context)
        }
        try? context.save()
        self.workout = workout
    }
}
