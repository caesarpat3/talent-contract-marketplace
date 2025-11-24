;; Talent Contract Marketplace - Core Contract
;; Platform for creators to tokenize future earnings and allow supporters to invest

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-percentage (err u106))
(define-constant err-contract-paused (err u107))
(define-constant err-minimum-not-met (err u108))

(define-constant max-percentage u10000) ;; 100.00% represented as basis points
(define-constant minimum-investment u1000000) ;; 1 STX minimum investment

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var next-creator-id uint u1)
(define-data-var next-token-id uint u1)
(define-data-var total-tokens-issued uint u0)
(define-data-var total-revenue-distributed uint u0)

;; Data Maps

;; Creator Profile Storage
(define-map creators
  { creator-id: uint }
  {
    creator-address: principal,
    total-tokens-issued: uint,
    total-revenue-received: uint,
    total-revenue-distributed: uint,
    revenue-share-percentage: uint,
    active: bool,
    created-at: uint
  }
)

;; Creator Address to ID lookup
(define-map creator-address-to-id
  { creator: principal }
  { creator-id: uint }
)

;; Token Holdings
(define-map token-holdings
  { creator-id: uint, investor: principal }
  { balance: uint, invested-amount: uint, total-returns: uint }
)

;; Revenue Distribution Records
(define-map revenue-distributions
  { creator-id: uint, distribution-id: uint }
  {
    amount: uint,
    timestamp: uint,
    total-tokens-at-distribution: uint
  }
)

;; Distribution counter per creator
(define-map creator-distribution-count
  { creator-id: uint }
  { count: uint }
)

;; Investor position tracking
(define-map investor-positions
  { investor: principal }
  {
    total-invested: uint,
    total-returns: uint,
    active-creator-count: uint
  }
)

;; Public Functions

;; Register as a creator and set revenue share percentage
(define-public (register-creator (revenue-share-percentage uint))
  (let
    (
      (creator-id (var-get next-creator-id))
      (caller tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? creator-address-to-id { creator: caller })) err-already-exists)
    (asserts! (and (> revenue-share-percentage u0) (<= revenue-share-percentage max-percentage)) err-invalid-percentage)
    
    (map-set creators
      { creator-id: creator-id }
      {
        creator-address: caller,
        total-tokens-issued: u0,
        total-revenue-received: u0,
        total-revenue-distributed: u0,
        revenue-share-percentage: revenue-share-percentage,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    (map-set creator-address-to-id
      { creator: caller }
      { creator-id: creator-id }
    )
    
    (var-set next-creator-id (+ creator-id u1))
    (ok creator-id)
  )
)

;; Invest in a creator by purchasing their future earnings tokens
(define-public (invest-in-creator (creator-id uint) (amount uint))
  (let
    (
      (investor tx-sender)
      (creator-data (unwrap! (map-get? creators { creator-id: creator-id }) err-not-found))
      (current-holding (default-to 
        { balance: u0, invested-amount: u0, total-returns: u0 }
        (map-get? token-holdings { creator-id: creator-id, investor: investor })
      ))
      (investor-data (default-to
        { total-invested: u0, total-returns: u0, active-creator-count: u0 }
        (map-get? investor-positions { investor: investor })
      ))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get active creator-data) err-not-found)
    (asserts! (>= amount minimum-investment) err-minimum-not-met)
    
    ;; Transfer STX from investor to contract
    (try! (stx-transfer? amount investor (as-contract tx-sender)))
    
    ;; Update token holdings
    (map-set token-holdings
      { creator-id: creator-id, investor: investor }
      {
        balance: (+ (get balance current-holding) amount),
        invested-amount: (+ (get invested-amount current-holding) amount),
        total-returns: (get total-returns current-holding)
      }
    )
    
    ;; Update creator data
    (map-set creators
      { creator-id: creator-id }
      (merge creator-data { total-tokens-issued: (+ (get total-tokens-issued creator-data) amount) })
    )
    
    ;; Update investor position
    (map-set investor-positions
      { investor: investor }
      {
        total-invested: (+ (get total-invested investor-data) amount),
        total-returns: (get total-returns investor-data),
        active-creator-count: (if (is-eq (get balance current-holding) u0)
          (+ (get active-creator-count investor-data) u1)
          (get active-creator-count investor-data)
        )
      }
    )
    
    (var-set total-tokens-issued (+ (var-get total-tokens-issued) amount))
    (ok true)
  )
)

