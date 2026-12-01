import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: TeaStore
    @State private var tab = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Tea.bg.ignoresSafeArea()

            Group {
                switch tab {
                case 0:
                    HomeView()
                case 1:
                    HabitsView()
                default:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            TabBar(tab: $tab)
        }
        .task {
            await store.refresh()
        }
    }
}

struct TabBar: View {
    @Binding var tab: Int

    var body: some View {
        HStack(spacing: 0) {
            item(index: 0, title: "场景", icon: "house")
            item(index: 1, title: "习惯", icon: "chart.bar")
            item(index: 2, title: "设置", icon: "gearshape")
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(
            Tea.card.opacity(0.96)
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(
            Rectangle()
                .fill(Tea.line)
                .frame(height: 1),
            alignment: .top
        )
    }

    @ViewBuilder
    private func item(index: Int, title: String, icon: String) -> some View {
        Button {
            tab = index
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 19))
                Text(title)
                    .font(.system(size: 10))
            }
            .foregroundColor(tab == index ? Tea.green : Tea.tabInactive)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(TeaStore())
    }
}
