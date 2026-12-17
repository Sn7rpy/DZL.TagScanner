import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: ListStore
    @State private var showNewAlert = false
    @State private var newName = ""
    @State private var openID: UUID?

    private let rowInsets = EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("SCANS")
                    .font(.system(size: 34, weight: .black))
                    .foregroundColor(.black)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Rectangle().fill(Theme.red).frame(height: 4)

            List {
                Button {
                    newName = ""
                    showNewAlert = true
                } label: {
                    HStack {
                        Image(systemName: "plus")
                            .font(.system(size: 20, weight: .bold))
                        Text("NEW LIST")
                            .font(.system(size: 18, weight: .heavy))
                        Spacer()
                    }
                    .foregroundColor(.white)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(Theme.red)
                }
                .buttonStyle(.plain)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 16, leading: 20, bottom: 6, trailing: 20))

                if store.lists.isEmpty {
                    Text("No lists yet.")
                        .font(.system(size: 15))
                        .foregroundColor(Color.black.opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }

                ForEach(store.lists) { list in
                    row(for: list)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(rowInsets)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                store.delete(list.id)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .tint(Theme.red)
                            .accessibilityLabel("Delete list")
                        }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(Color.white.ignoresSafeArea())
        .alert("New list", isPresented: $showNewAlert) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Create") {
                openID = store.create(name: newName)
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { openID != nil },
            set: { if !$0 { openID = nil } }
        )) {
            if let id = openID {
                ScanView(listID: id)
                    .environmentObject(store)
            }
        }
    }

    private func row(for list: ScanList) -> some View {
        Button {
            openID = list.id
        } label: {
            HStack(spacing: 0) {
                Rectangle().fill(Theme.red).frame(width: 8)
                VStack(alignment: .leading, spacing: 4) {
                    Text(list.name)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.leading)
                    Text("\(list.totalCount) items · \(list.uniqueCount) unique · \(list.created.formatted(date: .abbreviated, time: .shortened))")
                        .font(.system(size: 13))
                        .foregroundColor(Color.black.opacity(0.6))
                        .multilineTextAlignment(.leading)
                }
                .padding(14)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Theme.red)
                    .padding(.trailing, 14)
            }
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .overlay(Rectangle().stroke(Color.black, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}
