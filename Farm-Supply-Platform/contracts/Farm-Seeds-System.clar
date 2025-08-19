;; Decentralized Agricultural Seeds Trading Platform Smart Contract
;; A comprehensive peer-to-peer marketplace for agricultural seed trading with quality assurance,
;; reputation management, dispute resolution, and escrow-based secure transactions

;; CONTRACT INITIALIZATION
(define-constant contract-administrator tx-sender)

;; ERROR CONSTANTS
(define-constant ERR-OWNER-ONLY-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u103))
(define-constant ERR-INVALID-AMOUNT-PROVIDED (err u104))
(define-constant ERR-RESOURCE-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-STATUS-TRANSITION (err u106))
(define-constant ERR-LISTING-EXPIRED (err u107))
(define-constant ERR-INVALID-RATING-VALUE (err u108))
(define-constant ERR-RATING-ALREADY-SUBMITTED (err u109))
(define-constant ERR-DISPUTE-ALREADY-EXISTS (err u110))
(define-constant ERR-INVALID-DISPUTE-RESOLUTION (err u111))
(define-constant ERR-INVALID-INPUT-PROVIDED (err u112))

;; TRANSACTION STATUS CONSTANTS
(define-constant order-status-pending u0)
(define-constant order-status-confirmed u1)
(define-constant order-status-in-transit u2)
(define-constant order-status-delivered u3)
(define-constant order-status-completed u4)
(define-constant order-status-under-dispute u5)
(define-constant order-status-cancelled u6)

;; MARKETPLACE CONFIGURATION
(define-data-var next-available-listing-id uint u1)
(define-data-var next-available-order-id uint u1)
(define-data-var next-available-dispute-id uint u1)
(define-data-var platform-commission-rate uint u250) ;; 2.5% in basis points
(define-data-var minimum-seller-stake uint u1000000) ;; 1 STX minimum stake requirement

;; CORE DATA STRUCTURES

;; Agricultural seed listing information
(define-map agricultural-seed-listings
    { listing-identifier: uint }
    {
        seed-vendor: principal,
        crop-species: (string-ascii 50),
        seed-variety: (string-ascii 50),
        product-description: (string-ascii 500),
        unit-price: uint,
        quantity-available: uint,
        germination-percentage: uint, ;; 0-100%
        days-to-harvest: uint,
        organic-certification-status: bool,
        listing-created-at: uint,
        listing-expires-at: uint,
        current-status: uint
    }
)

;; Purchase transaction records
(define-map seed-purchase-orders
    { order-identifier: uint }
    {
        associated-listing-id: uint,
        purchasing-customer: principal,
        selling-vendor: principal,
        ordered-quantity: uint,
        total-purchase-amount: uint,
        delivery-address: (string-ascii 200),
        order-created-at: uint,
        shipment-dispatched-at: (optional uint),
        package-delivered-at: (optional uint),
        transaction-status: uint
    }
)

;; Vendor reputation and performance metrics
(define-map vendor-reputation-profiles
    { vendor-address: principal }
    {
        completed-transactions: uint,
        received-ratings-count: uint,
        weighted-average-rating: uint, ;; Scaled by 100 (450 = 4.5 stars)
        staked-amount: uint,
        overall-reputation-score: uint,
        profile-created-at: uint
    }
)

;; Customer feedback and reviews
(define-map transaction-feedback-records
    { order-reference: uint, reviewer-address: principal }
    {
        star-rating: uint, ;; 1-5 stars
        written-review: (string-ascii 500),
        feedback-submitted-at: uint
    }
)

;; Dispute resolution records
(define-map marketplace-disputes
    { dispute-reference: uint }
    {
        disputed-order-id: uint,
        dispute-initiator: principal,
        dispute-respondent: principal,
        complaint-reason: (string-ascii 500),
        supporting-evidence: (string-ascii 1000),
        dispute-filed-at: uint,
        dispute-resolved-at: (optional uint),
        resolution-outcome: (optional (string-ascii 500)),
        resolved-by-moderator: (optional principal)
    }
)

