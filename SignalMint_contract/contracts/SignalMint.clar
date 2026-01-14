;; title: SignalMint
;; version: 1.0.0
;; summary: Creator economy protocol for minting synthetic tokens tracking influencer platforms
;; description: This contract enables minting of synthetic tokens that track creator performance,
;;              content monetization metrics, and creator fund growth across various platforms.

;; traits
;;

;; token definitions
(define-fungible-token signal-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-token-not-active (err u106))
(define-constant err-invalid-price (err u107))

;; Minimum and maximum values
(define-constant min-token-price u1000)
(define-constant max-supply u1000000000000) ;; 1 trillion micro-tokens

;; data vars
(define-data-var total-creators uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points)

;; data maps

;; Creator profile tracking
(define-map creators
  principal
  {
    name: (string-ascii 50),
    platform: (string-ascii 30),
    is-active: bool,
    total-minted: uint,
    fund-balance: uint,
    created-at: uint
  }
)

;; Synthetic tokens for each creator
(define-map creator-tokens
  principal ;; creator address
  {
    token-price: uint,
    total-supply: uint,
    market-cap: uint,
    performance-score: uint, ;; 0-10000 (basis points, 100 = 1.00)
    last-updated: uint
  }
)

;; Token holder balances per creator
(define-map token-balances
  { holder: principal, creator: principal }
  { balance: uint }
)

;; Platform metrics for creators
(define-map platform-metrics
  principal ;; creator address
  {
    followers: uint,
    engagement-rate: uint, ;; basis points
    content-count: uint,
    monthly-revenue: uint
  }
)

;; Revenue tracking
(define-map creator-revenue
  { creator: principal, period: uint }
  { amount: uint }
)

;; public functions

;; Register as a creator
(define-public (register-creator (name (string-ascii 50)) (platform (string-ascii 30)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? creators caller)) err-already-exists)
    (map-set creators caller {
      name: name,
      platform: platform,
      is-active: true,
      total-minted: u0,
      fund-balance: u0,
      created-at: stacks-block-height
    })
    (var-set total-creators (+ (var-get total-creators) u1))
    (ok true)
  )
)

;; Initialize creator token
(define-public (initialize-creator-token (initial-price uint) (initial-supply uint))
  (let
    (
      (caller tx-sender)
      (creator-info (unwrap! (map-get? creators caller) err-not-found))
    )
    (asserts! (get is-active creator-info) err-token-not-active)
    (asserts! (>= initial-price min-token-price) err-invalid-price)
    (asserts! (> initial-supply u0) err-invalid-amount)
    (asserts! (<= initial-supply max-supply) err-invalid-amount)
    (asserts! (is-none (map-get? creator-tokens caller)) err-already-exists)

    (map-set creator-tokens caller {
      token-price: initial-price,
      total-supply: initial-supply,
      market-cap: (* initial-price initial-supply),
      performance-score: u5000, ;; Start at 50.00
      last-updated: stacks-block-height
    })

    ;; Mint initial supply to creator
    (map-set token-balances { holder: caller, creator: caller } { balance: initial-supply })

    (ok true)
  )
)

;; Update platform metrics
(define-public (update-metrics
  (followers uint)
  (engagement-rate uint)
  (content-count uint)
  (monthly-revenue uint))
  (let
    (
      (caller tx-sender)
      (creator-info (unwrap! (map-get? creators caller) err-not-found))
    )
    (asserts! (get is-active creator-info) err-token-not-active)

    (map-set platform-metrics caller {
      followers: followers,
      engagement-rate: engagement-rate,
      content-count: content-count,
      monthly-revenue: monthly-revenue
    })

    ;; Update performance score based on metrics
    (update-performance-score caller followers engagement-rate content-count monthly-revenue)
  )
)

;; Update performance score (internal calculation)
(define-private (update-performance-score
  (creator principal)
  (followers uint)
  (engagement-rate uint)
  (content-count uint)
  (monthly-revenue uint))
  (let
    (
      (token-info (unwrap! (map-get? creator-tokens creator) err-not-found))
      ;; Calculate weighted performance score
      (follower-score (/ followers u1000)) ;; Normalize followers
      (engagement-score engagement-rate) ;; Already in basis points
      (content-score (* content-count u100)) ;; Weight content
      (revenue-score (/ monthly-revenue u100000)) ;; Normalize revenue

      ;; Weighted average (can be adjusted)
      (new-score (/ (+
        (* follower-score u25)
        (* engagement-score u25)
        (* content-score u25)
        (* revenue-score u25)
      ) u100))

      ;; Cap at 10000 (100.00)
      (capped-score (if (> new-score u10000) u10000 new-score))
    )
    (map-set creator-tokens creator
      (merge token-info {
        performance-score: capped-score,
        last-updated: stacks-block-height
      })
    )
    (ok capped-score)
  )
)

