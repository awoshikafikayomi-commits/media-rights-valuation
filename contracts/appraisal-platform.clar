;; Media Rights Valuation Platform

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

(define-data-var appraisal-counter uint u0)
(define-data-var transaction-counter uint u0)

(define-map appraisals
  { appraisal-id: uint }
  {
    media-owner: principal,
    media-title: (string-ascii 200),
    media-type: (string-ascii 50),
    territory: (string-ascii 100),
    appraiser: principal,
    estimated-value: uint,
    appraisal-date: uint,
    status: (string-ascii 20)
  }
)

(define-map market-analysis
  { appraisal-id: uint }
  {
    market-size: uint,
    growth-rate: uint,
    competitive-landscape: (string-ascii 200),
    market-trends: (string-ascii 200)
  }
)

(define-map comparable-transactions
  { transaction-id: uint }
  {
    appraisal-id: uint,
    transaction-date: uint,
    transaction-value: uint,
    media-type: (string-ascii 50),
    territory: (string-ascii 100),
    relevance-score: uint
  }
)

(define-map revenue-projections
  { appraisal-id: uint, year: uint }
  {
    projected-revenue: uint,
    growth-assumptions: (string-ascii 200),
    risk-factors: (string-ascii 200)
  }
)

(define-map appraisers
  { appraiser: principal }
  { authorized: bool }
)

(define-public (add-appraiser (appraiser principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set appraisers { appraiser: appraiser } { authorized: true }))
  )
)

(define-read-only (is-appraiser (check-principal principal))
  (default-to false (get authorized (map-get? appraisers { appraiser: check-principal })))
)

(define-public (create-appraisal
  (media-title (string-ascii 200))
  (media-type (string-ascii 50))
  (territory (string-ascii 100))
  (estimated-value uint))
  (let
    (
      (appraisal-id (+ (var-get appraisal-counter) u1))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-appraiser tx-sender)) err-unauthorized)
    
    (map-set appraisals
      { appraisal-id: appraisal-id }
      {
        media-owner: tx-sender,
        media-title: media-title,
        media-type: media-type,
        territory: territory,
        appraiser: tx-sender,
        estimated-value: estimated-value,
        appraisal-date: burn-block-height,
        status: "draft"
      }
    )
    
    (var-set appraisal-counter appraisal-id)
    (ok appraisal-id)
  )
)

(define-public (add-market-analysis
  (appraisal-id uint)
  (market-size uint)
  (growth-rate uint)
  (competitive-landscape (string-ascii 200))
  (market-trends (string-ascii 200)))
  (let
    (
      (appraisal (unwrap! (map-get? appraisals { appraisal-id: appraisal-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get appraiser appraisal))) err-unauthorized)
    
    (ok (map-set market-analysis
      { appraisal-id: appraisal-id }
      {
        market-size: market-size,
        growth-rate: growth-rate,
        competitive-landscape: competitive-landscape,
        market-trends: market-trends
      }
    ))
  )
)

(define-public (record-comparable-transaction
  (appraisal-id uint)
  (transaction-date uint)
  (transaction-value uint)
  (media-type (string-ascii 50))
  (territory (string-ascii 100))
  (relevance-score uint))
  (let
    (
      (transaction-id (+ (var-get transaction-counter) u1))
      (appraisal (unwrap! (map-get? appraisals { appraisal-id: appraisal-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get appraiser appraisal))) err-unauthorized)
    
    (map-set comparable-transactions
      { transaction-id: transaction-id }
      {
        appraisal-id: appraisal-id,
        transaction-date: transaction-date,
        transaction-value: transaction-value,
        media-type: media-type,
        territory: territory,
        relevance-score: relevance-score
      }
    )
    
    (var-set transaction-counter transaction-id)
    (ok transaction-id)
  )
)

(define-public (add-revenue-projection
  (appraisal-id uint)
  (year uint)
  (projected-revenue uint)
  (growth-assumptions (string-ascii 200))
  (risk-factors (string-ascii 200)))
  (let
    (
      (appraisal (unwrap! (map-get? appraisals { appraisal-id: appraisal-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get appraiser appraisal))) err-unauthorized)
    
    (ok (map-set revenue-projections
      { appraisal-id: appraisal-id, year: year }
      {
        projected-revenue: projected-revenue,
        growth-assumptions: growth-assumptions,
        risk-factors: risk-factors
      }
    ))
  )
)

(define-public (update-appraisal-status (appraisal-id uint) (new-status (string-ascii 20)))
  (let
    (
      (appraisal (unwrap! (map-get? appraisals { appraisal-id: appraisal-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get appraiser appraisal)) (is-eq tx-sender (get media-owner appraisal))) err-unauthorized)
    
    (ok (map-set appraisals
      { appraisal-id: appraisal-id }
      (merge appraisal { status: new-status })
    ))
  )
)

(define-read-only (get-appraisal (appraisal-id uint))
  (ok (map-get? appraisals { appraisal-id: appraisal-id }))
)

(define-read-only (get-market-analysis (appraisal-id uint))
  (ok (map-get? market-analysis { appraisal-id: appraisal-id }))
)

(define-read-only (get-comparable-transaction (transaction-id uint))
  (ok (map-get? comparable-transactions { transaction-id: transaction-id }))
)

(define-read-only (get-revenue-projection (appraisal-id uint) (year uint))
  (ok (map-get? revenue-projections { appraisal-id: appraisal-id, year: year }))
)

(define-read-only (get-appraisal-count)
  (ok (var-get appraisal-counter))
)