;; Secure payment escrow balances
(define-map transaction-escrow-funds
    { escrow-order-id: uint }
    { held-amount: uint }
)

;; Vendor security deposits
(define-map vendor-security-stakes
    { staking-vendor: principal }
    { deposited-amount: uint }
)

;; INPUT VALIDATION UTILITIES

;; Validates that string inputs contain meaningful content
(define-private (validate-string-input (input-text (string-ascii 1000)))
    (> (len input-text) u0)
)

;; Ensures numeric inputs fall within acceptable ranges
(define-private (validate-numeric-range (input-value uint) (minimum-allowed uint) (maximum-allowed uint))
    (and (>= input-value minimum-allowed) (<= input-value maximum-allowed))
)

;; Confirms listing ID exists and references valid data
(define-private (validate-listing-exists (listing-ref uint))
    (and 
        (> listing-ref u0)
        (< listing-ref (var-get next-available-listing-id))
        (is-some (map-get? agricultural-seed-listings { listing-identifier: listing-ref }))
    )
)

;; Confirms order ID exists and references valid transaction
(define-private (validate-order-exists (order-ref uint))
    (and 
        (> order-ref u0)
        (< order-ref (var-get next-available-order-id))
        (is-some (map-get? seed-purchase-orders { order-identifier: order-ref }))
    )
)

;; Confirms dispute ID exists and references valid case
(define-private (validate-dispute-exists (dispute-ref uint))
    (and 
        (> dispute-ref u0)
        (< dispute-ref (var-get next-available-dispute-id))
        (is-some (map-get? marketplace-disputes { dispute-reference: dispute-ref }))
    )
)

;; PUBLIC READ-ONLY FUNCTIONS

;; Retrieves detailed listing information
(define-read-only (fetch-listing-details (listing-ref uint))
    (map-get? agricultural-seed-listings { listing-identifier: listing-ref })
)

;; Retrieves comprehensive order information
(define-read-only (fetch-order-details (order-ref uint))
    (map-get? seed-purchase-orders { order-identifier: order-ref })
)

;; Retrieves vendor profile and reputation data
(define-read-only (fetch-vendor-profile (vendor-address principal))
    (map-get? vendor-reputation-profiles { vendor-address: vendor-address })
)

;; Retrieves specific rating for order-reviewer combination
(define-read-only (fetch-transaction-rating (order-ref uint) (reviewer-address principal))
    (map-get? transaction-feedback-records { order-reference: order-ref, reviewer-address: reviewer-address })
)

;; Retrieves dispute case information
(define-read-only (fetch-dispute-details (dispute-ref uint))
    (map-get? marketplace-disputes { dispute-reference: dispute-ref })
)

;; Retrieves escrow balance for specific order
(define-read-only (fetch-escrow-balance (order-ref uint))
    (map-get? transaction-escrow-funds { escrow-order-id: order-ref })
)

;; Retrieves vendor's staked security deposit
(define-read-only (fetch-vendor-stake (vendor-address principal))
    (map-get? vendor-security-stakes { staking-vendor: vendor-address })
)

;; Returns current platform commission rate
(define-read-only (get-current-commission-rate)
    (var-get platform-commission-rate)
)

;; Returns minimum required stake for vendors
(define-read-only (get-minimum-stake-requirement)
    (var-get minimum-seller-stake)
)

;; Calculates platform fee for given transaction amount
(define-read-only (calculate-platform-fee (transaction-amount uint))
    (/ (* transaction-amount (var-get platform-commission-rate)) u10000)
)

;; VENDOR REGISTRATION AND MANAGEMENT

