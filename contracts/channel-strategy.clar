(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-CHANNEL (err u101))
(define-constant ERR-INVALID-PARTNER (err u102))
(define-constant ERR-PROGRAM-ACTIVE (err u103))

(define-map distribution-channels
  { channel-id: uint }
  { channel-name: (string-utf8 256), channel-type: uint, status: uint }
)

(define-map partner-selection
  { channel-id: uint, partner-id: uint }
  { partner-name: (string-utf8 256), rating: uint, approved: bool }
)

(define-map program-design
  { channel-id: uint }
  { program-name: (string-utf8 256), commission-rate: uint, incentive-pool: uint }
)

(define-map channel-performance
  { channel-id: uint }
  { total-revenue: uint, partner-count: uint, satisfaction-score: uint }
)

(define-map partner-metrics
  { channel-id: uint, partner-id: uint }
  { sales-volume: uint, commission-earned: uint, performance-tier: uint }
)

(define-data-var channel-counter uint u0)
(define-data-var total-active-channels uint u0)
(define-data-var total-distributed-value uint u0)

(define-public (create-distribution-channel (channel-name (string-utf8 256)) (channel-type uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (> (len channel-name) u0) (< channel-type u10)) ERR-INVALID-CHANNEL)
    (let ((ch-id (var-get channel-counter)))
      (map-set distribution-channels
        { channel-id: ch-id }
        { channel-name: channel-name, channel-type: channel-type, status: u1 }
      )
      (var-set channel-counter (+ ch-id u1))
      (var-set total-active-channels (+ (var-get total-active-channels) u1))
      (ok ch-id)
    )
  )
)

(define-public (select-partner (channel-id uint) (partner-id uint) (partner-name (string-utf8 256)) (rating uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (< rating u101) (is-some (map-get? distribution-channels { channel-id: channel-id }))) ERR-INVALID-PARTNER)
    (ok (map-set partner-selection
      { channel-id: channel-id, partner-id: partner-id }
      { partner-name: partner-name, rating: rating, approved: false }
    ))
  )
)

(define-public (approve-partner (channel-id uint) (partner-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (match (map-get? partner-selection { channel-id: channel-id, partner-id: partner-id })
      partner (ok (map-set partner-selection
        { channel-id: channel-id, partner-id: partner-id }
        { partner-name: (get partner-name partner), rating: (get rating partner), approved: true }
      ))
      (err ERR-INVALID-PARTNER)
    )
  )
)

(define-public (design-incentive-program (channel-id uint) (program-name (string-utf8 256)) (commission-rate uint) (incentive-pool uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (<= commission-rate u50) (is-some (map-get? distribution-channels { channel-id: channel-id }))) ERR-PROGRAM-ACTIVE)
    (ok (map-set program-design
      { channel-id: channel-id }
      { program-name: program-name, commission-rate: commission-rate, incentive-pool: incentive-pool }
    ))
  )
)

(define-public (update-channel-performance (channel-id uint) (revenue uint) (partner-count uint) (satisfaction uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (<= satisfaction u100) (is-some (map-get? distribution-channels { channel-id: channel-id }))) ERR-INVALID-CHANNEL)
    (map-set channel-performance
      { channel-id: channel-id }
      { total-revenue: revenue, partner-count: partner-count, satisfaction-score: satisfaction }
    )
    (var-set total-distributed-value (+ (var-get total-distributed-value) revenue))
    (ok revenue)
  )
)

(define-public (record-partner-metrics (channel-id uint) (partner-id uint) (sales-vol uint) (commission uint) (tier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (< tier u5) ERR-INVALID-PARTNER)
    (ok (map-set partner-metrics
      { channel-id: channel-id, partner-id: partner-id }
      { sales-volume: sales-vol, commission-earned: commission, performance-tier: tier }
    ))
  )
)

(define-read-only (get-channel (channel-id uint))
  (map-get? distribution-channels { channel-id: channel-id })
)

(define-read-only (get-partner (channel-id uint) (partner-id uint))
  (map-get? partner-selection { channel-id: channel-id, partner-id: partner-id })
)

(define-read-only (get-program (channel-id uint))
  (map-get? program-design { channel-id: channel-id })
)

(define-read-only (get-performance (channel-id uint))
  (map-get? channel-performance { channel-id: channel-id })
)

(define-read-only (get-partner-metrics (channel-id uint) (partner-id uint))
  (map-get? partner-metrics { channel-id: channel-id, partner-id: partner-id })
)

(define-read-only (get-total-channels)
  (var-get total-active-channels)
)

(define-read-only (get-total-distributed)
  (var-get total-distributed-value)
)

