;; title: rental-history-core
;; version: 1.0.0
;; summary: Tamper-proof rental history ledger with payments, reviews, and dispute resolution
;; description: Logs rental payments, landlord reviews, tenant scores, and handles disputes with verifiable proof

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INVALID-RATING (err u104))
(define-constant ERR-INVALID-PARAMS (err u105))
(define-constant ERR-RENTAL-NOT-ACTIVE (err u106))
(define-constant ERR-DISPUTE-ALREADY-RESOLVED (err u107))

(define-constant MIN-RATING u1)
(define-constant MAX-RATING u5)
(define-constant INITIAL-TENANT-SCORE u500)
(define-constant MAX-TENANT-SCORE u1000)

;; Data Variables
(define-data-var rental-id-nonce uint u0)
(define-data-var payment-id-nonce uint u0)
(define-data-var review-id-nonce uint u0)
(define-data-var dispute-id-nonce uint u0)

;; Data Maps

;; Rental agreements between landlords and tenants
(define-map rentals
  { rental-id: uint }
  {
    landlord: principal,
    tenant: principal,
    property-address: (string-ascii 256),
    monthly-rent: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool
  }
)

;; Payment records
(define-map payments
  { payment-id: uint }
  {
    rental-id: uint,
    tenant: principal,
    landlord: principal,
    amount: uint,
    payment-block: uint,
    payment-month: uint,
    verified: bool
  }
)

;; Landlord reviews from tenants
(define-map landlord-reviews
  { review-id: uint }
  {
    rental-id: uint,
    tenant: principal,
    landlord: principal,
    rating: uint,
    comment: (string-utf8 500),
    review-block: uint
  }
)

;; Tenant scores based on payment history
(define-map tenant-scores
  { tenant: principal }
  {
    score: uint,
    total-payments: uint,
    on-time-payments: uint,
    late-payments: uint,
    total-rentals: uint
  }
)

;; Dispute records
(define-map disputes
  { dispute-id: uint }
  {
    rental-id: uint,
    initiated-by: principal,
    against: principal,
    reason: (string-utf8 500),
    evidence: (string-utf8 1000),
    dispute-block: uint,
    is-resolved: bool,
    resolution: (optional (string-utf8 500))
  }
)

;; Lookup maps for efficiency
(define-map tenant-rental-count { tenant: principal } { count: uint })
(define-map landlord-rental-count { landlord: principal } { count: uint })
(define-map rental-payment-count { rental-id: uint } { count: uint })

;; Public Functions

;; Create a new rental agreement
(define-public (create-rental (tenant principal) (property-address (string-ascii 256)) (monthly-rent uint) (duration-blocks uint))
  (let
    (
      (new-rental-id (+ (var-get rental-id-nonce) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration-blocks))
    )
    (asserts! (> monthly-rent u0) ERR-INVALID-AMOUNT)
    (asserts! (> duration-blocks u0) ERR-INVALID-PARAMS)
    (asserts! (not (is-eq tx-sender tenant)) ERR-INVALID-PARAMS)
    
    (map-set rentals
      { rental-id: new-rental-id }
      {
        landlord: tx-sender,
        tenant: tenant,
        property-address: property-address,
        monthly-rent: monthly-rent,
        start-block: start-block,
        end-block: end-block,
        is-active: true
      }
    )
    
    (var-set rental-id-nonce new-rental-id)
    (update-landlord-rental-count tx-sender)
    (update-tenant-rental-count tenant)
    (initialize-tenant-score tenant)
    
    (ok new-rental-id)
  )
)

;; Log a rental payment
(define-public (log-payment (rental-id uint) (amount uint) (payment-month uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR-NOT-FOUND))
      (new-payment-id (+ (var-get payment-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender (get tenant rental)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active rental) ERR-RENTAL-NOT-ACTIVE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (map-set payments
      { payment-id: new-payment-id }
      {
        rental-id: rental-id,
        tenant: tx-sender,
        landlord: (get landlord rental),
        amount: amount,
        payment-block: stacks-block-height,
        payment-month: payment-month,
        verified: false
      }
    )
    
    (var-set payment-id-nonce new-payment-id)
    (update-rental-payment-count rental-id)
    (update-tenant-score-on-payment tx-sender (get monthly-rent rental) amount)
    
    (ok new-payment-id)
  )
)

;; Verify a payment (landlord confirms)
(define-public (verify-payment (payment-id uint))
  (let
    (
      (payment (unwrap! (map-get? payments { payment-id: payment-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get landlord payment)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get verified payment)) ERR-ALREADY-EXISTS)
    
    (map-set payments
      { payment-id: payment-id }
      (merge payment { verified: true })
    )
    
    (ok true)
  )
)

;; Submit a landlord review
(define-public (submit-landlord-review (rental-id uint) (rating uint) (comment (string-utf8 500)))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR-NOT-FOUND))
      (new-review-id (+ (var-get review-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender (get tenant rental)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= rating MIN-RATING) (<= rating MAX-RATING)) ERR-INVALID-RATING)
    
    (map-set landlord-reviews
      { review-id: new-review-id }
      {
        rental-id: rental-id,
        tenant: tx-sender,
        landlord: (get landlord rental),
        rating: rating,
        comment: comment,
        review-block: stacks-block-height
      }
    )
    
    (var-set review-id-nonce new-review-id)
    
    (ok new-review-id)
  )
)

