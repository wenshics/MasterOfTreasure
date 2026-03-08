import StoreKit
import SwiftUI
import Combine

@MainActor
class StoreKitManager: ObservableObject {
    @Published var products:              [Product] = []
    @Published var subscriptionProducts:  [Product] = []
    @Published var purchasedIDs:          Set<String> = []
    @Published var hasActiveSubscription: Bool = UserDefaults.standard.bool(forKey: "mot.subscriptionActive")
    @Published var isLoading:             Bool = false

    private let goldProductIDs: Set<String> = [
        "com.mot.gold.1k",
        "com.mot.gold.5k",
        "com.mot.gold.20k",
        "com.mot.gold.50k",
        "com.mot.gold.150k",
    ]

    private let lifeProductIDs: Set<String> = [
        "com.mot.lives.1",
        "com.mot.lives.5",
        "com.mot.lives.20",
    ]

    let subscriptionProductIDs: Set<String> = [
        "com.mot.sub.monthly",
        "com.mot.sub.annual",
    ]

    private var updateListenerTask: Task<Void, Error>?

    init() {
        updateListenerTask = listenForTransactions()
        Task { await loadProducts() }
    }

    deinit { updateListenerTask?.cancel() }

    // MARK: - Load Products

    func loadProducts() async {
        isLoading = true
        do {
            let iapIDs  = goldProductIDs.union(lifeProductIDs)
            let fetched = try await Product.products(for: iapIDs)
            products    = fetched.sorted { $0.price < $1.price }

            let subFetched    = try await Product.products(for: subscriptionProductIDs)
            subscriptionProducts = subFetched.sorted { $0.price < $1.price }
        } catch {
            print("StoreKit product load failed: \(error.localizedDescription)")
        }
        isLoading = false
    }

    // MARK: - Subscription Status

    /// Iterates current entitlements and sets `hasActiveSubscription` accordingly.
    func checkSubscriptionStatus() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result else { continue }
            if subscriptionProductIDs.contains(tx.productID), tx.revocationDate == nil {
                active = true
                break
            }
        }
        hasActiveSubscription = active
        UserDefaults.standard.set(active, forKey: "mot.subscriptionActive")
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async throws -> Bool {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            purchasedIDs.insert(transaction.productID)
            await transaction.finish()
            // Refresh subscription status if this was a subscription
            if subscriptionProductIDs.contains(transaction.productID) {
                await checkSubscriptionStatus()
            }
            return true
        case .userCancelled, .pending:
            return false
        @unknown default:
            return false
        }
    }

    // MARK: - Restore

    func restorePurchases() async {
        try? await AppStore.sync()
        await checkSubscriptionStatus()
    }

    // MARK: - Transaction Listener

    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached {
            for await result in Transaction.updates {
                do {
                    let tx = try await self.checkVerified(result)
                    await MainActor.run { self.purchasedIDs.insert(tx.productID) }
                    await tx.finish()
                    if await self.subscriptionProductIDs.contains(tx.productID) {
                        await self.checkSubscriptionStatus()
                    }
                } catch {
                    print("Transaction verification failed: \(error)")
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified: throw StoreError.failedVerification
        case .verified(let value): return value
        }
    }

    enum StoreError: Error { case failedVerification }
}
