import AuthenticationServices
import PhotosUI
import SwiftUI
import UIKit

@MainActor
final class TogetherAccount: ObservableObject {
    @Published private(set) var scope = AccountVault.active?.uuidString ?? "guest"
    @Published private(set) var email: String?
    @Published private(set) var isActive = AccountVault.active != nil
    @Published private(set) var pendingProfile = false
    @Published private(set) var backupError: String?
    @Published private(set) var syncing = false

    private var session = AccountKeychain.read()
    private var pending: TogetherSession?
    private var lastSaved: TogetherAccountProfile?
    private let google = TogetherGoogleLogin()

    func restore() async {
        guard let session, AccountVault.active == session.user.id else { return }
        email = session.user.email
        isActive = true
        do {
            let token = try await validSession()
            lastSaved = try await AccountVault.profile(token)
            await sync()
        } catch { backupError = error.localizedDescription }
    }

    func signIn(email: String, password: String) async throws {
        let token = try await AccountAPI.signIn(email: email, password: password)
        try await activateOrComplete(token)
    }

    func confirm(email: String, code: String) async throws {
        let token = try await AccountAPI.verify(email: email, code: code)
        try await activateOrComplete(token)
    }

    func signInWithGoogle() async throws {
        let token = try await google.signIn()
        try await activateOrComplete(token)
    }

    private func activateOrComplete(_ signedIn: TogetherSession) async throws {
        if let profile = try await AccountVault.profile(signedIn), profile.isComplete {
            try await activate(profile, token: signedIn)
        } else {
            pending = signedIn
            pendingProfile = true
        }
    }

    func registerProfile(name: String, avatar: Data) async throws {
        guard let pending else { throw URLError(.userAuthenticationRequired) }
        var profile = AccountVault.importCandidate()
        profile.name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        profile.avatar = avatar
        guard profile.isComplete else { throw CocoaError(.fileWriteUnknown) }
        if profile.device == nil { profile.device = UUID().uuidString }
        let token: TogetherSession
        if pending.valid { token = pending }
        else { token = try await AccountAPI.refresh(pending) }
        try await AccountVault.save(profile, session: token)
        try await activate(profile, token: token)
    }

    private func activate(_ profile: TogetherAccountProfile, token: TogetherSession) async throws {
        try AccountKeychain.save(token)
        let merged = try await AccountVault.activate(profile, session: token)
        session = token
        pending = nil
        pendingProfile = false
        lastSaved = merged
        email = token.user.email
        isActive = true
        backupError = nil
        scope = token.user.id.uuidString
    }

    func sync() async {
        guard !syncing, isActive else { return }
        syncing = true
        defer { syncing = false }
        do {
            let token = try await validSession()
            guard AccountVault.active == token.user.id else { return }
            let profile = TogetherAccountProfile.current
            if profile.isComplete && profile != lastSaved {
                try await AccountVault.save(profile, session: token)
                lastSaved = profile
            }
            if profile.pair == nil { try await AccountVault.syncFiles(session: token) }
            backupError = nil
        } catch ControllerError.signedOut {
            backupError = "Войди повторно, чтобы восстановить синхронизацию аккаунта."
        } catch is CancellationError {
            // Система завершила фоновые задачи.
        } catch { backupError = error.localizedDescription }
    }

    func signOut() async throws {
        await sync()
        if let session { try? await AccountAPI.logout(session) }
        try AccountVault.deactivate()
        try AccountKeychain.clear()
        session = nil
        email = nil
        isActive = false
        lastSaved = nil
        backupError = nil
        scope = "guest"
    }

    func cancelRegistration() {
        pending = nil
        pendingProfile = false
    }

    private enum ControllerError: Error { case signedOut }

    private func validSession() async throws -> TogetherSession {
        guard let session else { throw ControllerError.signedOut }
        if session.valid { return session }
        let renewed = try await AccountAPI.refresh(session)
        try AccountKeychain.save(renewed)
        self.session = renewed
        return renewed
    }
}

struct TogetherAccountView: View {
    @EnvironmentObject private var account: TogetherAccount
    @Environment(\.dismiss) private var dismiss
    @State private var creating = false
    @State private var verifying = false
    @State private var email = ""
    @State private var password = ""
    @State private var repeated = ""
    @State private var code = ""
    @State private var canGoogle = false
    @State private var busy = false
    @State private var failure: String?
    @State private var resendAfter = Date.distantPast