;; Mint new creator tokens based on performance
(define-public (mint-tokens (amount uint))
  (let
    (
      (caller tx-sender)
      (creator-info (unwrap! (map-get? creators caller) err-not-found))
      (token-info (unwrap! (map-get? creator-tokens caller) err-not-found))
      (current-balance (default-to { balance: u0 }
        (map-get? token-balances { holder: caller, creator: caller })))
    )
    (asserts! (get is-active creator-info) err-token-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= (+ (get total-supply token-info) amount) max-supply) err-invalid-amount)

    ;; Update token supply
    (map-set creator-tokens caller
      (merge token-info {
        total-supply: (+ (get total-supply token-info) amount),
        market-cap: (* (get token-price token-info) (+ (get total-supply token-info) amount))
      })
    )

    ;; Update creator balance
    (map-set token-balances { holder: caller, creator: caller }
      { balance: (+ (get balance current-balance) amount) }
    )

    ;; Update creator stats
    (map-set creators caller
      (merge creator-info { total-minted: (+ (get total-minted creator-info) amount) })
    )

    (ok amount)
  )
)

;; Transfer creator tokens
(define-public (transfer-tokens (creator principal) (recipient principal) (amount uint))
  (let
    (
      (sender tx-sender)
      (sender-balance (default-to { balance: u0 }
        (map-get? token-balances { holder: sender, creator: creator })))
      (recipient-balance (default-to { balance: u0 }
        (map-get? token-balances { holder: recipient, creator: creator })))
    )
    (asserts! (>= (get balance sender-balance) amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)

    ;; Update sender balance
    (map-set token-balances { holder: sender, creator: creator }
      { balance: (- (get balance sender-balance) amount) }
    )

    ;; Update recipient balance
    (map-set token-balances { holder: recipient, creator: creator }
      { balance: (+ (get balance recipient-balance) amount) }
    )

    (ok amount)
  )
)

;; Update token price based on performance
(define-public (update-token-price (new-price uint))
  (let
    (
      (caller tx-sender)
      (token-info (unwrap! (map-get? creator-tokens caller) err-not-found))
      (creator-info (unwrap! (map-get? creators caller) err-not-found))
    )
    (asserts! (get is-active creator-info) err-token-not-active)
    (asserts! (>= new-price min-token-price) err-invalid-price)

    (map-set creator-tokens caller
      (merge token-info {
        token-price: new-price,
        market-cap: (* new-price (get total-supply token-info)),
        last-updated: stacks-block-height
      })
    )

    (ok new-price)
  )
)

;; Add funds to creator fund
(define-public (add-to-creator-fund (amount uint))
  (let
    (
      (caller tx-sender)
      (creator-info (unwrap! (map-get? creators caller) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)

    (map-set creators caller
      (merge creator-info { fund-balance: (+ (get fund-balance creator-info) amount) })
    )

    (ok amount)
  )
)

;; Withdraw from creator fund
(define-public (withdraw-from-fund (amount uint))
  (let
    (
      (caller tx-sender)
      (creator-info (unwrap! (map-get? creators caller) err-not-found))
    )
    (asserts! (>= (get fund-balance creator-info) amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)

    (map-set creators caller
      (merge creator-info { fund-balance: (- (get fund-balance creator-info) amount) })
    )

    (ok amount)
  )
)

;; Toggle creator active status (owner only)
(define-public (set-creator-status (creator principal) (active bool))
  (let
    (
      (creator-info (unwrap! (map-get? creators creator) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set creators creator
      (merge creator-info { is-active: active })
    )

    (ok active)
  )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok new-fee)
  )
)

;; read only functions

;; Get creator info
(define-read-only (get-creator-info (creator principal))
  (ok (map-get? creators creator))
)

;; Get creator token info
(define-read-only (get-creator-token-info (creator principal))
  (ok (map-get? creator-tokens creator))
)

;; Get token balance for holder
(define-read-only (get-token-balance (holder principal) (creator principal))
  (ok (default-to { balance: u0 }
    (map-get? token-balances { holder: holder, creator: creator })))
)

;; Get platform metrics
(define-read-only (get-platform-metrics (creator principal))
  (ok (map-get? platform-metrics creator))
)

;; Get total creators
(define-read-only (get-total-creators)
  (ok (var-get total-creators))
)

;; Get platform fee
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Calculate market cap
(define-read-only (calculate-market-cap (creator principal))
  (let
    (
      (token-info (unwrap! (map-get? creator-tokens creator) err-not-found))
    )
    (ok (* (get token-price token-info) (get total-supply token-info)))
  )
)

;; private functions

;; Helper to check if creator exists
(define-private (creator-exists (creator principal))
  (is-some (map-get? creators creator))
)
