;; Terra Chain - Fractional Real Estate Ownership with Reputation System
;; Built on Stacks Blockchain in Clarity

;; Contract Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-property-not-active (err u105))
(define-constant err-invalid-reputation (err u106))

;; Data Variables
(define-data-var property-id-counter uint u0)
(define-data-var order-id-counter uint u0)

;; Property Structure
(define-map properties 
  { property-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    total-tokens: uint,
    price-per-token: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Fractional Ownership Balances
(define-map token-balances
  { property-id: uint, owner: principal }
  { balance: uint }
)

;; Market Orders
(define-map market-orders
  { order-id: uint }
  {
    property-id: uint,
    seller: principal,
    buyer: (optional principal),
    tokens: uint,
    price-per-token: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Reputation System
(define-map user-reputation
  { user: principal }
  {
    score: uint,
    total-transactions: uint,
    successful-transactions: uint,
    total-volume: uint,
    last-updated: uint
  }
)

;; Transaction History for Reputation
(define-map transaction-history
  { tx-id: uint }
  {
    user: principal,
    property-id: uint,
    transaction-type: (string-ascii 32),
    amount: uint,
    success: bool,
    timestamp: uint
  }
)

(define-data-var tx-id-counter uint u0)

;; Property Management Functions

;; Create a new property for fractional ownership
(define-public (create-property (name (string-ascii 64)) (description (string-ascii 256)) (total-tokens uint) (price-per-token uint))
  (let (
    (new-property-id (+ (var-get property-id-counter) u1))
  )
    (asserts! (> total-tokens u0) err-invalid-amount)
    (asserts! (> price-per-token u0) err-invalid-amount)
    
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        name: name,
        description: description,
        total-tokens: total-tokens,
        price-per-token: price-per-token,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    
    ;; Give all tokens to property creator initially
    (map-set token-balances
      { property-id: new-property-id, owner: tx-sender }
      { balance: total-tokens }
    )
    
    (var-set property-id-counter new-property-id)
    
    ;; Update creator's reputation
    (update-user-reputation tx-sender "property-creation" u0 true)
    
    (ok new-property-id)
  )
)

;; Buy tokens directly from property owner
(define-public (buy-tokens (property-id uint) (tokens uint))
  (let (
    (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    (owner-balance (default-to u0 (get balance (map-get? token-balances { property-id: property-id, owner: (get owner property) }))))
    (buyer-balance (default-to u0 (get balance (map-get? token-balances { property-id: property-id, owner: tx-sender }))))
    (total-cost (* tokens (get price-per-token property)))
  )
    (asserts! (get is-active property) err-property-not-active)
    (asserts! (>= owner-balance tokens) err-insufficient-balance)
    (asserts! (> tokens u0) err-invalid-amount)
    
    ;; Transfer STX from buyer to property owner
    (try! (stx-transfer? total-cost tx-sender (get owner property)))
    
    ;; Update token balances
    (map-set token-balances
      { property-id: property-id, owner: (get owner property) }
      { balance: (- owner-balance tokens) }
    )
    
    (map-set token-balances
      { property-id: property-id, owner: tx-sender }
      { balance: (+ buyer-balance tokens) }
    )
    
    ;; Update reputation for both parties
    (update-user-reputation tx-sender "token-purchase" total-cost true)
    (update-user-reputation (get owner property) "token-sale" total-cost true)
    
    (ok tokens)
  )
)

;; Market Functions

;; Create a sell order
(define-public (create-sell-order (property-id uint) (tokens uint) (price-per-token uint))
  (let (
    (seller-balance (default-to u0 (get balance (map-get? token-balances { property-id: property-id, owner: tx-sender }))))
    (new-order-id (+ (var-get order-id-counter) u1))
  )
    (asserts! (>= seller-balance tokens) err-insufficient-balance)
    (asserts! (> tokens u0) err-invalid-amount)
    (asserts! (> price-per-token u0) err-invalid-amount)
    
    (map-set market-orders
      { order-id: new-order-id }
      {
        property-id: property-id,
        seller: tx-sender,
        buyer: none,
        tokens: tokens,
        price-per-token: price-per-token,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    
    (var-set order-id-counter new-order-id)
    
    (ok new-order-id)
  )
)

;; Execute a buy order
(define-public (execute-buy-order (order-id uint))
  (let (
    (order (unwrap! (map-get? market-orders { order-id: order-id }) err-not-found))
    (seller-balance (default-to u0 (get balance (map-get? token-balances { property-id: (get property-id order), owner: (get seller order) }))))
    (buyer-balance (default-to u0 (get balance (map-get? token-balances { property-id: (get property-id order), owner: tx-sender }))))
    (total-cost (* (get tokens order) (get price-per-token order)))
  )
    (asserts! (get is-active order) err-not-found)
    (asserts! (>= seller-balance (get tokens order)) err-insufficient-balance)
    (asserts! (not (is-eq tx-sender (get seller order))) err-unauthorized)
    
    ;; Transfer STX from buyer to seller
    (try! (stx-transfer? total-cost tx-sender (get seller order)))
    
    ;; Update token balances
    (map-set token-balances
      { property-id: (get property-id order), owner: (get seller order) }
      { balance: (- seller-balance (get tokens order)) }
    )
    
    (map-set token-balances
      { property-id: (get property-id order), owner: tx-sender }
      { balance: (+ buyer-balance (get tokens order)) }
    )
    
    ;; Mark order as completed
    (map-set market-orders
      { order-id: order-id }
      (merge order { buyer: (some tx-sender), is-active: false })
    )
    
    ;; Update reputation for both parties
    (update-user-reputation tx-sender "market-buy" total-cost true)
    (update-user-reputation (get seller order) "market-sell" total-cost true)
    
    (ok order-id)
  )
)

;; Cancel sell order
(define-public (cancel-sell-order (order-id uint))
  (let (
    (order (unwrap! (map-get? market-orders { order-id: order-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get seller order)) err-unauthorized)
    (asserts! (get is-active order) err-not-found)
    
    (map-set market-orders
      { order-id: order-id }
      (merge order { is-active: false })
    )
    
    (ok order-id)
  )
)

;; Utility Functions

;; Helper function to get minimum of two values
(define-private (min-uint (a uint) (b uint))
  (if (<= a b) a b)
)

;; Reputation System Functions

;; Update user reputation based on transaction
(define-private (update-user-reputation (user principal) (tx-type (string-ascii 32)) (amount uint) (success bool))
  (let (
    (current-rep (default-to 
      { score: u100, total-transactions: u0, successful-transactions: u0, total-volume: u0, last-updated: u0 }
      (map-get? user-reputation { user: user })
    ))
    (new-total-tx (+ (get total-transactions current-rep) u1))
    (new-successful-tx (if success (+ (get successful-transactions current-rep) u1) (get successful-transactions current-rep)))
    (new-volume (+ (get total-volume current-rep) amount))
    (success-rate (/ (* new-successful-tx u100) new-total-tx))
    (volume-bonus (min-uint (/ new-volume u1000) u50))
    (new-score (+ success-rate volume-bonus))
    (new-tx-id (+ (var-get tx-id-counter) u1))
  )
    ;; Update reputation score
    (map-set user-reputation
      { user: user }
      {
        score: (min-uint new-score u1000),
        total-transactions: new-total-tx,
        successful-transactions: new-successful-tx,
        total-volume: new-volume,
        last-updated: stacks-block-height
      }
    )
    
    ;; Record transaction history
    (map-set transaction-history
      { tx-id: new-tx-id }
      {
        user: user,
        property-id: u0,
        transaction-type: tx-type,
        amount: amount,
        success: success,
        timestamp: stacks-block-height
      }
    )
    
    (var-set tx-id-counter new-tx-id)
    
    true
  )
)

;; Get user reputation score
(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation { user: user })
)

;; Read-Only Functions

;; Get property details
(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

;; Get user's token balance for a property
(define-read-only (get-token-balance (property-id uint) (owner principal))
  (default-to u0 (get balance (map-get? token-balances { property-id: property-id, owner: owner })))
)

;; Get market order details
(define-read-only (get-market-order (order-id uint))
  (map-get? market-orders { order-id: order-id })
)

;; Get active market orders for a property
(define-read-only (get-property-orders (property-id uint))
  (ok property-id)
)

;; Get current property counter
(define-read-only (get-property-counter)
  (var-get property-id-counter)
)

;; Get current order counter
(define-read-only (get-order-counter)
  (var-get order-id-counter)
)

;; Administrative Functions

;; Update property status (owner only)
(define-public (toggle-property-status (property-id uint))
  (let (
    (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    
    (map-set properties
      { property-id: property-id }
      (merge property { is-active: (not (get is-active property)) })
    )
    
    (ok property-id)
  )
)