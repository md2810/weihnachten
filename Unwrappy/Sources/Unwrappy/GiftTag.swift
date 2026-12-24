import SwiftUI

/// Ein Geschenkanhänger am Band. Trägt den Namen der gezogenen Person.
struct GiftTag: View {
    let name: String
    @ScaledMetric(relativeTo: .largeTitle) private var nameSize = 50

    var body: some View {
        VStack(spacing: 4) {
            Text("For")
                .font(.system(.title3, design: .serif).italic())
                .foregroundStyle(Color.tagInkSecondary)
            Text(name)
                .font(.system(size: nameSize, weight: .bold, design: .serif))
                .foregroundStyle(Color.tagInk)
                .multilineTextAlignment(.center)
                // Einzelne Wörter verkleinern statt mitten im Wort umbrechen.
                .lineLimit(name.contains(" ") ? 3 : 1)
                .minimumScaleFactor(0.4)
        }
        .padding(.horizontal, 24)
        .padding(.top, 72)
        .padding(.bottom, 36)
        .frame(maxWidth: 340, minHeight: 240)
        .background {
            TagShape()
                .fill(Color.tagPaper, style: FillStyle(eoFill: true))
                .shadow(color: .black.opacity(0.18), radius: 14, y: 8)
        }
        .overlay(alignment: .top) {
            // Das Band läuft vom Loch nach oben aus dem Bild.
            Capsule()
                .fill(Color.ribbon)
                .frame(width: 6, height: 1_200)
                .offset(y: -1_200 + TagShape.holeCenter)
        }
    }
}

/// Rechteck mit abgeschrägten oberen Ecken und einem Loch für das Band.
struct TagShape: Shape {
    static let holeCenter: CGFloat = 38
    private static let holeRadius: CGFloat = 13
    private static let cut: CGFloat = 52
    private static let corner: CGFloat = 18

    func path(in rect: CGRect) -> Path {
        let cut = min(Self.cut, rect.width / 3, rect.height / 3)
        let outline = [
            CGPoint(x: rect.minX + cut, y: rect.minY),
            CGPoint(x: rect.maxX - cut, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.minY + cut),
            CGPoint(x: rect.maxX, y: rect.maxY),
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.minX, y: rect.minY + cut),
        ]
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        for index in 1...outline.count {
            let corner = outline[index % outline.count]
            let next = outline[(index + 1) % outline.count]
            path.addArc(tangent1End: corner, tangent2End: next, radius: Self.corner)
        }
        path.closeSubpath()
        path.addEllipse(in: CGRect(
            x: rect.midX - Self.holeRadius,
            y: rect.minY + Self.holeCenter - Self.holeRadius,
            width: Self.holeRadius * 2,
            height: Self.holeRadius * 2
        ))
        return path
    }
}

/// Ruhiges Sternmuster als Geschenkpapier.
struct WrappingPaper: View {
    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 64
            for row in 0...Int(size.height / spacing) + 1 {
                for column in 0...Int(size.width / spacing) + 1 {
                    let shift = row.isMultiple(of: 2) ? 0 : spacing / 2
                    let center = CGPoint(x: CGFloat(column) * spacing + shift, y: CGFloat(row) * spacing)
                    context.fill(star(at: center, radius: 9), with: .color(.paperStar))
                }
            }
        }
        .background(Color.paper)
        .accessibilityHidden(true)
    }

    private func star(at center: CGPoint, radius: CGFloat) -> Path {
        Path { path in
            path.addLines((0..<10).map { point in
                let angle = Double(point) * .pi / 5 - .pi / 2
                let distance = point.isMultiple(of: 2) ? radius : radius * 0.45
                return CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            })
            path.closeSubpath()
        }
    }
}
