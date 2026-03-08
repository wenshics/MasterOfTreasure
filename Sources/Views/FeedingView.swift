import SwiftUI

struct FeedingView: View {
    @EnvironmentObject var gm: GameManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "0D1A12").ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        avatarStatusCard
                        dailyProgressCard
                        foodTypesCard
                        starvationCard
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Avatar Feeding")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(Color(hex: "34D399"))
                }
            }
        }
    }

    // MARK: - Avatar Status
    private var avatarStatusCard: some View {
        VStack(spacing: 12) {
            Text("🧑‍🍳").font(.system(size: 56))
            Text(gm.dailyFeedingMet ? "Well Fed Today ✅" : "Needs Feeding ⚠️")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(gm.dailyFeedingMet ? Color(hex: "34D399") : .orange)
            Text("Walk over food items on the map to feed your avatar.")
                .font(.system(size: 14))
                .foregroundColor(MOTTheme.textSub)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    // MARK: - Daily Progress
    private var dailyProgressCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Today's Requirements")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            progressRow(label: "🍽 Eatables", current: gm.todayEatables, target: 3,
                        color: gm.todayEatables >= 3 ? Color(hex: "34D399") : .orange)
            progressRow(label: "🥤 Drinks",   current: gm.todayDrinks,   target: 1,
                        color: gm.todayDrinks   >= 1 ? Color(hex: "34D399") : .orange)
        }
        .padding(20)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    private func progressRow(label: String, current: Int, target: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label).font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                Spacer()
                Text("\(min(current, target)) / \(target)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(color)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.1))
                    RoundedRectangle(cornerRadius: 4).fill(color)
                        .frame(width: g.size.width * CGFloat(min(current, target)) / CGFloat(target))
                }
            }
            .frame(height: 8)
        }
    }

    // MARK: - Food Types
    private var foodTypesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Accepted Foods")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            let eatables = FoodType.allCases.filter { !$0.isDrink }
            let drinks   = FoodType.allCases.filter { $0.isDrink }

            VStack(alignment: .leading, spacing: 10) {
                Label("Eatables (need 3/day)", systemImage: "fork.knife")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(MOTTheme.textSub)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                    ForEach(eatables, id: \.self) { food in foodChip(food: food) }
                }
                Label("Drinks (need 1/day)", systemImage: "drop.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(MOTTheme.textSub)
                    .padding(.top, 4)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                    ForEach(drinks, id: \.self) { food in foodChip(food: food) }
                }
            }
        }
        .padding(20)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    private func foodChip(food: FoodType) -> some View {
        VStack(spacing: 4) {
            Text(food.emoji).font(.system(size: 26))
            Text(food.label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(MOTTheme.textSub)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.05))
        .cornerRadius(10)
    }

    // MARK: - Starvation Warning
    private var starvationCard: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange)
                Text("Starvation Counter")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
            }
            HStack(spacing: 0) {
                Text("\(gm.starvationDays)")
                    .font(.system(size: 44, weight: .black, design: .rounded))
                    .foregroundColor(starvationColor)
                Text(" / 200 days")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(MOTTheme.textSub)
                    .padding(.top, 10)
            }
            Text(starvationMessage)
                .font(.system(size: 13))
                .foregroundColor(MOTTheme.textSub)
                .multilineTextAlignment(.center)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
        .overlay(
            RoundedRectangle(cornerRadius: MOTTheme.radius)
                .stroke(gm.starvationDays > 150 ? Color.red.opacity(0.6) :
                        gm.starvationDays > 50  ? Color.orange.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
    }

    private var starvationColor: Color {
        if gm.starvationDays > 150 { return .red }
        if gm.starvationDays > 50  { return .orange }
        return Color(hex: "34D399")
    }

    private var starvationMessage: String {
        if gm.starvationDays == 0    { return "Your avatar is healthy — keep feeding daily!" }
        if gm.starvationDays > 150   { return "⚠️ Critical! Avatar dies in \(200 - gm.starvationDays) days." }
        if gm.starvationDays > 50    { return "Warning: \(200 - gm.starvationDays) days until starvation death." }
        return "\(200 - gm.starvationDays) days remaining before starvation."
    }
}