    var body: some View {
        NavigationStack {
            Group {
                if account.pendingProfile {
                    AccountProfileForm { name, photo in
                        run { try await account.registerProfile(name: name, avatar: photo) }
                    }
                    .disabled(busy)
                } else {
                    Form {
                        if account.isActive { activeAccount }
                        else if verifying { verifyForm }
                        else { credentialsForm }
                    }
                    .themed()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() }.disabled(busy) }
            .overlay { if busy { ProgressView().padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)) } }
            .interactiveDismissDisabled(busy)
            .task { canGoogle = await AccountAPI.canSignInWithGoogle() }
            .alert("Не получилось", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button("OK") {}
            } message: { Text(failure ?? "") }
        }
    }

    private var title: String {
        if account.pendingProfile { return "Мой профиль" }
        if account.isActive { return "Аккаунт Together" }
        if verifying { return "Подтверди почту" }
        return creating ? "Регистрация" : "Войти в Together"
    }

    private var address: String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    private var addressIsValid: Bool { address.contains("@") && address.count > 3 && !address.contains(where: \.isWhitespace) }

    @ViewBuilder private var credentialsForm: some View {
        Section {
            TextField("Электронная почта", text: $email)
                .textContentType(.emailAddress).keyboardType(.emailAddress)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            SecureField(creating ? "Новый пароль" : "Пароль", text: $password)
                .textContentType(creating ? .newPassword : .password)
            if creating {
                SecureField("Повтори пароль", text: $repeated).textContentType(.newPassword)
            }
        } footer: {
            if creating { Text("Минимум 8 символов. Затем подтверди почту кодом и добавь никнейм и фото.") }
        }
        Section {
            Button(creating ? "Получить код" : "Войти") {
                run {
                    if creating {
                        try await AccountAPI.sendRegistration(email: address, password: password)
                        password = ""
                        repeated = ""
                        verifying = true
                        resendAfter = .now.addingTimeInterval(60)
                    } else {
                        do { try await account.signIn(email: address, password: password) }
                        catch let error as AccountAPI.Failure where error.code == "email_not_confirmed" {
                            verifying = true
                            throw error
                        }
                        password = ""
                    }
                }
            }
            .disabled(!addressIsValid || password.isEmpty || busy ||
                (creating && (password.count < 8 || password.utf8.count > 72 || password != repeated)))
            Button(creating ? "Уже есть аккаунт" : "Создать аккаунт") {
                creating.toggle()
                password = ""
                repeated = ""
            }.disabled(busy)
            if canGoogle {
                Button { run { try await account.signInWithGoogle() } } label: {
                    Label("Войти через Google", systemImage: "person.crop.circle")
                }.disabled(busy)
            }
        }
    }

    @ViewBuilder private var verifyForm: some View {
        Section {
            Text("Код отправляется на \(address).").font(.footnote).foregroundStyle(.secondary)
            TextField("Код из письма", text: $code).textContentType(.oneTimeCode).keyboardType(.numberPad)
            Button("Подтвердить") { run { try await account.confirm(email: address, code: String(code.filter(\.isNumber))) } }
                .disabled(busy || !(6...10).contains(code.filter(\.isNumber).count))
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Button("Отправить код ещё раз") {
                    run {
                        try await AccountAPI.resend(email: address)
                        resendAfter = .now.addingTimeInterval(60)
                    }
                }.disabled(busy || context.date < resendAfter)
            }
            Button("Изменить адрес") { verifying = false; code = "" }.disabled(busy)
        }
    }

    @ViewBuilder private var activeAccount: some View {
        Section("Мой аккаунт") {
            if let address = account.email { Label(address, systemImage: "envelope") }
            Label("Профиль и код пары сохраняются в аккаунте", systemImage: "icloud")
            if let error = account.backupError { Text(error).font(.footnote).foregroundStyle(.secondary) }
            Button("Сохранить сейчас") { run { await account.sync() } }.disabled(account.syncing || busy)
        }
        Section {
            Button("Выйти", role: .destructive) { run { try await account.signOut() } }
                .disabled(busy || account.syncing)
        }
    }

    private func run(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do { try await action() }
            catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {}
            catch { failure = error.localizedDescription }
        }
    }
}

private struct AccountProfileForm: View {
    let submit: (String, Data) -> Void
    @State private var nickname = AccountVault.importCandidate().name
    @State private var avatar = AccountVault.importCandidate().avatar
    @State private var selection: PhotosPickerItem?
    @State private var loading = false
    @State private var invalid = false

    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    PairAvatar(name: nickname, data: avatar, size: 96)
                    PhotosPicker(selection: $selection, matching: .images) {
                        Label(avatar.isEmpty ? "Выбрать фото профиля" : "Заменить фото", systemImage: "photo")
                    }
                    if loading { ProgressView() }
                }.frame(maxWidth: .infinity).padding(.vertical, 16)
                TextField("Имя или никнейм", text: $nickname)
                    .textContentType(.nickname).submitLabel(.done)
            } footer: {
                Text("Для регистрации нужны никнейм и фото профиля.")
            }
            Button("Сохранить профиль") { submit(nickname, avatar) }
                .disabled(loading || avatar.isEmpty || nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .themed()
        .task(id: selection) {
            guard let selection else { loading = false; return }
            loading = true
            defer { if !Task.isCancelled { loading = false } }
            do {
                guard let imageData = try await selection.loadTransferable(type: Data.self),
                      let image = UIImage(data: imageData),
                      let jpeg = image.resized(320).jpegData(compressionQuality: 0.81) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                if !Task.isCancelled { avatar = jpeg }
            } catch { if !Task.isCancelled { invalid = true } }
        }
        .alert("Не удалось открыть выбранное фото", isPresented: $invalid) { Button("OK") {} }
    }
}
