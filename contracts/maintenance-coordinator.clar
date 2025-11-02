;; title: maintenance-coordinator
;; version: 1.0.0
;; summary: Coordinates property maintenance requests and contractor management
;; description: Manages maintenance requests, contractor matching, work verification, and payment escrow for rental properties

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-already-exists (err u302))
(define-constant err-unauthorized (err u303))
(define-constant err-invalid-status (err u304))
(define-constant err-invalid-amount (err u305))
(define-constant err-already-verified (err u306))
(define-constant err-not-completed (err u307))
(define-constant err-invalid-rating (err u308))

(define-constant request-status-pending "pending")
(define-constant request-status-approved "approved")
(define-constant request-status-assigned "assigned")
(define-constant request-status-in-progress "in-progress")
(define-constant request-status-completed "completed")
(define-constant request-status-verified "verified")
(define-constant request-status-cancelled "cancelled")

;; Data Variables
(define-data-var total-properties uint u0)
(define-data-var total-requests uint u0)
(define-data-var total-contractors uint u0)
(define-data-var total-work-orders uint u0)

;; Data Maps

;; Property registration
(define-map properties
  uint
  {
    property-address: (string-ascii 100),
    landlord: principal,
    registered-at: uint,
    total-requests: uint,
    total-expenses: uint
  }
)

(define-map property-tenants
  { property-id: uint, tenant: principal }
  { added-at: uint, is-active: bool }
)

(define-map landlord-properties principal (list 20 uint))

;; Contractor profiles
(define-map contractors
  principal
  {
    contractor-name: (string-ascii 50),
    skills: (string-ascii 200),
    registered-at: uint,
    total-jobs-completed: uint,
    average-rating: uint,
    is-active: bool
  }
)

;; Maintenance requests
(define-map maintenance-requests
  uint
  {
    property-id: uint,
    tenant: principal,
    issue-description: (string-ascii 200),
    urgency-level: uint,
    requested-at: uint,
    status: (string-ascii 15),
    approved-by-landlord: bool,
    assigned-contractor: (optional principal),
    estimated-cost: uint,
    actual-cost: uint
  }
)

(define-map property-request-history
  uint
  (list 50 uint)
)

;; Contractor bids
(define-map contractor-bids
  { request-id: uint, contractor: principal }
  {
    bid-amount: uint,
    estimated-completion-blocks: uint,
    bid-description: (string-ascii 150),
    submitted-at: uint
  }
)

;; Work orders
(define-map work-orders
  uint
  {
    request-id: uint,
    contractor: principal,
    agreed-amount: uint,
    escrow-amount: uint,
    start-block: uint,
    completion-block: (optional uint),
    verified-by-tenant: bool,
    verified-by-landlord: bool,
    payment-released: bool
  }
)

;; Ratings
(define-map contractor-ratings
  { work-order-id: uint, rater: principal }
  {
    rating: uint,
    quality-score: uint,
    timeliness-score: uint,
    comments: (string-ascii 150),
    rated-at: uint
  }
)

;; Public Functions

;; Register a property
(define-public (register-property (property-address (string-ascii 100)))
  (let
    (
      (landlord tx-sender)
      (property-id (var-get total-properties))
    )
    (map-set properties property-id {
      property-address: property-address,
      landlord: landlord,
      registered-at: block-height,
      total-requests: u0,
      total-expenses: u0
    })
    
    ;; Update landlord's property list
    (match (map-get? landlord-properties landlord)
      existing-list
        (map-set landlord-properties landlord (unwrap-panic (as-max-len? (append existing-list property-id) u20)))
      (map-set landlord-properties landlord (list property-id))
    )
    
    (var-set total-properties (+ property-id u1))
    (ok property-id)
  )
)

