;; Market Data Aggregator Contract
;; Aggregates competitive market data and industry insights

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-exists (err u104))

;; Data quality thresholds
(define-constant min-data-quality u70)
(define-constant max-data-sources u50)
(define-constant trend-window-blocks u1440) ;; ~24 hours in blocks

;; Data Variables
(define-data-var platform-active bool true)
(define-data-var total-data-points uint u0)
(define-data-var total-contributors uint u0)
(define-data-var next-data-id uint u1)
(define-data-var next-source-id uint u1)

;; Data Maps
;; Market data registry with pricing and competitive information
(define-map market-data-registry
  { data-id: uint }
  {
    contributor: principal,
    data-category: (string-ascii 50),
    market-segment: (string-ascii 50),
    competitor-id: (string-ascii 30),
    price-point: uint,
    market-share-pct: uint,
    data-timestamp: uint,
    quality-score: uint,
    verification-status: (string-ascii 20),
    geographic-region: (string-ascii 30),
    data-source: (string-ascii 100)
  }
)

;; Data source registry and reliability tracking
(define-map data-sources
  { source-id: uint }
  {
    source-name: (string-ascii 100),
    source-type: (string-ascii 30),
    reliability-score: uint,
    data-categories: (list 10 (string-ascii 50)),
    access-level: (string-ascii 20),
    cost-per-query: uint,
    active: bool,
    registration-date: uint
  }
)

;; Competitor activity tracking
(define-map competitor-activities
  { competitor-id: (string-ascii 30), activity-id: uint }
  {
    activity-type: (string-ascii 50),
    activity-description: (string-ascii 200),
    impact-level: uint,
    activity-date: uint,
    data-contributor: principal,
    verification-count: uint,
    confidence-level: uint
  }
)

;; Market trends and pattern analysis
(define-map market-trends
  { market-segment: (string-ascii 50), trend-id: uint }
  {
    trend-type: (string-ascii 30),
    trend-direction: (string-ascii 10),
    magnitude: uint,
    confidence-score: uint,
    supporting-data-points: uint,
    trend-start-date: uint,
    trend-end-date: (optional uint),
    analyst: principal
  }
)

;; Pricing intelligence tracking
(define-map pricing-intelligence
  { competitor-id: (string-ascii 30), product-category: (string-ascii 50) }
  {
    current-price: uint,
    previous-price: uint,
    price-change-pct: uint,
    price-change-date: uint,
    pricing-strategy: (string-ascii 50),
    discount-frequency: uint,
    premium-positioning: bool,
    last-updated: uint
  }
)

;; Industry intelligence aggregation
(define-map industry-intelligence
  { industry-sector: (string-ascii 50), intelligence-id: uint }
  {
    intelligence-type: (string-ascii 50),
    key-insights: (string-ascii 300),
    impact-assessment: uint,
    actionability-score: uint,
    data-freshness: uint,
    analyst-consensus: uint,
    publication-date: uint,
    access-tier: (string-ascii 20)
  }
)

;; Contributor reputation and incentives
(define-map contributor-profiles
  { contributor: principal }
  {
    reputation-score: uint,
    total-contributions: uint,
    verified-contributions: uint,
    accuracy-rate: uint,
    specialty-areas: (list 5 (string-ascii 50)),
    join-date: uint,
    reward-balance: uint,
    access-level: (string-ascii 20)
  }
)

;; Public Functions

;; Submit market data point
(define-public (submit-market-data
    (data-category (string-ascii 50))
    (market-segment (string-ascii 50))
    (competitor-id (string-ascii 30))
    (price-point uint)
    (market-share-pct uint)
    (geographic-region (string-ascii 30))
    (data-source (string-ascii 100))
  )
  (let (
    (data-id (var-get next-data-id))
    (contributor-data (default-to 
      { reputation-score: u500, total-contributions: u0, verified-contributions: u0,
        accuracy-rate: u750, specialty-areas: (list), join-date: block-height,
        reward-balance: u0, access-level: "basic" }
      (map-get? contributor-profiles { contributor: tx-sender })))
  )
    (asserts! (> (len data-category) u0) err-invalid-data)
    (asserts! (> (len market-segment) u0) err-invalid-data)
    (asserts! (<= market-share-pct u10000) err-invalid-data) ;; Max 100.00%
    
    (map-set market-data-registry
      { data-id: data-id }
      {
        contributor: tx-sender,
        data-category: data-category,
        market-segment: market-segment,
        competitor-id: competitor-id,
        price-point: price-point,
        market-share-pct: market-share-pct,
        data-timestamp: block-height,
        quality-score: (calculate-data-quality contributor-data),
        verification-status: "pending",
        geographic-region: geographic-region,
        data-source: data-source
      }
    )
    
    ;; Update contributor profile
    (map-set contributor-profiles
      { contributor: tx-sender }
      (merge contributor-data {
        total-contributions: (+ (get total-contributions contributor-data) u1)
      })
    )
    
    (var-set next-data-id (+ data-id u1))
    (var-set total-data-points (+ (var-get total-data-points) u1))
    
    (ok data-id)
  )
)