;; Registers new vendor with required security stake
(define-public (register-as-seed-vendor (security-deposit uint))
    (let (
        (existing-stake (default-to u0 (get deposited-amount (map-get? vendor-security-stakes { staking-vendor: tx-sender }))))
        (current-profile (map-get? vendor-reputation-profiles { vendor-address: tx-sender }))
        (validated-deposit security-deposit)
    )
        ;; Input validation checks
        (asserts! (validate-numeric-range validated-deposit (var-get minimum-seller-stake) u1000000000000) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (>= validated-deposit (var-get minimum-seller-stake)) ERR-INVALID-AMOUNT-PROVIDED)
        
        ;; Transfer security deposit to contract
        (try! (stx-transfer? validated-deposit tx-sender (as-contract tx-sender)))
        
        ;; Update vendor's total stake
        (map-set vendor-security-stakes
            { staking-vendor: tx-sender }
            { deposited-amount: (+ existing-stake validated-deposit) }
        )
        
        ;; Initialize or update vendor profile
        (match current-profile
            existing-vendor-profile
                (map-set vendor-reputation-profiles
                    { vendor-address: tx-sender }
                    (merge existing-vendor-profile { staked-amount: (+ (get staked-amount existing-vendor-profile) validated-deposit) })
                )
            (map-set vendor-reputation-profiles
                { vendor-address: tx-sender }
                {
                    completed-transactions: u0,
                    received-ratings-count: u0,
                    weighted-average-rating: u0,
                    staked-amount: validated-deposit,
                    overall-reputation-score: u0,
                    profile-created-at: block-height
                }
            )
        )
        
        (ok true)
    )
)

;; SEED LISTING MANAGEMENT

;; Creates new agricultural seed listing
(define-public (create-seed-listing 
    (crop-species (string-ascii 50))
    (seed-variety (string-ascii 50))
    (product-description (string-ascii 500))
    (unit-price uint)
    (quantity-available uint)
    (germination-percentage uint)
    (days-to-harvest uint)
    (organic-certification-status bool)
    (listing-duration-blocks uint)
)
    (let (
        (new-listing-id (var-get next-available-listing-id))
        (vendor-profile (map-get? vendor-reputation-profiles { vendor-address: tx-sender }))
        (validated-species crop-species)
        (validated-variety seed-variety)
        (validated-description product-description)
        (validated-price unit-price)
        (validated-quantity quantity-available)
        (validated-germination germination-percentage)
        (validated-harvest-time days-to-harvest)
        (validated-duration listing-duration-blocks)
    )
        ;; Comprehensive input validation
        (asserts! (validate-string-input validated-species) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-input validated-variety) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-input validated-description) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-numeric-range validated-price u1 u1000000000000) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-numeric-range validated-quantity u1 u1000000000) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-numeric-range validated-germination u0 u100) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-numeric-range validated-harvest-time u1 u1000) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-numeric-range validated-duration u1 u1000000) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Business logic validation
        (asserts! (> validated-quantity u0) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (> validated-price u0) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (<= validated-germination u100) ERR-INVALID-RATING-VALUE)
        (asserts! (> validated-duration u0) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (is-some vendor-profile) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Create new seed listing
        (map-set agricultural-seed-listings
            { listing-identifier: new-listing-id }
            {
                seed-vendor: tx-sender,
                crop-species: validated-species,
                seed-variety: validated-variety,
                product-description: validated-description,
                unit-price: validated-price,
                quantity-available: validated-quantity,
                germination-percentage: validated-germination,
                days-to-harvest: validated-harvest-time,
                organic-certification-status: organic-certification-status,
                listing-created-at: block-height,
                listing-expires-at: (+ block-height validated-duration),
                current-status: order-status-pending
            }
        )
        
        ;; Increment listing counter
        (var-set next-available-listing-id (+ new-listing-id u1))
        
        (ok new-listing-id)
    )
)