;; File a dispute
(define-public (file-dispute (rental-id uint) (against principal) (reason (string-utf8 500)) (evidence (string-utf8 1000)))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR-NOT-FOUND))
      (new-dispute-id (+ (var-get dispute-id-nonce) u1))
    )
    (asserts! (or (is-eq tx-sender (get landlord rental)) (is-eq tx-sender (get tenant rental))) ERR-NOT-AUTHORIZED)
    
    (map-set disputes
      { dispute-id: new-dispute-id }
      {
        rental-id: rental-id,
        initiated-by: tx-sender,
        against: against,
        reason: reason,
        evidence: evidence,
        dispute-block: stacks-block-height,
        is-resolved: false,
        resolution: none
      }
    )
    
    (var-set dispute-id-nonce new-dispute-id)
    
    (ok new-dispute-id)
  )
)

;; Resolve a dispute (contract owner only for demo)
(define-public (resolve-dispute (dispute-id uint) (resolution (string-utf8 500)))
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-resolved dispute)) ERR-DISPUTE-ALREADY-RESOLVED)
    
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute { is-resolved: true, resolution: (some resolution) })
    )
    
    (ok true)
  )
)

;; End a rental agreement
(define-public (end-rental (rental-id uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get landlord rental)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active rental) ERR-RENTAL-NOT-ACTIVE)
    
    (map-set rentals
      { rental-id: rental-id }
      (merge rental { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get rental details
(define-read-only (get-rental (rental-id uint))
  (map-get? rentals { rental-id: rental-id })
)

;; Get payment details
(define-read-only (get-payment (payment-id uint))
  (map-get? payments { payment-id: payment-id })
)

;; Get landlord review
(define-read-only (get-landlord-review (review-id uint))
  (map-get? landlord-reviews { review-id: review-id })
)

;; Get tenant score
(define-read-only (get-tenant-score (tenant principal))
  (map-get? tenant-scores { tenant: tenant })
)

;; Get dispute details
(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

;; Get current rental ID nonce
(define-read-only (get-rental-count)
  (ok (var-get rental-id-nonce))
)

;; Get current payment ID nonce
(define-read-only (get-payment-count)
  (ok (var-get payment-id-nonce))
)

;; Get tenant's total rentals
(define-read-only (get-tenant-rental-count (tenant principal))
  (default-to { count: u0 } (map-get? tenant-rental-count { tenant: tenant }))
)

;; Get landlord's total rentals
(define-read-only (get-landlord-rental-count (landlord principal))
  (default-to { count: u0 } (map-get? landlord-rental-count { landlord: landlord }))
)

;; Private Functions

;; Initialize tenant score
(define-private (initialize-tenant-score (tenant principal))
  (if (is-none (map-get? tenant-scores { tenant: tenant }))
    (map-set tenant-scores
      { tenant: tenant }
      {
        score: INITIAL-TENANT-SCORE,
        total-payments: u0,
        on-time-payments: u0,
        late-payments: u0,
        total-rentals: u1
      }
    )
    true
  )
)

;; Update tenant score on payment
(define-private (update-tenant-score-on-payment (tenant principal) (expected-amount uint) (paid-amount uint))
  (let
    (
      (current-score (default-to 
        { score: INITIAL-TENANT-SCORE, total-payments: u0, on-time-payments: u0, late-payments: u0, total-rentals: u0 }
        (map-get? tenant-scores { tenant: tenant })
      ))
      (is-on-time (>= paid-amount expected-amount))
      (new-score (if is-on-time
        (if (< (get score current-score) MAX-TENANT-SCORE)
          (+ (get score current-score) u10)
          MAX-TENANT-SCORE
        )
        (if (> (get score current-score) u10)
          (- (get score current-score) u10)
          u0
        )
      ))
    )
    (map-set tenant-scores
      { tenant: tenant }
      {
        score: new-score,
        total-payments: (+ (get total-payments current-score) u1),
        on-time-payments: (if is-on-time (+ (get on-time-payments current-score) u1) (get on-time-payments current-score)),
        late-payments: (if is-on-time (get late-payments current-score) (+ (get late-payments current-score) u1)),
        total-rentals: (get total-rentals current-score)
      }
    )
  )
)

;; Update landlord rental count
(define-private (update-landlord-rental-count (landlord principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? landlord-rental-count { landlord: landlord })))
    )
    (map-set landlord-rental-count
      { landlord: landlord }
      { count: (+ (get count current-count) u1) }
    )
  )
)

;; Update tenant rental count
(define-private (update-tenant-rental-count (tenant principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? tenant-rental-count { tenant: tenant })))
      (current-score (map-get? tenant-scores { tenant: tenant }))
    )
    (map-set tenant-rental-count
      { tenant: tenant }
      { count: (+ (get count current-count) u1) }
    )
    (if (is-some current-score)
      (map-set tenant-scores
        { tenant: tenant }
        (merge (unwrap-panic current-score) { total-rentals: (+ (get count current-count) u1) })
      )
      true
    )
  )
)

;; Update rental payment count
(define-private (update-rental-payment-count (rental-id uint))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? rental-payment-count { rental-id: rental-id })))
    )
    (map-set rental-payment-count
      { rental-id: rental-id }
      { count: (+ (get count current-count) u1) }
    )
  )
)

