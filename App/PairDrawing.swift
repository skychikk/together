import SwiftUI
import UIKit

struct PairDrawing: View {
    let save: (Data) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var lines: [[CGPoint]] = []
    @State private var segment: [CGPoint] = []

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                drawingCanvas(lines + [segment]).background(.white)
                    .gesture(DragGesture(minimumDistance: 0).onChanged {
                        let size = geometry.size
                        segment.append(CGPoint(
                            x: max(0, min(1, $0.location.x / max(size.width, 1))),
                            y: max(0, min(1, $0.location.y / max(size.height, 1)))
                        ))
                    }.onEnded { _ in lines.append(segment); segment = [] })
            }
            .aspectRatio(1, contentMode: .fit)
            .padding()
            .navigationTitle("Рисунок для тебя")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        let renderer = ImageRenderer(content: drawingCanvas(lines).frame(width: 720, height: 720).background(.white))
                        if let data = renderer.uiImage?.jpegData(compressionQuality: 0.82) { save(data); dismiss() }
                    }.disabled(lines.isEmpty)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button("Стереть последний штрих") { if !lines.isEmpty { lines.removeLast() } }
                    .disabled(lines.isEmpty)
            }
        }
    }

    private func drawingCanvas(_ strokes: [[CGPoint]]) -> some View {
        Canvas { context, size in
            for points in strokes where !points.isEmpty {
                let path = Path { path in
                    path.addLines(points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) })
                }
                context.stroke(path, with: .color(.pink), style: StrokeStyle(lineWidth: size.width / 80, lineCap: .round, lineJoin: .round))
            }
        }
    }
}