;; Removes active listing from marketplace
(define-public (cancel-seed-listing (listing-ref uint))
    (let (
        (validated-listing-id listing-ref)
        (target-listing (unwrap! (map-get? agricultural-seed-listings { listing-identifier: validated-listing-id }) ERR-RESOURCE-NOT-FOUND))
    )
        ;; Input validation
        (asserts! (validate-listing-exists validated-listing-id) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Authorization and status checks
        (asserts! (is-eq tx-sender (get seed-vendor target-listing)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get current-status target-listing) order-status-pending) ERR-INVALID-STATUS-TRANSITION)
        
        ;; Update listing status to cancelled
        (map-set agricultural-seed-listings
            { listing-identifier: validated-listing-id }
            (merge target-listing { current-status: order-status-cancelled })
        )
        
        (ok true)
    )
)

;; SEED PURCHASING AND ORDER MANAGEMENT

;; Processes seed purchase and creates order
(define-public (purchase-agricultural-seeds 
    (listing-ref uint) 
    (desired-quantity uint)
    (delivery-address (string-ascii 200))
)
    (let (
        (validated-listing-id listing-ref)
        (validated-quantity desired-quantity)
        (validated-address delivery-address)
        (target-listing (unwrap! (map-get? agricultural-seed-listings { listing-identifier: validated-listing-id }) ERR-RESOURCE-NOT-FOUND))
        (new-order-id (var-get next-available-order-id))
        (total-cost (* (get unit-price target-listing) validated-quantity))
        (platform-fee (calculate-platform-fee total-cost))
        (vendor-payment (- total-cost platform-fee))
    )
        ;; Input validation
        (asserts! (validate-listing-exists validated-listing-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-numeric-range validated-quantity u1 u1000000000) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-input validated-address) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Business logic validation
        (asserts! (is-eq (get current-status target-listing) order-status-pending) ERR-INVALID-STATUS-TRANSITION)
        (asserts! (>= (get quantity-available target-listing) validated-quantity) ERR-INSUFFICIENT-BALANCE)
        (asserts! (< block-height (get listing-expires-at target-listing)) ERR-LISTING-EXPIRED)
        (asserts! (> validated-quantity u0) ERR-INVALID-AMOUNT-PROVIDED)
        
        ;; Transfer payment to escrow account
        (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
        
        ;; Store funds in escrow tracking
        (map-set transaction-escrow-funds
            { escrow-order-id: new-order-id }
            { held-amount: total-cost }
        )
        
        ;; Create purchase order record
        (map-set seed-purchase-orders
            { order-identifier: new-order-id }
            {
                associated-listing-id: validated-listing-id,
                purchasing-customer: tx-sender,
                selling-vendor: (get seed-vendor target-listing),
                ordered-quantity: validated-quantity,
                total-purchase-amount: total-cost,
                delivery-address: validated-address,
                order-created-at: block-height,
                shipment-dispatched-at: none,
                package-delivered-at: none,
                transaction-status: order-status-confirmed
            }
        )
        
        ;; Update listing inventory and status
        (map-set agricultural-seed-listings
            { listing-identifier: validated-listing-id }
            (merge target-listing { 
                quantity-available: (- (get quantity-available target-listing) validated-quantity),
                current-status: (if (is-eq (- (get quantity-available target-listing) validated-quantity) u0) order-status-confirmed order-status-pending)
            })
        )
        
        ;; Increment order counter
        (var-set next-available-order-id (+ new-order-id u1))
        
        (ok new-order-id)
    )
)

;; Vendor confirms shipment dispatch
(define-public (confirm-shipment-dispatch (order-ref uint))
    (let (
        (validated-order-id order-ref)
        (target-order (unwrap! (map-get? seed-purchase-orders { order-identifier: validated-order-id }) ERR-RESOURCE-NOT-FOUND))
    )
        ;; Input validation
        (asserts! (validate-order-exists validated-order-id) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Authorization and status validation
        (asserts! (is-eq tx-sender (get selling-vendor target-order)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get transaction-status target-order) order-status-confirmed) ERR-INVALID-STATUS-TRANSITION)
        
        ;; Update order with shipment information
        (map-set seed-purchase-orders
            { order-identifier: validated-order-id }
            (merge target-order {
                transaction-status: order-status-in-transit,
                shipment-dispatched-at: (some block-height)
            })
        )
        
        (ok true)
    )
)

;; Customer confirms successful delivery
(define-public (confirm-package-delivery (order-ref uint))
    (let (
        (validated-order-id order-ref)
        (target-order (unwrap! (map-get? seed-purchase-orders { order-identifier: validated-order-id }) ERR-RESOURCE-NOT-FOUND))
        (escrow-funds (unwrap! (map-get? transaction-escrow-funds { escrow-order-id: validated-order-id }) ERR-RESOURCE-NOT-FOUND))
        (platform-fee (calculate-platform-fee (get total-purchase-amount target-order)))
        (vendor-payment (- (get total-purchase-amount target-order) platform-fee))
    )
        ;; Input validation
        (asserts! (validate-order-exists validated-order-id) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Authorization and status validation
        (asserts! (is-eq tx-sender (get purchasing-customer target-order)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get transaction-status target-order) order-status-in-transit) ERR-INVALID-STATUS-TRANSITION)
        
        ;; Process vendor payment
        (try! (as-contract (stx-transfer? vendor-payment tx-sender (get selling-vendor target-order))))
        
        ;; Transfer platform commission
        (try! (as-contract (stx-transfer? platform-fee tx-sender contract-administrator)))
        
        ;; Clear escrow record
        (map-delete transaction-escrow-funds { escrow-order-id: validated-order-id })
        
        ;; Update order status
        (map-set seed-purchase-orders
            { order-identifier: validated-order-id }
            (merge target-order {
                transaction-status: order-status-delivered,
                package-delivered-at: (some block-height)
            })
        )
        
        ;; Update vendor statistics
        (let (
            (vendor-profile (unwrap! (map-get? vendor-reputation-profiles { vendor-address: (get selling-vendor target-order) }) ERR-RESOURCE-NOT-FOUND))
        )
            (map-set vendor-reputation-profiles
                { vendor-address: (get selling-vendor target-order) }
                (merge vendor-profile {
                    completed-transactions: (+ (get completed-transactions vendor-profile) u1)
                })
            )
        )
        
        (ok true)
    )
)

;; RATING AND FEEDBACK SYSTEM

;; Submit rating and review for completed transaction
(define-public (submit-transaction-rating 
    (order-ref uint) 
    (star-rating uint) 
    (written-review (string-ascii 500))
)
    (let (
        (validated-order-id order-ref)
        (validated-rating star-rating)
        (validated-review written-review)
        (target-order (unwrap! (map-get? seed-purchase-orders { order-identifier: validated-order-id }) ERR-RESOURCE-NOT-FOUND))
        (existing-feedback (map-get? transaction-feedback-records { order-reference: validated-order-id, reviewer-address: tx-sender }))
    )
        ;; Input validation
        (asserts! (validate-order-exists validated-order-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-numeric-range validated-rating u1 u5) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-input validated-review) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Business logic validation
        (asserts! (and (>= validated-rating u1) (<= validated-rating u5)) ERR-INVALID-RATING-VALUE)
        (asserts! (is-eq (get transaction-status target-order) order-status-delivered) ERR-INVALID-STATUS-TRANSITION)
        (asserts! (or (is-eq tx-sender (get purchasing-customer target-order)) (is-eq tx-sender (get selling-vendor target-order))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none existing-feedback) ERR-RATING-ALREADY-SUBMITTED)
        
        ;; Record feedback
        (map-set transaction-feedback-records
            { order-reference: validated-order-id, reviewer-address: tx-sender }
            {
                star-rating: validated-rating,
                written-review: validated-review,
                feedback-submitted-at: block-height
            }
        )
        
        ;; Update vendor rating if customer is providing feedback
        (if (is-eq tx-sender (get purchasing-customer target-order))
            (let (
                (vendor-profile (unwrap! (map-get? vendor-reputation-profiles { vendor-address: (get selling-vendor target-order) }) ERR-RESOURCE-NOT-FOUND))
                (current-rating-count (get received-ratings-count vendor-profile))
                (current-weighted-average (get weighted-average-rating vendor-profile))
                (new-rating-count (+ current-rating-count u1))
                (new-weighted-average (/ (+ (* current-weighted-average current-rating-count) (* validated-rating u100)) new-rating-count))
            )
                (map-set vendor-reputation-profiles
                    { vendor-address: (get selling-vendor target-order) }
                    (merge vendor-profile {
                        received-ratings-count: new-rating-count,
                        weighted-average-rating: new-weighted-average,
                        overall-reputation-score: (+ (get overall-reputation-score vendor-profile) validated-rating)
                    })
                )
            )
            true
        )
        
        (ok true)
    )
)

;; DISPUTE RESOLUTION SYSTEM

;; Initiate dispute for problematic transaction
(define-public (initiate-transaction-dispute 
    (order-ref uint) 
    (complaint-reason (string-ascii 500))
    (supporting-evidence (string-ascii 1000))
)
    (let (
        (validated-order-id order-ref)
        (validated-reason complaint-reason)
        (validated-evidence supporting-evidence)
        (target-order (unwrap! (map-get? seed-purchase-orders { order-identifier: validated-order-id }) ERR-RESOURCE-NOT-FOUND))
        (new-dispute-id (var-get next-available-dispute-id))
    )
        ;; Input validation
        (asserts! (validate-order-exists validated-order-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-input validated-reason) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-input validated-evidence) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Authorization and status validation
        (asserts! (or (is-eq tx-sender (get purchasing-customer target-order)) (is-eq tx-sender (get selling-vendor target-order))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get transaction-status target-order) order-status-under-dispute)) ERR-DISPUTE-ALREADY-EXISTS)
        
        ;; Create dispute record
        (map-set marketplace-disputes
            { dispute-reference: new-dispute-id }
            {
                disputed-order-id: validated-order-id,
                dispute-initiator: tx-sender,
                dispute-respondent: (if (is-eq tx-sender (get purchasing-customer target-order)) (get selling-vendor target-order) (get purchasing-customer target-order)),
                complaint-reason: validated-reason,
                supporting-evidence: validated-evidence,
                dispute-filed-at: block-height,
                dispute-resolved-at: none,
                resolution-outcome: none,
                resolved-by-moderator: none
            }
        )
        
        ;; Update order status
        (map-set seed-purchase-orders
            { order-identifier: validated-order-id }
            (merge target-order { transaction-status: order-status-under-dispute })
        )
        
        ;; Increment dispute counter
        (var-set next-available-dispute-id (+ new-dispute-id u1))
        
        (ok new-dispute-id)
    )
)