;; Register data source
(define-public (register-data-source
    (source-name (string-ascii 100))
    (source-type (string-ascii 30))
    (data-categories (list 10 (string-ascii 50)))
    (access-level (string-ascii 20))
    (cost-per-query uint)
  )
  (let (
    (source-id (var-get next-source-id))
  )
    (asserts! (is-eq contract-owner tx-sender) err-owner-only)
    (asserts! (> (len source-name) u0) err-invalid-data)
    
    (map-set data-sources
      { source-id: source-id }
      {
        source-name: source-name,
        source-type: source-type,
        reliability-score: u750, ;; Default reliability score
        data-categories: data-categories,
        access-level: access-level,
        cost-per-query: cost-per-query,
        active: true,
        registration-date: block-height
      }
    )
    
    (var-set next-source-id (+ source-id u1))
    (ok source-id)
  )
)

;; Track competitor activity
(define-public (track-competitor-activity
    (competitor-id (string-ascii 30))
    (activity-id uint)
    (activity-type (string-ascii 50))
    (activity-description (string-ascii 200))
    (impact-level uint)
  )
  (begin
    (asserts! (> (len activity-type) u0) err-invalid-data)
    (asserts! (<= impact-level u100) err-invalid-data)
    (asserts! (is-none (map-get? competitor-activities { competitor-id: competitor-id, activity-id: activity-id })) err-already-exists)
    
    (map-set competitor-activities
      { competitor-id: competitor-id, activity-id: activity-id }
      {
        activity-type: activity-type,
        activity-description: activity-description,
        impact-level: impact-level,
        activity-date: block-height,
        data-contributor: tx-sender,
        verification-count: u0,
        confidence-level: u70
      }
    )
    
    (ok true)
  )
)

;; Analyze market trends
(define-public (analyze-market-trend
    (market-segment (string-ascii 50))
    (trend-id uint)
    (trend-type (string-ascii 30))
    (trend-direction (string-ascii 10))
    (magnitude uint)
    (supporting-data-points uint)
  )
  (begin
    (asserts! (is-eq contract-owner tx-sender) err-owner-only)
    (asserts! (> (len trend-type) u0) err-invalid-data)
    (asserts! (<= magnitude u100) err-invalid-data)
    
    (map-set market-trends
      { market-segment: market-segment, trend-id: trend-id }
      {
        trend-type: trend-type,
        trend-direction: trend-direction,
        magnitude: magnitude,
        confidence-score: (calculate-confidence supporting-data-points),
        supporting-data-points: supporting-data-points,
        trend-start-date: block-height,
        trend-end-date: none,
        analyst: tx-sender
      }
    )
    
    (ok trend-id)
  )
)

;; Update pricing intelligence
(define-public (update-pricing-intelligence
    (competitor-id (string-ascii 30))
    (product-category (string-ascii 50))
    (current-price uint)
    (pricing-strategy (string-ascii 50))
    (discount-frequency uint)
    (premium-positioning bool)
  )
  (let (
    (existing-data (map-get? pricing-intelligence { competitor-id: competitor-id, product-category: product-category }))
    (previous-price (match existing-data pricing-info (get current-price pricing-info) u0))
    (price-change (if (> current-price previous-price)
                     (/ (* (- current-price previous-price) u10000) previous-price)
                     (if (< current-price previous-price)
                        (/ (* (- previous-price current-price) u10000) previous-price)
                        u0)))
  )
    (asserts! (> current-price u0) err-invalid-data)
    
    (map-set pricing-intelligence
      { competitor-id: competitor-id, product-category: product-category }
      {
        current-price: current-price,
        previous-price: previous-price,
        price-change-pct: price-change,
        price-change-date: block-height,
        pricing-strategy: pricing-strategy,
        discount-frequency: discount-frequency,
        premium-positioning: premium-positioning,
        last-updated: block-height
      }
    )
    
    (ok price-change)
  )
)

