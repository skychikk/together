import SwiftUI
import UIKit

struct PairDrawing: View {
    private struct Stroke {
        var color: Color
        var width: CGFloat  // доля ширины холста — одинаково на экране и в сохранённой картинке
        var points: [CGPoint]
    }

    private let palette: [Color] = [.love, .red, .orange, .yellow, .green, .mint, .blue, .purple, .brown, .black]

    let save: (Data) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var lines: [Stroke] = []
    @State private var segment: [CGPoint] = []
    @State private var color: Color = .love
    @State private var brush: CGFloat = 1.0 / 80

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                GeometryReader { geometry in
                    drawingCanvas(lines + [Stroke(color: color, width: brush, points: segment)]).background(.white)
                        .gesture(DragGesture(minimumDistance: 0).onChanged {
                            let size = geometry.size
                            segment.append(CGPoint(
                                x: max(0, min(1, $0.location.x / max(size.width, 1))),
                                y: max(0, min(1, $0.location.y / max(size.height, 1)))
                            ))
                        }.onEnded { _ in lines.append(Stroke(color: color, width: brush, points: segment)); segment = [] })
                }
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: Color.love.opacity(0.2), radius: 10, y: 4)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(palette.indices, id: \.self) { i in
                            let c = palette[i]
                            Button { withAnimation(.spring(response: 0.3)) { color = c } } label: {
                                Circle().fill(c).frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(.white, lineWidth: 3))
                                    .shadow(color: c.opacity(0.5), radius: color == c ? 6 : 0)
                                    .scaleEffect(color == c ? 1.2 : 1)
                            }
                            .accessibilityLabel("Цвет \(i + 1)")
                        }
                    }
                    .padding(.horizontal, 4).padding(.vertical, 8)
                }

                HStack(spacing: 12) {
                    Circle().fill(color).frame(width: 8, height: 8)
                    Slider(value: $brush, in: 0.004...0.07)
                        .accessibilityLabel("Толщина кисти")
                    Circle().fill(color).frame(width: 30, height: 30)
                }
                .padding(.horizontal, 6)
                .overlay(alignment: .top) {
                    Text("Толщина кисти").font(.caption.weight(.bold)).foregroundStyle(.secondary).offset(y: -18)
                }
                .padding(.top, 10)

                Button("Стереть последний штрих", systemImage: "arrow.uturn.backward") {
                    if !lines.isEmpty { lines.removeLast() }
                }
                .buttonStyle(CuteButtonStyle())
                .disabled(lines.isEmpty)
                Spacer()
            }
            .padding()
            .themed()
            .navigationTitle("Рисунок для тебя 🎨")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        let renderer = ImageRenderer(content: drawingCanvas(lines).frame(width: 720, height: 720).background(.white))
                        if let data = renderer.uiImage?.jpegData(compressionQuality: 0.82) { save(data); dismiss() }
                    }.disabled(lines.isEmpty)
                }
            }
        }
    }

    private func drawingCanvas(_ strokes: [Stroke]) -> some View {
        Canvas { context, size in
            for stroke in strokes where !stroke.points.isEmpty {
                let path = Path { path in
                    path.addLines(stroke.points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) })
                }
                context.stroke(path, with: .color(stroke.color),
                               style: StrokeStyle(lineWidth: size.width * stroke.width, lineCap: .round, lineJoin: .round))
            }
        }
    }
}