;; Administrative resolution of disputes
(define-public (resolve-marketplace-dispute 
    (dispute-ref uint) 
    (resolution-outcome (string-ascii 500))
    (refund-to-customer bool)
)
    (let (
        (validated-dispute-id dispute-ref)
        (validated-resolution resolution-outcome)
        (target-dispute (unwrap! (map-get? marketplace-disputes { dispute-reference: validated-dispute-id }) ERR-RESOURCE-NOT-FOUND))
        (disputed-order-id (get disputed-order-id target-dispute))
        (target-order (unwrap! (map-get? seed-purchase-orders { order-identifier: disputed-order-id }) ERR-RESOURCE-NOT-FOUND))
        (escrow-funds (unwrap! (map-get? transaction-escrow-funds { escrow-order-id: disputed-order-id }) ERR-RESOURCE-NOT-FOUND))
    )
        ;; Input validation
        (asserts! (validate-dispute-exists validated-dispute-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-input validated-resolution) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Authorization validation
        (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY-ACCESS)
        (asserts! (is-none (get dispute-resolved-at target-dispute)) ERR-INVALID-DISPUTE-RESOLUTION)
        
        ;; Process financial resolution
        (if refund-to-customer
            ;; Refund full amount to customer
            (try! (as-contract (stx-transfer? (get held-amount escrow-funds) tx-sender (get purchasing-customer target-order))))
            ;; Pay vendor minus platform commission
            (let (
                (platform-fee (calculate-platform-fee (get held-amount escrow-funds)))
                (vendor-payment (- (get held-amount escrow-funds) platform-fee))
            )
                (try! (as-contract (stx-transfer? vendor-payment tx-sender (get selling-vendor target-order))))
                (try! (as-contract (stx-transfer? platform-fee tx-sender contract-administrator)))
            )
        )
        
        ;; Clear escrow record
        (map-delete transaction-escrow-funds { escrow-order-id: disputed-order-id })
        
        ;; Update dispute record
        (map-set marketplace-disputes
            { dispute-reference: validated-dispute-id }
            (merge target-dispute {
                dispute-resolved-at: (some block-height),
                resolution-outcome: (some validated-resolution),
                resolved-by-moderator: (some tx-sender)
            })
        )
        
        ;; Update order status
        (map-set seed-purchase-orders
            { order-identifier: disputed-order-id }
            (merge target-order { transaction-status: order-status-completed })
        )
        
        (ok true)
    )
)

;; VENDOR STAKE MANAGEMENT

;; Withdraw portion of staked security deposit
(define-public (withdraw-security-stake (withdrawal-amount uint))
    (let (
        (validated-amount withdrawal-amount)
        (current-stake (unwrap! (map-get? vendor-security-stakes { staking-vendor: tx-sender }) ERR-RESOURCE-NOT-FOUND))
        (remaining-stake (- (get deposited-amount current-stake) validated-amount))
    )
        ;; Input validation
        (asserts! (validate-numeric-range validated-amount u1 u1000000000000) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Business logic validation
        (asserts! (>= (get deposited-amount current-stake) validated-amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= remaining-stake (var-get minimum-seller-stake)) ERR-INVALID-AMOUNT-PROVIDED)
        
        ;; Transfer stake back to vendor
        (try! (as-contract (stx-transfer? validated-amount tx-sender tx-sender)))
        
        ;; Update stake record
        (map-set vendor-security-stakes
            { staking-vendor: tx-sender }
            { deposited-amount: remaining-stake }
        )
        
        ;; Update vendor profile
        (let (
            (vendor-profile (unwrap! (map-get? vendor-reputation-profiles { vendor-address: tx-sender }) ERR-RESOURCE-NOT-FOUND))
        )
            (map-set vendor-reputation-profiles
                { vendor-address: tx-sender }
                (merge vendor-profile { staked-amount: remaining-stake })
            )
        )
        
        (ok true)
    )
)

;; ADMINISTRATIVE FUNCTIONS

;; Update platform commission rate (administrator only)
(define-public (update-commission-rate (new-commission-rate uint))
    (let (
        (validated-rate new-commission-rate)
    )
        ;; Input validation
        (asserts! (validate-numeric-range validated-rate u0 u1000) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Authorization and business validation
        (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY-ACCESS)
        (asserts! (<= validated-rate u1000) ERR-INVALID-AMOUNT-PROVIDED) ;; Maximum 10%
        
        (var-set platform-commission-rate validated-rate)
        (ok true)
    )
)

;; Update minimum stake requirement (administrator only)
(define-public (update-minimum-stake-requirement (new-minimum-amount uint))
    (let (
        (validated-amount new-minimum-amount)
    )
        ;; Input validation
        (asserts! (validate-numeric-range validated-amount u1 u1000000000000) ERR-INVALID-INPUT-PROVIDED)
        
        ;; Authorization validation
        (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY-ACCESS)
        
        (var-set minimum-seller-stake validated-amount)
        (ok true)
    )
)