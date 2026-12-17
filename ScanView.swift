import SwiftUI
import UIKit

struct ScanView: View {
    @EnvironmentObject var store: ListStore
    @Environment(\.dismiss) private var dismiss

    let listID: UUID

    @State private var flash: Double = 0
    @State private var showItems = false

    private var list: ScanList? { store.list(listID) }
    private var canUndo: Bool { !(list?.history.isEmpty ?? true) }

    var body: some View {
        ZStack {
            ScannerView(isActive: !showItems) { code in
                handleScan(code)
            }
            .ignoresSafeArea()

            // Vertical red scan line through the center
            Rectangle()
                .fill(Theme.red)
                .frame(width: 2)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                Spacer()
                footer
            }

            // White flash on scan
            Color.white
                .opacity(flash)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            // Don't re-enable sleep just because the item list was opened on top
            if !showItems {
                UIApplication.shared.isIdleTimerDisabled = false
            }
        }
        .fullScreenCover(isPresented: $showItems) {
            ItemsView(listID: listID)
                .environmentObject(store)
        }
    }

    private var header: some View {
        HStack(spacing: 0) {
            Text(list?.name.uppercased() ?? "")
                .font(.system(size: 20, weight: .heavy))
                .foregroundColor(.black)
                .lineLimit(1)
                .padding(.leading, 20)
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 52, height: 52)
                    .background(Theme.red)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 12)
            .padding(.vertical, 8)
        }
        .frame(maxWidth: .infinity)
        .background(Color.white.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.red).frame(height: 4)
        }
    }

    private var footer: some View {
        HStack(spacing: 0) {
            // Info section: tap to open the full list
            Button {
                showItems = true
            } label: {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ITEMS")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundColor(Theme.red)
                        Text("\(list?.totalCount ?? 0)")
                            .font(.system(size: 36, weight: .black))
                            .foregroundColor(.black)
                    }
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(list?.uniqueCount ?? 0) UNIQUE")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.black)
                        if let last = list?.lastScanned {
                            Text("LAST \(last)")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(Color.black.opacity(0.6))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        HStack(spacing: 6) {
                            Text("VIEW LIST")
                                .font(.system(size: 13, weight: .heavy))
                            Image(systemName: "chevron.up")
                                .font(.system(size: 13, weight: .heavy))
                        }
                        .foregroundColor(Theme.red)
                    }
                }
                .padding(.leading, 20)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Square undo button: removes the last scan
            Button {
                undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 60, height: 60)
                    .background(Theme.red)
            }
            .buttonStyle(.plain)
            .disabled(!canUndo)
            .opacity(canUndo ? 1 : 0.35)
            .padding(.horizontal, 16)
        }
        .frame(maxWidth: .infinity)
        .background(Color.white.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.red).frame(height: 4)
        }
    }

    private func handleScan(_ code: String) {
        store.record(code: code, in: listID)
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        flash = 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.easeOut(duration: 0.35)) {
                flash = 0
            }
        }
    }

    private func undo() {
        store.undoLast(in: listID)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
