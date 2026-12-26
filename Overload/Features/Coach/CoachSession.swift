import Foundation
import Observation
import SwiftData

enum CoachFeature {
    /// Off in App Store builds until the plan-usage requirements are settled
    /// (OpenAI allows it for open-source and personal apps). See Docs/ChatGPT.md.
    static var isAvailable: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }
}

struct CoachMessage: Identifiable {
    enum Author { case person, chatGPT }
    let id = UUID()
    let author: Author
    let text: String
    /// What goes back to ChatGPT as context; its own answers are JSON.
    let raw: String
    var draft: ProgramDraft?
}

/// One conversation. Kept in memory only and gone when the app closes.
@Observable
final class CoachSession {
    let account = ChatGPTAccount()
    private(set) var messages: [CoachMessage] = []
    private(set) var models: [ChatGPTModel] = []
    private(set) var isThinking = false
    var error: ChatGPTError?
    @ObservationIgnored private var task: Task<Void, Never>?

    func send(_ text: String, shareHistory: Bool, model: String, in context: ModelContext) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isThinking else { return }
        messages.append(CoachMessage(author: .person, text: text, raw: text))
        answer(shareHistory: shareHistory, model: model, in: context)
    }

    /// Asks again after an error; the last message is still the person's.
    func retry(shareHistory: Bool, model: String, in context: ModelContext) {
        guard !isThinking, messages.last?.author == .person else { return }
        answer(shareHistory: shareHistory, model: model, in: context)
    }

    private func answer(shareHistory: Bool, model: String, in context: ModelContext) {
        error = nil
        isThinking = true
        task = Task {
            defer { isThinking = false }
            do {
                if models.isEmpty { try await loadModels() }
                guard let slug = models.first(where: { $0.slug == model })?.slug ?? models.first?.slug else {
                    throw ChatGPTError.notEligible
                }
                let (known, instructions) = Self.briefing(shareHistory: shareHistory, in: context)
                let text = try await ChatGPTClient(account: account).respond(
                    model: slug, instructions: instructions,
                    messages: messages.suffix(20).map { ($0.author == .person ? "user" : "assistant", $0.raw) },
                    schema: CoachReply.schema)
                try Task.checkCancellation()
                let reply = CoachReply.parse(text)
                messages.append(CoachMessage(author: .chatGPT, text: reply?.message ?? text, raw: text,
                                             draft: reply?.draft(exercises: known)))
            } catch is CancellationError {
            } catch let error as URLError where error.code == .cancelled {
            } catch {
                self.error = ChatGPTError(error)
            }
        }
    }

    func loadModels() async throws { models = try await ChatGPTClient(account: account).models() }

    func stop() { task?.cancel() }

    func reset() {
        stop()
        messages = []
        error = nil
    }

    func signOut() async -> Bool {
        reset()
        models = []
        return await account.signOut()
    }

    /// The rules and the exercise list. Training history goes along only when switched on;
    /// body weight and photos are never sent.
    private static func briefing(shareHistory: Bool, in context: ModelContext) -> ([String: Exercise], String) {
        let exercises = (try? context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.name)]))) ?? []
        var known: [String: Exercise] = [:]
        var list = ""
        var custom = 0
        for exercise in exercises {
            let id: String
            if let catalogID = exercise.catalogID { id = catalogID } else { custom += 1; id = "k\(custom)" }
            known[id] = exercise
            list += "\(id) | \(exercise.name) | \(exercise.muscle.title) | \(exercise.equipment)"
            if exercise.isFavorite { list += " | favori" }
            if shareHistory, let last = WorkoutFactory.lastEntry(for: exercise) {
                let sets = last.orderedSets.filter(\.done).map { "\(Format.kg($0.weight))x\($0.reps)" }
                list += " | son: " + sets.joined(separator: " ")
            }
            list += "\n"
        }
        let instructions = """
        Overload adlı antrenman uygulamasında, kullanıcıyla konuşarak salon programı hazırlıyorsun. \
        Kullanıcının dilinde, sade ve kısa yaz; abartılı motivasyon cümleleri ve emoji kullanma.

        Kurallar:
        - Yanıtın yalnızca şu JSON olsun: {"message": string, "program": null | {"name": string, "days": [{"name": string, \
        "exercises": [{"exercise": id, "sets": int, "reps_low": int, "reps_high": int}]}]}}
        - "exercise" yalnızca aşağıdaki listedeki id'lerden biri olabilir. Listede olmayan hareket istenirse message içinde söyle ve en yakınını öner.
        - Bugün için tek antrenman istenirse tek günlük program ver.
        - Değişiklik istenirse programın tamamını yeni haliyle ver ve adını aynı bırak. Program değişmiyorsa program null olsun.
        - Eksik bilgi programı ciddi değiştirecekse önce tek kısa soru sor; yoksa makul varsay ve varsayımını yaz.
        - message düz metin olsun; programı orada tekrar listeleme, neden böyle kurduğunu bir iki cümleyle anlat.
        - Tıbbi teşhis koyma. Ağrı ya da sakatlık anlatılırsa o bölgeyi zorlayan hareketleri çıkar ve doktora ya da fizyoterapiste danışmasını söyle.

        Hareketler (id | ad | bölge | ekipman):
        \(list)
        """
        return (known, instructions)
    }

    #if DEBUG
    /// A finished exchange for screenshots; no account or network.
    func loadDemo(in context: ModelContext) {
        guard messages.isEmpty else { return }
        let (known, _) = Self.briefing(shareHistory: false, in: context)
        let ask = "45 dakikam var, bugün göğüs ve arka kol çalışmak istiyorum. Sol omzum biraz hassas."
        let raw = """
        {"message":"Omzunu zorlayan omuz press ve dips'i koymadım. Önce ağır pres, sonra makine ve kablo var. Omzun ağrırsa hareketi bırak, geçmezse bir fizyoterapiste görün.","program":{"name":"Göğüs ve arka kol","days":[{"name":"Bugün","exercises":[{"exercise":"0042","sets":4,"reps_low":6,"reps_high":8},{"exercise":"0066","sets":3,"reps_low":10,"reps_high":12},{"exercise":"0057","sets":3,"reps_low":12,"reps_high":15},{"exercise":"0205","sets":3,"reps_low":10,"reps_high":12},{"exercise":"yok","sets":3,"reps_low":1,"reps_high":2}]}]}}
        """
        let reply = CoachReply.parse(raw)
        messages = [CoachMessage(author: .person, text: ask, raw: ask),
                    CoachMessage(author: .chatGPT, text: reply?.message ?? "", raw: raw, draft: reply?.draft(exercises: known))]
    }
    #endif
}
