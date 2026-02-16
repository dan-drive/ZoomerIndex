;; title: ZoomerIndex
;; version: 1.0.0
;; summary: Gen Z consumption pattern analytics tokenized as tradeable synthetic assets
;; description: This contract creates synthetic assets representing Gen Z consumption patterns.
;; Users can create, trade, and track consumption pattern indices.

;; traits
;;

;; token definitions
;; Define the fungible token for ZoomerIndex shares
(define-fungible-token zoomer-index-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-index-exists (err u105))
(define-constant err-invalid-price (err u106))

;; data vars
;;
(define-data-var next-index-id uint u0)
(define-data-var platform-fee-percent uint u2) ;; 2% platform fee

;; data maps
;;
;; Map to store consumption pattern indices
(define-map consumption-indices
    uint
    {
        name: (string-ascii 50),
        category: (string-ascii 30),
        creator: principal,
        base-price: uint,
        current-price: uint,
        total-supply: uint,
        created-at: uint,
        active: bool
    }
)

;; Map to track user holdings of specific indices
(define-map user-index-holdings
    { user: principal, index-id: uint }
    { shares: uint }
)

;; Map to track trading volume
(define-map index-trading-volume
    uint
    { volume: uint }
)

;; Map to store price history snapshots
(define-map price-snapshots
    { index-id: uint, block-height: uint }
    { price: uint }
)

;; public functions
;;

;; Create a new consumption pattern index
(define-public (create-index (name (string-ascii 50)) (category (string-ascii 30)) (base-price uint) (initial-supply uint))
    (let
        (
            (index-id (var-get next-index-id))
        )
        (asserts! (> base-price u0) err-invalid-price)
        (asserts! (> initial-supply u0) err-invalid-amount)

        ;; Store the new index
        (map-set consumption-indices index-id
            {
                name: name,
                category: category,
                creator: tx-sender,
                base-price: base-price,
                current-price: base-price,
                total-supply: initial-supply,
                created-at: stacks-block-height,
                active: true
            }
        )

        ;; Initialize trading volume
        (map-set index-trading-volume index-id { volume: u0 })

        ;; Mint initial supply to creator
        (try! (ft-mint? zoomer-index-token initial-supply tx-sender))

        ;; Record creator's holdings
        (map-set user-index-holdings
            { user: tx-sender, index-id: index-id }
            { shares: initial-supply }
        )

        ;; Record initial price snapshot
        (map-set price-snapshots
            { index-id: index-id, block-height: stacks-block-height }
            { price: base-price }
        )

        ;; Increment index counter
        (var-set next-index-id (+ index-id u1))

        (ok index-id)
    )
)

;; Buy shares of a consumption index
(define-public (buy-index-shares (index-id uint) (shares uint))
    (let
        (
            (index (unwrap! (map-get? consumption-indices index-id) err-not-found))
            (current-price (get current-price index))
            (total-cost (* shares current-price))
            (current-holdings (default-to { shares: u0 }
                (map-get? user-index-holdings { user: tx-sender, index-id: index-id })))
        )
        (asserts! (get active index) err-unauthorized)
        (asserts! (> shares u0) err-invalid-amount)

        ;; Mint new tokens to buyer
        (try! (ft-mint? zoomer-index-token shares tx-sender))

        ;; Update user holdings
        (map-set user-index-holdings
            { user: tx-sender, index-id: index-id }
            { shares: (+ (get shares current-holdings) shares) }
        )

        ;; Update index total supply
        (map-set consumption-indices index-id
            (merge index { total-supply: (+ (get total-supply index) shares) })
        )

        ;; Update trading volume
        (update-trading-volume index-id shares)

        ;; Update price based on demand (simple bonding curve)
        (try! (update-index-price index-id shares true))

        (ok true)
    )
)

