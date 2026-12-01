import SwiftUI

enum Tea {
    static let bg = Color(red: 0.957, green: 0.941, blue: 0.902)
    static let card = Color(red: 1.000, green: 0.992, blue: 0.973)
    static let ink = Color(red: 0.133, green: 0.157, blue: 0.122)
    static let muted = Color(red: 0.545, green: 0.541, blue: 0.475)
    static let green = Color(red: 0.176, green: 0.275, blue: 0.220)
    static let green2 = Color(red: 0.267, green: 0.408, blue: 0.310)
    static let gold = Color(red: 0.690, green: 0.541, blue: 0.306)
    static let line = Color(red: 0.910, green: 0.882, blue: 0.816)
    static let soft = Color(red: 0.937, green: 0.914, blue: 0.851)
    static let tabInactive = Color(red: 0.647, green: 0.635, blue: 0.580)
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Tea.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Tea.line, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.045), radius: 9, x: 0, y: 5)
    }
}

extension View {
    func teaCard() -> some View { modifier(CardStyle()) }
}

struct SectionTitle: View {
    let title: String
    var trailing: String = ""

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundColor(Tea.ink)
            Spacer()
            if !trailing.isEmpty {
                Text(trailing)
                    .font(.system(size: 11))
                    .foregroundColor(Tea.muted)
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 10)
    }
}
