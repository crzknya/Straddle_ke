import SwiftUI

/// Строка фильтров-чипов: период, площадка, лимит, игра и «сбросить».
struct SessionFilterBar: View {
    @EnvironmentObject private var store: SessionStore
    @Binding var filter: SessionFilter
    /// На экране аналитики период выбирается своим переключателем — там чип периода не нужен.
    var showsPeriod = true
    @State private var editingCustomRange = false

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if showsPeriod { periodChip }
                attributeChip(placeholder: "All venues", icon: "mappin.and.ellipse", selection: $filter.venue, options: store.recentValues(\.venue, limit: 50))
                attributeChip(placeholder: "All stakes", icon: "dollarsign.circle", selection: $filter.stakes, options: store.recentValues(\.stakes, limit: 50))
                attributeChip(placeholder: "All games", icon: "suit.spade", selection: $filter.game, options: store.recentValues(\.game, limit: 50))
                if showsPeriod ? filter.isActive : filter.hasAttributeFilters {
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            if showsPeriod { filter.period = .all }
                            filter.venue = nil
                            filter.stakes = nil
                            filter.game = nil
                        }
                    } label: {
                        Label("Reset", systemImage: "xmark")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .background(StraddleTheme.surface, in: Capsule())
                            .foregroundStyle(StraddleTheme.secondaryText)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 1)
        }
        .sheet(isPresented: $editingCustomRange) {
            CustomRangeSheet(filter: $filter)
                .presentationDetents([.medium, .large])
        }
    }

    private var periodChip: some View {
        Menu {
            ForEach(FilterPeriod.allCases.filter { $0 != .custom }) { period in
                Button {
                    filter.period = period
                } label: {
                    if filter.period == period { Label(period.rawValue, systemImage: "checkmark") } else { Text(period.rawValue) }
                }
            }
            Divider()
            Button {
                editingCustomRange = true
            } label: {
                Label("Custom range…", systemImage: "calendar")
            }
        } label: {
            chipLabel(filter.periodTitle(), icon: "calendar", active: filter.period != .all)
        }
    }

    private func attributeChip(placeholder: String, icon: String, selection: Binding<String?>, options: [String]) -> some View {
        Menu {
            Button {
                selection.wrappedValue = nil
            } label: {
                if selection.wrappedValue == nil { Label("All", systemImage: "checkmark") } else { Text("All") }
            }
            ForEach(options, id: \.self) { option in
                Button {
                    selection.wrappedValue = option
                } label: {
                    if selection.wrappedValue == option { Label(option, systemImage: "checkmark") } else { Text(option) }
                }
            }
        } label: {
            chipLabel(selection.wrappedValue ?? placeholder, icon: icon, active: selection.wrappedValue != nil)
        }
        .disabled(options.isEmpty)
    }

    private func chipLabel(_ title: String, icon: String, active: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(title).lineLimit(1)
            Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(active ? StraddleTheme.purple.opacity(0.35) : StraddleTheme.surface, in: Capsule())
        .foregroundStyle(active ? Color.white : StraddleTheme.purple)
    }
}

/// Выбор произвольного периода «с — по».
private struct CustomRangeSheet: View {
    @Binding var filter: SessionFilter
    @Environment(\.dismiss) private var dismiss
    @State private var start: Date
    @State private var end: Date

    init(filter: Binding<SessionFilter>) {
        _filter = filter
        _start = State(initialValue: filter.wrappedValue.customStart)
        _end = State(initialValue: filter.wrappedValue.customEnd)
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("From", selection: $start, in: ...end, displayedComponents: .date)
                DatePicker("To", selection: $end, in: start..., displayedComponents: .date)
            }
            .scrollContentBackground(.hidden)
            .background(StraddleTheme.background)
            .navigationTitle("Custom range")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        filter.customStart = start
                        filter.customEnd = end
                        filter.period = .custom
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