;; Sell shares of a consumption index
(define-public (sell-index-shares (index-id uint) (shares uint))
    (let
        (
            (index (unwrap! (map-get? consumption-indices index-id) err-not-found))
            (current-holdings (unwrap!
                (map-get? user-index-holdings { user: tx-sender, index-id: index-id })
                err-not-found))
        )
        (asserts! (get active index) err-unauthorized)
        (asserts! (>= (get shares current-holdings) shares) err-insufficient-balance)
        (asserts! (> shares u0) err-invalid-amount)

        ;; Burn tokens from seller
        (try! (ft-burn? zoomer-index-token shares tx-sender))

        ;; Update user holdings
        (map-set user-index-holdings
            { user: tx-sender, index-id: index-id }
            { shares: (- (get shares current-holdings) shares) }
        )

        ;; Update index total supply
        (map-set consumption-indices index-id
            (merge index { total-supply: (- (get total-supply index) shares) })
        )

        ;; Update trading volume
        (update-trading-volume index-id shares)

        ;; Update price based on supply (simple bonding curve)
        (try! (update-index-price index-id shares false))

        (ok true)
    )
)

;; Update index price (simple bonding curve mechanism)
(define-public (update-index-price (index-id uint) (shares uint) (is-buy bool))
    (let
        (
            (index (unwrap! (map-get? consumption-indices index-id) err-not-found))
            (current-price (get current-price index))
            (base-price (get base-price index))
            ;; Price impact: 0.1% per share (scaled by 1000 for precision)
            (price-impact (/ (* shares u1) u1000))
            (new-price (if is-buy
                (+ current-price (max-uint u1 (/ (* current-price price-impact) u1000)))
                (- current-price (max-uint u1 (/ (* current-price price-impact) u1000)))))
            ;; Ensure price doesn't go below 50% of base price
            (adjusted-price (max-uint (/ base-price u2) new-price))
        )
        (map-set consumption-indices index-id
            (merge index { current-price: adjusted-price })
        )

        ;; Record price snapshot every 10 blocks
        (if (is-eq (mod stacks-block-height u10) u0)
            (map-set price-snapshots
                { index-id: index-id, block-height: stacks-block-height }
                { price: adjusted-price }
            )
            false
        )

        (ok adjusted-price)
    )
)

;; Update trading volume
(define-private (update-trading-volume (index-id uint) (shares uint))
    (let
        (
            (current-volume (default-to { volume: u0 }
                (map-get? index-trading-volume index-id)))
        )
        (map-set index-trading-volume index-id
            { volume: (+ (get volume current-volume) shares) }
        )
    )
)

;; Toggle index active status (owner only)
(define-public (toggle-index-status (index-id uint))
    (let
        (
            (index (unwrap! (map-get? consumption-indices index-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator index)) err-owner-only)

        (map-set consumption-indices index-id
            (merge index { active: (not (get active index)) })
        )

        (ok true)
    )
)

;; Update platform fee (contract owner only)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set platform-fee-percent new-fee)
        (ok true)
    )
)

;; read only functions
;;

;; Get index details
(define-read-only (get-index-info (index-id uint))
    (map-get? consumption-indices index-id)
)

;; Get user holdings for a specific index
(define-read-only (get-user-holdings (user principal) (index-id uint))
    (default-to { shares: u0 }
        (map-get? user-index-holdings { user: user, index-id: index-id }))
)

;; Get trading volume for an index
(define-read-only (get-trading-volume (index-id uint))
    (default-to { volume: u0 }
        (map-get? index-trading-volume index-id))
)

;; Get price snapshot
(define-read-only (get-price-snapshot (index-id uint) (block uint))
    (map-get? price-snapshots { index-id: index-id, block-height: block })
)

;; Get total token balance
(define-read-only (get-balance (user principal))
    (ok (ft-get-balance zoomer-index-token user))
)

;; Get current index count
(define-read-only (get-index-count)
    (ok (var-get next-index-id))
)

;; Get platform fee
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percent))
)

;; Calculate market cap for an index
(define-read-only (get-index-market-cap (index-id uint))
    (match (map-get? consumption-indices index-id)
        index (ok (* (get current-price index) (get total-supply index)))
        err-not-found
    )
)

;; private functions
;;

;; Helper function to get maximum of two uints
(define-private (max-uint (a uint) (b uint))
    (if (> a b) a b)
)
