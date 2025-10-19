;; title: green-marketplace
;; version: 1.0.0
;; summary: Peer-to-peer carbon credit trading marketplace
;; description: A decentralized marketplace for trading carbon credits with built-in discovery mechanisms

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-credits (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-listing-inactive (err u107))
(define-constant err-self-purchase (err u108))

;; data vars
(define-data-var listing-nonce uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points)

;; data maps
;; Carbon credit balances
(define-map credit-balances
    principal
    uint
)

;; Credit listings for sale
(define-map listings
    uint ;; listing-id
    {
        seller: principal,
        amount: uint,
        price-per-credit: uint,
        active: bool,
        certification-type: (string-ascii 50),
        vintage-year: uint
    }
)

;; Seller profiles for discovery
(define-map seller-profiles
    principal
    {
        name: (string-ascii 100),
        total-sales: uint,
        rating-sum: uint,
        rating-count: uint
    }
)

;; Transaction history
(define-map transaction-history
    uint ;; transaction-id
    {
        listing-id: uint,
        buyer: principal,
        seller: principal,
        amount: uint,
        price-per-credit: uint,
        block-height: uint
    }
)

(define-data-var transaction-nonce uint u0)

;; public functions

;; Mint new carbon credits (only contract owner or verified issuers)
(define-public (mint-credits (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (ok (map-set credit-balances
            recipient
            (+ (default-to u0 (map-get? credit-balances recipient)) amount)
        ))
    )
)

;; Create a listing to sell carbon credits
(define-public (create-listing
    (amount uint)
    (price-per-credit uint)
    (certification-type (string-ascii 50))
    (vintage-year uint)
)
    (let
        (
            (seller-balance (default-to u0 (map-get? credit-balances tx-sender)))
            (new-listing-id (var-get listing-nonce))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (> price-per-credit u0) err-invalid-price)
        (asserts! (>= seller-balance amount) err-insufficient-credits)

        ;; Create the listing
        (map-set listings new-listing-id {
            seller: tx-sender,
            amount: amount,
            price-per-credit: price-per-credit,
            active: true,
            certification-type: certification-type,
            vintage-year: vintage-year
        })

        ;; Increment listing nonce
        (var-set listing-nonce (+ new-listing-id u1))

        ;; Deduct credits from seller's balance (held in escrow)
        (map-set credit-balances tx-sender (- seller-balance amount))

        (ok new-listing-id)
    )
)

;; Purchase carbon credits from a listing
(define-public (purchase-credits (listing-id uint) (amount uint))
    (let
        (
            (listing (unwrap! (map-get? listings listing-id) err-not-found))
            (seller (get seller listing))
            (listing-amount (get amount listing))
            (price-per-credit (get price-per-credit listing))
            (total-price (* amount price-per-credit))
            (platform-fee (/ (* total-price (var-get platform-fee-percentage)) u10000))
            (seller-payment (- total-price platform-fee))
            (buyer-balance (default-to u0 (map-get? credit-balances tx-sender)))
            (new-transaction-id (var-get transaction-nonce))
        )
        ;; Validations
        (asserts! (get active listing) err-listing-inactive)
        (asserts! (not (is-eq tx-sender seller)) err-self-purchase)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount listing-amount) err-insufficient-credits)

        ;; Transfer STX from buyer to seller
        (try! (stx-transfer? seller-payment tx-sender seller))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Update listing or deactivate if fully sold
        (if (is-eq amount listing-amount)
            (map-set listings listing-id (merge listing { active: false, amount: u0 }))
            (map-set listings listing-id (merge listing { amount: (- listing-amount amount) }))
        )

        ;; Transfer credits to buyer
        (map-set credit-balances tx-sender (+ buyer-balance amount))

        ;; Update seller stats
        (update-seller-stats seller amount)

        ;; Record transaction
        (map-set transaction-history new-transaction-id {
            listing-id: listing-id,
            buyer: tx-sender,
            seller: seller,
            amount: amount,
            price-per-credit: price-per-credit,
            block-height: stacks-block-height
        })

        (var-set transaction-nonce (+ new-transaction-id u1))

        (ok new-transaction-id)
    )
)