;; Creator distributes revenue to token holders
(define-public (distribute-revenue (amount uint))
  (let
    (
      (caller tx-sender)
      (creator-id-response (map-get? creator-address-to-id { creator: caller }))
      (creator-id (get creator-id (unwrap! creator-id-response err-unauthorized)))
      (creator-data (unwrap! (map-get? creators { creator-id: creator-id }) err-not-found))
      (distribution-count (default-to u0 (get count (map-get? creator-distribution-count { creator-id: creator-id }))))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get active creator-data) err-unauthorized)
    
    ;; Transfer revenue from creator to contract
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    ;; Record distribution
    (map-set revenue-distributions
      { creator-id: creator-id, distribution-id: (+ distribution-count u1) }
      {
        amount: amount,
        timestamp: stacks-block-height,
        total-tokens-at-distribution: (get total-tokens-issued creator-data)
      }
    )
    
    (map-set creator-distribution-count
      { creator-id: creator-id }
      { count: (+ distribution-count u1) }
    )
    
    ;; Update creator statistics
    (map-set creators
      { creator-id: creator-id }
      (merge creator-data {
        total-revenue-received: (+ (get total-revenue-received creator-data) amount),
        total-revenue-distributed: (+ (get total-revenue-distributed creator-data) amount)
      })
    )
    
    (var-set total-revenue-distributed (+ (var-get total-revenue-distributed) amount))
    (ok true)
  )
)

;; Investor claims their share of distributed revenue
(define-public (claim-revenue (creator-id uint))
  (let
    (
      (investor tx-sender)
      (creator-data (unwrap! (map-get? creators { creator-id: creator-id }) err-not-found))
      (holding (unwrap! (map-get? token-holdings { creator-id: creator-id, investor: investor }) err-not-found))
      (total-tokens (get total-tokens-issued creator-data))
      (total-distributed (get total-revenue-distributed creator-data))
      (investor-share (if (> total-tokens u0)
        (/ (* (get balance holding) total-distributed) total-tokens)
        u0
      ))
      (claimable-amount (if (> investor-share (get total-returns holding))
        (- investor-share (get total-returns holding))
        u0
      ))
      (investor-data (unwrap! (map-get? investor-positions { investor: investor }) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> claimable-amount u0) err-invalid-amount)
    
    ;; Transfer revenue to investor
    (try! (as-contract (stx-transfer? claimable-amount tx-sender investor)))
    
    ;; Update holdings
    (map-set token-holdings
      { creator-id: creator-id, investor: investor }
      (merge holding { total-returns: (+ (get total-returns holding) claimable-amount) })
    )
    
    ;; Update investor position
    (map-set investor-positions
      { investor: investor }
      (merge investor-data { total-returns: (+ (get total-returns investor-data) claimable-amount) })
    )
    
    (ok claimable-amount)
  )
)

;; Admin function to pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin function to unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Read-Only Functions

;; Get creator information
(define-read-only (get-creator-info (creator-id uint))
  (ok (map-get? creators { creator-id: creator-id }))
)

;; Get creator ID by address
(define-read-only (get-creator-id (creator principal))
  (ok (map-get? creator-address-to-id { creator: creator }))
)

;; Get investor holding for specific creator
(define-read-only (get-investor-holding (creator-id uint) (investor principal))
  (ok (map-get? token-holdings { creator-id: creator-id, investor: investor }))
)

;; Get investor position summary
(define-read-only (get-investor-position (investor principal))
  (ok (map-get? investor-positions { investor: investor }))
)

;; Calculate claimable revenue for investor
(define-read-only (get-claimable-revenue (creator-id uint) (investor principal))
  (let
    (
      (creator-data (unwrap! (map-get? creators { creator-id: creator-id }) err-not-found))
      (holding (unwrap! (map-get? token-holdings { creator-id: creator-id, investor: investor }) err-not-found))
      (total-tokens (get total-tokens-issued creator-data))
      (total-distributed (get total-revenue-distributed creator-data))
      (investor-share (if (> total-tokens u0)
        (/ (* (get balance holding) total-distributed) total-tokens)
        u0
      ))
      (claimable (if (> investor-share (get total-returns holding))
        (- investor-share (get total-returns holding))
        u0
      ))
    )
    (ok claimable)
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-tokens-issued: (var-get total-tokens-issued),
    total-revenue-distributed: (var-get total-revenue-distributed),
    next-creator-id: (var-get next-creator-id),
    contract-paused: (var-get contract-paused)
  })
)

;; Get distribution info
(define-read-only (get-distribution-info (creator-id uint) (distribution-id uint))
  (ok (map-get? revenue-distributions { creator-id: creator-id, distribution-id: distribution-id }))
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