;; Publish industry intelligence
(define-public (publish-industry-intelligence
    (industry-sector (string-ascii 50))
    (intelligence-id uint)
    (intelligence-type (string-ascii 50))
    (key-insights (string-ascii 300))
    (impact-assessment uint)
    (actionability-score uint)
    (access-tier (string-ascii 20))
  )
  (begin
    (asserts! (is-eq contract-owner tx-sender) err-owner-only)
    (asserts! (> (len key-insights) u0) err-invalid-data)
    (asserts! (<= impact-assessment u100) err-invalid-data)
    (asserts! (<= actionability-score u100) err-invalid-data)
    
    (map-set industry-intelligence
      { industry-sector: industry-sector, intelligence-id: intelligence-id }
      {
        intelligence-type: intelligence-type,
        key-insights: key-insights,
        impact-assessment: impact-assessment,
        actionability-score: actionability-score,
        data-freshness: u100,
        analyst-consensus: u75,
        publication-date: block-height,
        access-tier: access-tier
      }
    )
    
    (ok intelligence-id)
  )
)

;; Verify market data
(define-public (verify-market-data (data-id uint) (verification-result bool))
  (let (
    (data-info (unwrap! (map-get? market-data-registry { data-id: data-id }) err-not-found))
    (contributor (get contributor data-info))
    (contributor-info (unwrap! (map-get? contributor-profiles { contributor: contributor }) err-not-found))
  )
    (asserts! (is-eq contract-owner tx-sender) err-owner-only)
    
    ;; Update data verification status
    (map-set market-data-registry
      { data-id: data-id }
      (merge data-info {
        verification-status: (if verification-result "verified" "rejected")
      })
    )
    
    ;; Update contributor profile
    (if verification-result
      (map-set contributor-profiles
        { contributor: contributor }
        (merge contributor-info {
          verified-contributions: (+ (get verified-contributions contributor-info) u1),
          reward-balance: (+ (get reward-balance contributor-info) u10),
          reputation-score: (+ (get reputation-score contributor-info) u5)
        })
      )
      (map-set contributor-profiles
        { contributor: contributor }
        (merge contributor-info {
          reputation-score: (if (> (get reputation-score contributor-info) u10)
                              (- (get reputation-score contributor-info) u10)
                              u0)
        })
      )
    )
    
    (ok verification-result)
  )
)

;; Read-only Functions

;; Get market data
(define-read-only (get-market-data (data-id uint))
  (map-get? market-data-registry { data-id: data-id })
)

;; Get data source information
(define-read-only (get-data-source (source-id uint))
  (map-get? data-sources { source-id: source-id })
)

;; Get competitor activity
(define-read-only (get-competitor-activity (competitor-id (string-ascii 30)) (activity-id uint))
  (map-get? competitor-activities { competitor-id: competitor-id, activity-id: activity-id })
)

;; Get market trend
(define-read-only (get-market-trend (market-segment (string-ascii 50)) (trend-id uint))
  (map-get? market-trends { market-segment: market-segment, trend-id: trend-id })
)

;; Get pricing intelligence
(define-read-only (get-pricing-intelligence (competitor-id (string-ascii 30)) (product-category (string-ascii 50)))
  (map-get? pricing-intelligence { competitor-id: competitor-id, product-category: product-category })
)

;; Get industry intelligence
(define-read-only (get-industry-intelligence (industry-sector (string-ascii 50)) (intelligence-id uint))
  (map-get? industry-intelligence { industry-sector: industry-sector, intelligence-id: intelligence-id })
)

;; Get contributor profile
(define-read-only (get-contributor-profile (contributor principal))
  (map-get? contributor-profiles { contributor: contributor })
)

;; Calculate data quality score
(define-read-only (calculate-data-quality (contributor-data (tuple (reputation-score uint) (total-contributions uint) (verified-contributions uint) (accuracy-rate uint) (specialty-areas (list 5 (string-ascii 50))) (join-date uint) (reward-balance uint) (access-level (string-ascii 20)))))
  (let (
    (rep-score (get reputation-score contributor-data))
    (accuracy (get accuracy-rate contributor-data))
    (verified-ratio (if (> (get total-contributions contributor-data) u0)
                       (/ (* (get verified-contributions contributor-data) u100) (get total-contributions contributor-data))
                       u50))
  )
    (/ (+ rep-score accuracy verified-ratio) u30)
  )
)

;; Calculate confidence based on supporting data points
(define-read-only (calculate-confidence (data-points uint))
  (if (>= data-points u50) u95
  (if (>= data-points u20) u85
  (if (>= data-points u10) u75
  (if (>= data-points u5) u65 u50))))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-data-points: (var-get total-data-points),
    total-contributors: (var-get total-contributors),
    next-data-id: (var-get next-data-id),
    next-source-id: (var-get next-source-id),
    platform-active: (var-get platform-active)
  }
)


;; title: market-data-aggregator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