;; Add tenant to property
(define-public (add-tenant (property-id uint) (tenant principal))
  (let
    (
      (property-data (unwrap! (map-get? properties property-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord property-data)) err-unauthorized)
    
    (map-set property-tenants
      { property-id: property-id, tenant: tenant }
      { added-at: block-height, is-active: true }
    )
    
    (ok true)
  )
)

;; Register as contractor
(define-public (register-contractor (contractor-name (string-ascii 50)) (skills (string-ascii 200)))
  (let
    (
      (contractor tx-sender)
      (existing-contractor (map-get? contractors contractor))
    )
    (asserts! (is-none existing-contractor) err-already-exists)
    
    (map-set contractors contractor {
      contractor-name: contractor-name,
      skills: skills,
      registered-at: block-height,
      total-jobs-completed: u0,
      average-rating: u0,
      is-active: true
    })
    
    (var-set total-contractors (+ (var-get total-contractors) u1))
    (ok true)
  )
)

;; Submit maintenance request
(define-public (submit-request 
    (property-id uint)
    (issue-description (string-ascii 200))
    (urgency-level uint))
  (let
    (
      (tenant tx-sender)
      (property-data (unwrap! (map-get? properties property-id) err-not-found))
      (tenant-data (unwrap! (map-get? property-tenants { property-id: property-id, tenant: tenant }) err-unauthorized))
      (request-id (var-get total-requests))
    )
    (asserts! (get is-active tenant-data) err-unauthorized)
    (asserts! (<= urgency-level u5) err-invalid-amount)
    
    (map-set maintenance-requests request-id {
      property-id: property-id,
      tenant: tenant,
      issue-description: issue-description,
      urgency-level: urgency-level,
      requested-at: block-height,
      status: request-status-pending,
      approved-by-landlord: false,
      assigned-contractor: none,
      estimated-cost: u0,
      actual-cost: u0
    })
    
    ;; Update property request history
    (match (map-get? property-request-history property-id)
      existing-list
        (map-set property-request-history property-id (unwrap-panic (as-max-len? (append existing-list request-id) u50)))
      (map-set property-request-history property-id (list request-id))
    )
    
    (var-set total-requests (+ request-id u1))
    (ok request-id)
  )
)

;; Landlord approves request
(define-public (approve-request (request-id uint) (estimated-cost uint))
  (let
    (
      (request-data (unwrap! (map-get? maintenance-requests request-id) err-not-found))
      (property-data (unwrap! (map-get? properties (get property-id request-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord property-data)) err-unauthorized)
    (asserts! (is-eq (get status request-data) request-status-pending) err-invalid-status)
    
    (map-set maintenance-requests request-id
      (merge request-data {
        status: request-status-approved,
        approved-by-landlord: true,
        estimated-cost: estimated-cost
      })
    )
    
    (ok true)
  )
)

;; Contractor submits bid
(define-public (submit-bid
    (request-id uint)
    (bid-amount uint)
    (estimated-completion-blocks uint)
    (bid-description (string-ascii 150)))
  (let
    (
      (contractor tx-sender)
      (contractor-data (unwrap! (map-get? contractors contractor) err-not-found))
      (request-data (unwrap! (map-get? maintenance-requests request-id) err-not-found))
    )
    (asserts! (get is-active contractor-data) err-unauthorized)
    (asserts! (is-eq (get status request-data) request-status-approved) err-invalid-status)
    (asserts! (> bid-amount u0) err-invalid-amount)
    
    (map-set contractor-bids
      { request-id: request-id, contractor: contractor }
      {
        bid-amount: bid-amount,
        estimated-completion-blocks: estimated-completion-blocks,
        bid-description: bid-description,
        submitted-at: block-height
      }
    )
    
    (ok true)
  )
)

;; Landlord selects contractor and creates work order
(define-public (select-contractor (request-id uint) (contractor principal))
  (let
    (
      (request-data (unwrap! (map-get? maintenance-requests request-id) err-not-found))
      (property-data (unwrap! (map-get? properties (get property-id request-data)) err-not-found))
      (bid-data (unwrap! (map-get? contractor-bids { request-id: request-id, contractor: contractor }) err-not-found))
      (work-order-id (var-get total-work-orders))
      (escrow-amount (get bid-amount bid-data))
    )
    (asserts! (is-eq tx-sender (get landlord property-data)) err-unauthorized)
    (asserts! (is-eq (get status request-data) request-status-approved) err-invalid-status)
    
    ;; Transfer escrow to contract
    (try! (stx-transfer? escrow-amount tx-sender (as-contract tx-sender)))
    
    ;; Create work order
    (map-set work-orders work-order-id {
      request-id: request-id,
      contractor: contractor,
      agreed-amount: escrow-amount,
      escrow-amount: escrow-amount,
      start-block: block-height,
      completion-block: none,
      verified-by-tenant: false,
      verified-by-landlord: false,
      payment-released: false
    })
    
    ;; Update request
    (map-set maintenance-requests request-id
      (merge request-data {
        status: request-status-assigned,
        assigned-contractor: (some contractor),
        actual-cost: escrow-amount
      })
    )
    
    (var-set total-work-orders (+ work-order-id u1))
    (ok work-order-id)
  )
)

;; Contractor marks work as started
(define-public (start-work (work-order-id uint))
  (let
    (
      (work-order (unwrap! (map-get? work-orders work-order-id) err-not-found))
      (request-data (unwrap! (map-get? maintenance-requests (get request-id work-order)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get contractor work-order)) err-unauthorized)
    
    (map-set maintenance-requests (get request-id work-order)
      (merge request-data { status: request-status-in-progress })
    )
    
    (ok true)
  )
)

;; Contractor marks work as completed
(define-public (complete-work (work-order-id uint))
  (let
    (
      (work-order (unwrap! (map-get? work-orders work-order-id) err-not-found))
      (request-data (unwrap! (map-get? maintenance-requests (get request-id work-order)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get contractor work-order)) err-unauthorized)
    (asserts! (is-eq (get status request-data) request-status-in-progress) err-invalid-status)
    
    (map-set work-orders work-order-id
      (merge work-order { completion-block: (some block-height) })
    )
    
    (map-set maintenance-requests (get request-id work-order)
      (merge request-data { status: request-status-completed })
    )
    
    (ok true)
  )
)

;; Tenant verifies work completion
(define-public (tenant-verify-work (work-order-id uint))
  (let
    (
      (work-order (unwrap! (map-get? work-orders work-order-id) err-not-found))
      (request-data (unwrap! (map-get? maintenance-requests (get request-id work-order)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get tenant request-data)) err-unauthorized)
    (asserts! (is-some (get completion-block work-order)) err-not-completed)
    
    (map-set work-orders work-order-id
      (merge work-order { verified-by-tenant: true })
    )
    
    (ok true)
  )
)

;; Landlord verifies work completion and releases payment
(define-public (landlord-verify-and-release (work-order-id uint))
  (let
    (
      (work-order (unwrap! (map-get? work-orders work-order-id) err-not-found))
      (request-data (unwrap! (map-get? maintenance-requests (get request-id work-order)) err-not-found))
      (property-data (unwrap! (map-get? properties (get property-id request-data)) err-not-found))
      (contractor (get contractor work-order))
    )
    (asserts! (is-eq tx-sender (get landlord property-data)) err-unauthorized)
    (asserts! (is-some (get completion-block work-order)) err-not-completed)
    (asserts! (not (get payment-released work-order)) err-already-verified)
    
    ;; Release payment to contractor
    (try! (as-contract (stx-transfer? (get escrow-amount work-order) tx-sender contractor)))
    
    ;; Update work order
    (map-set work-orders work-order-id
      (merge work-order {
        verified-by-landlord: true,
        payment-released: true
      })
    )
    
    ;; Update request status
    (map-set maintenance-requests (get request-id work-order)
      (merge request-data { status: request-status-verified })
    )
    
    ;; Update property expenses
    (map-set properties (get property-id request-data)
      (merge property-data {
        total-expenses: (+ (get total-expenses property-data) (get escrow-amount work-order)),
        total-requests: (+ (get total-requests property-data) u1)
      })
    )
    
    ;; Update contractor stats
    (match (map-get? contractors contractor)
      contractor-data
        (map-set contractors contractor
          (merge contractor-data {
            total-jobs-completed: (+ (get total-jobs-completed contractor-data) u1)
          })
        )
      false
    )
    
    (ok true)
  )
)

;; Rate contractor
(define-public (rate-contractor
    (work-order-id uint)
    (rating uint)
    (quality-score uint)
    (timeliness-score uint)
    (comments (string-ascii 150)))
  (let
    (
      (work-order (unwrap! (map-get? work-orders work-order-id) err-not-found))
      (request-data (unwrap! (map-get? maintenance-requests (get request-id work-order)) err-not-found))
      (property-data (unwrap! (map-get? properties (get property-id request-data)) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get tenant request-data))
      (is-eq tx-sender (get landlord property-data))
    ) err-unauthorized)
    (asserts! (get payment-released work-order) err-not-completed)
    (asserts! (<= rating u5) err-invalid-rating)
    (asserts! (<= quality-score u10) err-invalid-rating)
    (asserts! (<= timeliness-score u10) err-invalid-rating)
    
    (map-set contractor-ratings
      { work-order-id: work-order-id, rater: tx-sender }
      {
        rating: rating,
        quality-score: quality-score,
        timeliness-score: timeliness-score,
        comments: comments,
        rated-at: block-height
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-property-info (property-id uint))
  (ok (map-get? properties property-id))
)

(define-read-only (get-request-info (request-id uint))
  (ok (map-get? maintenance-requests request-id))
)

(define-read-only (get-contractor-info (contractor principal))
  (ok (map-get? contractors contractor))
)

(define-read-only (get-work-order-info (work-order-id uint))
  (ok (map-get? work-orders work-order-id))
)

(define-read-only (get-bid-info (request-id uint) (contractor principal))
  (ok (map-get? contractor-bids { request-id: request-id, contractor: contractor }))
)

(define-read-only (get-rating (work-order-id uint) (rater principal))
  (ok (map-get? contractor-ratings { work-order-id: work-order-id, rater: rater }))
)

(define-read-only (get-property-request-history (property-id uint))
  (ok (map-get? property-request-history property-id))
)

(define-read-only (get-landlord-properties (landlord principal))
  (ok (map-get? landlord-properties landlord))
)

(define-read-only (is-tenant (property-id uint) (tenant principal))
  (match (map-get? property-tenants { property-id: property-id, tenant: tenant })
    tenant-data (ok (get is-active tenant-data))
    (ok false)
  )
)

(define-read-only (get-total-properties)
  (ok (var-get total-properties))
)

(define-read-only (get-total-requests)
  (ok (var-get total-requests))
)

(define-read-only (get-total-contractors)
  (ok (var-get total-contractors))
)

(define-read-only (get-total-work-orders)
  (ok (var-get total-work-orders))
)