;; Cancel a listing
(define-public (cancel-listing (listing-id uint))
    (let
        (
            (listing (unwrap! (map-get? listings listing-id) err-not-found))
            (seller (get seller listing))
            (amount (get amount listing))
            (seller-balance (default-to u0 (map-get? credit-balances seller)))
        )
        (asserts! (is-eq tx-sender seller) err-unauthorized)
        (asserts! (get active listing) err-listing-inactive)

        ;; Return credits to seller
        (map-set credit-balances seller (+ seller-balance amount))

        ;; Deactivate listing
        (map-set listings listing-id (merge listing { active: false, amount: u0 }))

        (ok true)
    )
)

;; Set or update seller profile
(define-public (set-seller-profile (name (string-ascii 100)))
    (ok (map-set seller-profiles tx-sender {
        name: name,
        total-sales: (default-to u0 (get total-sales (map-get? seller-profiles tx-sender))),
        rating-sum: (default-to u0 (get rating-sum (map-get? seller-profiles tx-sender))),
        rating-count: (default-to u0 (get rating-count (map-get? seller-profiles tx-sender)))
    }))
)

;; Rate a seller (1-5 stars)
(define-public (rate-seller (seller principal) (rating uint))
    (let
        (
            (profile (default-to
                { name: "", total-sales: u0, rating-sum: u0, rating-count: u0 }
                (map-get? seller-profiles seller)
            ))
        )
        (asserts! (and (>= rating u1) (<= rating u5)) (err u109))

        (ok (map-set seller-profiles seller {
            name: (get name profile),
            total-sales: (get total-sales profile),
            rating-sum: (+ (get rating-sum profile) rating),
            rating-count: (+ (get rating-count profile) u1)
        }))
    )
)

;; Transfer credits to another user
(define-public (transfer-credits (recipient principal) (amount uint))
    (let
        (
            (sender-balance (default-to u0 (map-get? credit-balances tx-sender)))
            (recipient-balance (default-to u0 (map-get? credit-balances recipient)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= sender-balance amount) err-insufficient-credits)

        (map-set credit-balances tx-sender (- sender-balance amount))
        (map-set credit-balances recipient (+ recipient-balance amount))

        (ok true)
    )
)

;; Update platform fee (owner only)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) (err u110)) ;; Max 10%
        (ok (var-set platform-fee-percentage new-fee))
    )
)

;; read only functions

;; Get credit balance
(define-read-only (get-balance (account principal))
    (ok (default-to u0 (map-get? credit-balances account)))
)

;; Get listing details
(define-read-only (get-listing (listing-id uint))
    (ok (map-get? listings listing-id))
)

;; Get seller profile
(define-read-only (get-seller-profile (seller principal))
    (ok (map-get? seller-profiles seller))
)

;; Get transaction details
(define-read-only (get-transaction (transaction-id uint))
    (ok (map-get? transaction-history transaction-id))
)

;; Get current listing nonce (total listings created)
(define-read-only (get-listing-count)
    (ok (var-get listing-nonce))
)

;; Get current transaction nonce (total transactions)
(define-read-only (get-transaction-count)
    (ok (var-get transaction-nonce))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Calculate seller rating
(define-read-only (get-seller-rating (seller principal))
    (let
        (
            (profile (map-get? seller-profiles seller))
        )
        (match profile
            prof
            (if (> (get rating-count prof) u0)
                (ok (some (/ (* (get rating-sum prof) u100) (get rating-count prof))))
                (ok none)
            )
            (ok none)
        )
    )
)

;; private functions

;; Update seller statistics after a sale
(define-private (update-seller-stats (seller principal) (amount uint))
    (let
        (
            (profile (default-to
                { name: "", total-sales: u0, rating-sum: u0, rating-count: u0 }
                (map-get? seller-profiles seller)
            ))
        )
        (map-set seller-profiles seller {
            name: (get name profile),
            total-sales: (+ (get total-sales profile) amount),
            rating-sum: (get rating-sum profile),
            rating-count: (get rating-count profile)
        })
    )
)
