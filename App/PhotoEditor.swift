import SwiftUI
import UIKit

/// Фото, которое ждёт обрезки (для .fullScreenCover(item:)).
struct EditablePhoto: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// Экран после выбора фото: приблизить/отдалить двумя пальцами, подвинуть, повернуть, выбрать рамку.
struct PhotoEditor: View {
    enum Frame: String, CaseIterable, Identifiable {
        case original = "Как есть", square = "Квадрат", portrait = "4:5"
        var id: String { rawValue }
    }

    let done: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage
    @State private var frame = Frame.original
    @State private var scale: CGFloat = 1
    @State private var baseScale: CGFloat = 1
    @State private var offset = CGSize.zero
    @State private var baseOffset = CGSize.zero
    @State private var shown = CGSize(width: 1, height: 1)  // размер рамки на экране

    init(image: UIImage, done: @escaping (UIImage) -> Void) {
        _image = State(initialValue: image.upright())
        self.done = done
    }

    private var aspect: CGFloat {
        switch frame {
        case .original: return image.size.width / max(image.size.height, 1)
        case .square: return 1
        case .portrait: return 4.0 / 5.0
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                GeometryReader { geo in
                    let size = fit(in: geo.size)
                    CropCanvas(image: image, size: size, scale: scale, offset: offset)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(.white.opacity(0.8), lineWidth: 1.5))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                        .gesture(
                            MagnifyGesture()
                                .onChanged { scale = min(max(baseScale * $0.magnification, 1), 6) }
                                .onEnded { _ in baseScale = scale; offset = clamp(offset, size); baseOffset = offset }
                                .simultaneously(with: DragGesture()
                                    .onChanged { offset = CGSize(width: baseOffset.width + $0.translation.width,
                                                                 height: baseOffset.height + $0.translation.height) }
                                    .onEnded { _ in offset = clamp(offset, size); baseOffset = offset })
                        )
                        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: frame)
                        .onAppear { shown = size }
                        .onChange(of: size) { shown = size }
                }
                Picker("Рамка", selection: $frame) {
                    ForEach(Frame.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .onChange(of: frame) { reset() }
                HStack(spacing: 12) {
                    Button { image = image.rotatedLeft(); reset() } label: {
                        Label("Повернуть", systemImage: "rotate.left").wideButton()
                    }
                    Button { withAnimation { reset() } } label: {
                        Label("Сбросить", systemImage: "arrow.counterclockwise").wideButton()
                    }
                }
                .buttonStyle(CuteButtonStyle())
                Text("Двумя пальцами — приблизить, одним — подвинуть.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Обрезка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Готово", action: finish).fontWeight(.bold) }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func fit(in area: CGSize) -> CGSize {
        let width = min(area.width, area.height * aspect)
        return CGSize(width: width, height: width / aspect)
    }

    /// Не даём увести фото так, чтобы в рамке появились пустые края.
    private func clamp(_ value: CGSize, _ size: CGSize) -> CGSize {
        let imageAspect = image.size.width / max(image.size.height, 1)
        let fill = imageAspect > size.width / size.height
            ? CGSize(width: size.height * imageAspect, height: size.height)
            : CGSize(width: size.width, height: size.width / imageAspect)
        let maxX = max(0, (fill.width * scale - size.width) / 2)
        let maxY = max(0, (fill.height * scale - size.height) / 2)
        return CGSize(width: min(max(value.width, -maxX), maxX), height: min(max(value.height, -maxY), maxY))
    }

    private func reset() {
        scale = 1; baseScale = 1; offset = .zero; baseOffset = .zero
    }

    @MainActor private func finish() {
        // Рендерим ту же рамку в высоком разрешении: смещение — в долях рамки на экране.
        let side: CGFloat = 1600
        let out = aspect >= 1 ? CGSize(width: side, height: side / aspect) : CGSize(width: side * aspect, height: side)
        let shift = CGSize(width: offset.width / max(shown.width, 1) * out.width,
                           height: offset.height / max(shown.height, 1) * out.height)
        let renderer = ImageRenderer(content: CropCanvas(image: image, size: out, scale: scale, offset: shift))
        renderer.scale = 1
        done(renderer.uiImage ?? image)
        dismiss()
    }
}

/// Рамка с фото: заполнить, увеличить, сдвинуть, обрезать по краям.
private struct CropCanvas: View {
    let image: UIImage
    let size: CGSize
    let scale: CGFloat
    let offset: CGSize

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: size.height)
            .scaleEffect(scale)
            .offset(offset)
            .frame(width: size.width, height: size.height)
            .clipped()
    }
}

extension UIImage {
    /// Фото с камеры хранит поворот отдельно — «запекаем» его, чтобы рамка совпадала с картинкой.
    func upright() -> UIImage {
        guard imageOrientation != .up else { return self }
        return UIGraphicsImageRenderer(size: size, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }())
            .image { _ in draw(in: CGRect(origin: .zero, size: size)) }
    }

    func rotatedLeft() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let out = CGSize(width: size.height, height: size.width)
        return UIGraphicsImageRenderer(size: out, format: format).image { ctx in
            ctx.cgContext.translateBy(x: 0, y: out.height)
            ctx.cgContext.rotate(by: -.pi / 2)
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

extension View {
    /// Показывает экран обрезки для выбранного фото и отдаёт результат.
    func photoEditor(_ photo: Binding<EditablePhoto?>, done: @escaping (UIImage) -> Void) -> some View {
        fullScreenCover(item: photo) { PhotoEditor(image: $0.image, done: done) }
    }
}
