import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: SessionStore
    @Binding var sheet: RootSheet?
    @Environment(\.scenePhase) private var scenePhase
    /// Итог за всё время скрыт по умолчанию и снова прячется, когда приложение уходит в фон.
    @State private var profitHidden = true
    @State private var filter = SessionFilter()

    /// Сессии с учётом фильтров (новые сверху, как в store).
    private var filtered: [PokerSession] { filter.apply(store.sessions) }
    /// «Последние 30 дней» с учётом площадки / лимита / игры.
    private var last30: SessionAnalytics {
        AnalyticsEngine.calculate(AnalyticsEngine.sessions(store.sessions.filter(filter.matchesAttributes), in: .month))
    }

    private var heroTitle: String {
        var parts: [String] = []
        parts.append(filter.period == .all ? "ALL-TIME PROFIT" : "PROFIT · " + filter.periodTitle().uppercased())
        if filter.hasAttributeFilters { parts.append("FILTERED") }
        return parts.joined(separator: " · ")
    }

    private func streakText(_ analytics: SessionAnalytics) -> String {
        let streak = analytics.currentStreak
        if streak == 0 { return "—" }
        return streak > 0 ? "\(streak) W" : "\(-streak) L"
    }

    @ViewBuilder private var liveCard: some View {
        if store.liveSession == nil {
            Button { sheet = .startLive } label: {
                HStack(spacing: 14) {
                    Image(systemName: "play.fill")
                        .font(.title3)
                        .frame(width: 46, height: 46)
                        .background(StraddleTheme.gradient, in: Circle())
                        .foregroundStyle(.white)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Start live session").font(.headline).foregroundStyle(.white)
                        Text("Timer, rebuys and cash-out — nothing to fill in later")
                            .font(.caption).foregroundStyle(StraddleTheme.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(StraddleTheme.secondaryText)
                }
                .straddleCard()
            }
            .buttonStyle(.plain)
        }
    }

    var body: some View {
        // Статистика считается один раз за перерисовку (раньше — при каждом обращении).
        let sessions = filtered
        let analytics = AnalyticsEngine.calculate(sessions)
        ZStack {
            StraddleTheme.background.ignoresSafeArea()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    if !store.sessions.isEmpty {
                        SessionFilterBar(filter: $filter)
                    }
                    hero(analytics)
                    liveCard
                    trend(analytics)
                    quickStats(analytics)
                    recent(sessions)
                }
                .padding()
            }
        }
        .navigationTitle("Straddle")
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { profitHidden = true }
        }
        .navigationDestination(for: UUID.self) { id in SessionDetailView(sessionID: id) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                AddSessionMenu(sheet: $sheet)
            }
        }
    }

    private func hero(_ analytics: SessionAnalytics) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(heroTitle).font(.caption.weight(.semibold)).tracking(1.3).foregroundStyle(StraddleTheme.secondaryText)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                Image(systemName: profitHidden ? "eye.slash" : "eye")
                    .font(.subheadline)
                    .foregroundStyle(StraddleTheme.secondaryText)
            }
            Group {
                if profitHidden {
                    Text("••••••")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundStyle(StraddleTheme.secondaryText)
                } else {
                    ProfitText(value: analytics.totalProfit, font: .system(size: 42, weight: .bold, design: .rounded))
                }
            }
            .contentTransition(.opacity)
            HStack(spacing: 16) {
                Label("\(analytics.sessionCount) sessions", systemImage: "rectangle.stack")
                Label(String(format: "%.1f hours", analytics.totalHours), systemImage: "clock")
            }
            .font(.caption).foregroundStyle(StraddleTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) { profitHidden.toggle() }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(profitHidden ? "Shows profit" : "Hides profit")
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(StraddleTheme.surface)
                .overlay(alignment: .topTrailing) {
                    Circle().fill(StraddleTheme.purple.opacity(0.16)).frame(width: 150).blur(radius: 35).offset(x: 38, y: -55)
                }
        }
        .overlay { RoundedRectangle(cornerRadius: 24).stroke(StraddleTheme.purple.opacity(0.2)) }
    }

    private func trend(_ analytics: SessionAnalytics) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Profit trend").font(.headline).foregroundStyle(.white)
            if store.sessions.isEmpty {
                EmptyStateView(icon: "chart.xyaxis.line", title: "No trend yet", message: "Log your first session to start tracking.", actionTitle: "Add session") { sheet = .newSession }
            } else if analytics.trend.isEmpty {
                Text("No sessions match these filters.")
                    .font(.subheadline).foregroundStyle(StraddleTheme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                ProfitTrendChart(points: analytics.trend)
            }
        }
        .straddleCard()
    }

    private func quickStats(_ analytics: SessionAnalytics) -> some View {
        let last30: SessionAnalytics? = filter.period == .all ? self.last30 : nil
        let columns = [GridItem(.flexible()), GridItem(.flexible())]
        return LazyVGrid(columns: columns, spacing: 12) {
            MetricCard(title: "Hourly rate", value: analytics.hourlyRate.signedCurrencyText, tint: StraddleTheme.cyan)
            MetricCard(title: "Win rate", value: analytics.winRate.formatted(.percent.precision(.fractionLength(0))), tint: StraddleTheme.purple)
            if let last30 {
                MetricCard(title: "Last 30 days", value: last30.totalProfit.signedCurrencyText,
                           tint: last30.totalProfit >= 0 ? StraddleTheme.positive : StraddleTheme.negative)
            } else {
                MetricCard(title: "Avg session", value: analytics.averageProfit.signedCurrencyText,
                           tint: analytics.averageProfit >= 0 ? StraddleTheme.positive : StraddleTheme.negative)
            }
            MetricCard(title: "Streak", value: streakText(analytics), tint: analytics.currentStreak >= 0 ? StraddleTheme.positive : StraddleTheme.negative)
        }
    }

    private func recent(_ filtered: [PokerSession]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent sessions").font(.headline).foregroundStyle(.white)
                Spacer()
                if filter.isActive && !filtered.isEmpty {
                    Text("\(filtered.count) in filter").font(.caption).foregroundStyle(StraddleTheme.secondaryText)
                }
            }
            let recentSessions = Array(filtered.prefix(5))
            if store.sessions.isEmpty {
                Text("Your latest sessions will appear here.").font(.subheadline).foregroundStyle(StraddleTheme.secondaryText).padding(.vertical, 10)
            } else if recentSessions.isEmpty {
                Text("No sessions match these filters.").font(.subheadline).foregroundStyle(StraddleTheme.secondaryText).padding(.vertical, 10)
            } else {
                ForEach(recentSessions) { session in
                    NavigationLink(value: session.id) { SessionRow(session: session) }
                        .buttonStyle(.plain)
                    if session.id != recentSessions.last?.id { Divider().overlay(Color.white.opacity(0.08)) }
                }
            }
        }
        .straddleCard()
    }
}
