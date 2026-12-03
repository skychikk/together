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
    @State private var creating: Bool
    /// Задан на стартовом экране: вместо «Готово» кнопка «Назад» к выбору «Регистрация / Вход».
    private let back: (() -> Void)?
    @State private var verifying = false
    @State private var email = ""
    @State private var password = ""
    @State private var repeated = ""
    @State private var code = ""
    @State private var canGoogle = false
    @State private var busy = false
    @State private var failure: String?
    @State private var resendAfter = Date.distantPast

    init(creating: Bool = false, back: (() -> Void)? = nil) {
        _creating = State(initialValue: creating)
        self.back = back
    }

    var body: some View {
        NavigationStack {
            Group {
                if account.pendingProfile {
                    AccountProfileForm { name, photo in
                        run { try await account.registerProfile(name: name, avatar: photo) }
                    }
                    .disabled(busy)
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            if account.isActive { activeAccount }
                            else if verifying { verifyForm }
                            else { credentialsForm }
                        }
                        .padding(20)
                    }
                    .themed()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let back {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { account.cancelRegistration(); back() } label: { Label("Назад", systemImage: "chevron.left") }
                            .disabled(busy)
                    }
                } else {
                    ToolbarItem(placement: .topBarTrailing) { Button("Готово") { dismiss() }.disabled(busy) }
                }
            }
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

    private var logo: some View {
        VStack(spacing: 8) {
            Image(systemName: "heart.fill")
                .font(.system(size: 46))
                .foregroundStyle(.white)
                .frame(width: 92, height: 92)
                .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
                .shadow(color: Color.love.opacity(0.35), radius: 14, y: 8)
                .symbolEffect(.pulse)
            Text("Мы").font(.system(size: 34, weight: .bold, design: .rounded))
            Text("Ваше маленькое место на двоих").font(.subheadline.weight(.bold)).foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder private var credentialsForm: some View {
        if creating {
            VStack(alignment: .leading, spacing: 8) {
                StepBar(step: 1)
                Text("Создаём аккаунт ✨").font(.system(.title, design: .rounded).bold()).padding(.top, 6)
                Text("Так ваши фото, профиль и код пары не потеряются при смене телефона.")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            logo
        }
        if canGoogle {
            Button { run { try await account.signInWithGoogle() } } label: {
                Label(creating ? "Регистрация через Google" : "Войти через Google", systemImage: "person.crop.circle.fill").wideButton()
            }
            .buttonStyle(CuteButtonStyle())
            .disabled(busy)
            HStack {
                Capsule().fill(Color.love.opacity(0.2)).frame(height: 2)
                Text("или по почте").font(.footnote.weight(.heavy)).foregroundStyle(.secondary).fixedSize()
                Capsule().fill(Color.love.opacity(0.2)).frame(height: 2)
            }
        }
        VStack(spacing: 14) {
            CuteField(title: "Почта") {
                TextField("you@mail.com", text: $email)
                    .textContentType(.emailAddress).keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
            }
            CuteField(title: creating ? "Новый пароль" : "Пароль") {
                SecureField("••••••••", text: $password)
                    .textContentType(creating ? .newPassword : .password)
            }
            if creating {
                Label("Минимум 8 символов", systemImage: password.count >= 8 ? "checkmark.circle.fill" : "circle")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(password.count >= 8 ? Color.green : Color.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                CuteField(title: "Повтори пароль") {
                    SecureField("••••••••", text: $repeated).textContentType(.newPassword)
                }
                if !repeated.isEmpty && repeated != password {
                    Text("Пароли не совпадают").font(.caption.weight(.heavy)).foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Button {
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
            } label: { Text(creating ? "Получить код" : "Войти 💕").wideButton() }
            .buttonStyle(CuteButtonStyle(filled: true))
            .disabled(!addressIsValid || password.isEmpty || busy ||
                (creating && (password.count < 8 || password.utf8.count > 72 || password != repeated)))
        }
        .card()
        HStack(spacing: 4) {
            Text(creating ? "Уже есть аккаунт?" : "Ещё нет аккаунта?").foregroundStyle(.secondary)
            Button(creating ? "Войти" : "Создать") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { creating.toggle() }
                password = ""
                repeated = ""
            }
            .fontWeight(.heavy)
            .disabled(busy)
        }
        .font(.subheadline.weight(.bold))
        .padding(.top, 4)
    }

    @ViewBuilder private var verifyForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            StepBar(step: 1)
            Text("Код из письма 💌").font(.system(.title, design: .rounded).bold()).padding(.top, 6)
            Text("Отправили на \(address)").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        VStack(spacing: 14) {
            TextField("000000", text: $code)
                .textContentType(.oneTimeCode).keyboardType(.numberPad)
                .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                .multilineTextAlignment(.center)
                .frame(minHeight: 64)
                .background(Color.love.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.love.opacity(0.35), lineWidth: 2))
                .accessibilityLabel("Код из письма")
            Button { run { try await account.confirm(email: address, code: String(code.filter(\.isNumber))) } } label: {
                Text("Подтвердить").wideButton()
            }
            .buttonStyle(CuteButtonStyle(filled: true))
            .disabled(busy || !(6...10).contains(code.filter(\.isNumber).count))
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let left = Int(resendAfter.timeIntervalSince(context.date).rounded(.up))
                Button(left > 0 ? "Отправить ещё раз через 0:\(String(format: "%02d", left))" : "Отправить код ещё раз") {
                    run {
                        try await AccountAPI.resend(email: address)
                        resendAfter = .now.addingTimeInterval(60)
                    }
                }
                .font(.subheadline.weight(.heavy))
                .disabled(busy || left > 0)
            }
        }
        .card()
        Button("Изменить адрес") { verifying = false; code = "" }
            .font(.subheadline.weight(.heavy)).disabled(busy)
    }

    @ViewBuilder private var activeAccount: some View {
        logo
        VStack(alignment: .leading, spacing: 12) {
            if let address = account.email {
                Label(address, systemImage: "envelope.fill").font(.headline)
            }
            Label("Профиль и код пары сохраняются в аккаунте", systemImage: "icloud.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            if let error = account.backupError { Text(error).font(.footnote).foregroundStyle(.red) }
            Button { run { await account.sync() } } label: {
                Label(account.syncing ? "Сохраняю…" : "Сохранить сейчас", systemImage: "arrow.triangle.2.circlepath").wideButton()
            }
            .buttonStyle(CuteButtonStyle(filled: true))
            .disabled(account.syncing || busy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        Button("Выйти из аккаунта", role: .destructive) { run { try await account.signOut() } }
            .font(.headline)
            .disabled(busy || account.syncing)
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
        ScrollView {
            VStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    StepBar(step: 2)
                    Text("Давай знакомиться 💗").font(.system(.title, design: .rounded).bold()).padding(.top, 6)
                    Text("Для аккаунта нужны имя и фото — так партнёр сразу тебя узнает.")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                ProfilePhoto(name: nickname, avatar: avatar, selection: $selection, loading: loading)
                CuteField(title: "Как тебя зовут?") {
                    TextField("Имя или никнейм", text: $nickname)
                        .textContentType(.nickname).submitLabel(.done)
                }
                .card()
                Button { submit(nickname, avatar) } label: { Text("Дальше →").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(loading || avatar.isEmpty || nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(20)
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

/// Большая аватарка с кнопкой-камерой, как в макете.
struct ProfilePhoto: View {
    let name: String
    let avatar: Data
    @Binding var selection: PhotosPickerItem?
    let loading: Bool

    var body: some View {
        VStack(spacing: 10) {
            PhotosPicker(selection: $selection, matching: .images) {
                PairAvatar(name: name, data: avatar, size: 128)
                    .overlay(Circle().stroke(.white, lineWidth: 5))
                    .shadow(color: Color.love.opacity(0.3), radius: 14, y: 8)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: loading ? "hourglass" : "camera.fill")
                            .font(.headline).foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.love, in: Circle())
                            .overlay(Circle().stroke(.white, lineWidth: 4))
                    }
            }
            .accessibilityLabel(avatar.isEmpty ? "Выбрать фото" : "Заменить фото")
            Text(avatar.isEmpty ? "Нажми на камеру, чтобы выбрать фото" : "Нажми, чтобы заменить фото")
                .font(.footnote.weight(.heavy)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
