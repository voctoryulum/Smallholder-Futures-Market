(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_INVALID_PRICE (err u301))
(define-constant ERR_NO_PRICES (err u302))
(define-constant ERR_ALREADY_REPORTED (err u303))

(define-data-var contract-owner principal tx-sender)
(define-data-var price-round-nonce uint u0)

(define-map authorized-reporters
    { reporter: principal }
    { is-authorized: bool }
)

(define-map price-submissions
    { round-id: uint, reporter: principal }
    { price: uint, crop-type: (string-ascii 50), timestamp: uint }
)

(define-map round-metadata
    { round-id: uint }
    { crop-type: (string-ascii 50), submission-count: uint, finalized: bool }
)

(define-map finalized-prices
    { round-id: uint }
    { crop-type: (string-ascii 50), median-price: uint, block-height: uint }
)

(define-public (authorize-reporter (reporter principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
        (map-set authorized-reporters { reporter: reporter } { is-authorized: true })
        (ok true)
    )
)

(define-public (revoke-reporter (reporter principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
        (map-set authorized-reporters { reporter: reporter } { is-authorized: false })
        (ok true)
    )
)

(define-public (submit-price (round-id uint) (crop-type (string-ascii 50)) (price uint))
    (let
        (
            (reporter-auth (default-to { is-authorized: false } (map-get? authorized-reporters { reporter: tx-sender })))
            (existing-submission (map-get? price-submissions { round-id: round-id, reporter: tx-sender }))
        )
        (asserts! (get is-authorized reporter-auth) ERR_UNAUTHORIZED)
        (asserts! (> price u0) ERR_INVALID_PRICE)
        (asserts! (is-none existing-submission) ERR_ALREADY_REPORTED)
        (map-set price-submissions
            { round-id: round-id, reporter: tx-sender }
            { price: price, crop-type: crop-type, timestamp: stacks-block-height }
        )
        (ok true)
    )
)

(define-read-only (get-latest-price (crop-type (string-ascii 50)))
    (get-price-for-round (var-get price-round-nonce) crop-type)
)

(define-read-only (get-price-for-round (round-id uint) (crop-type (string-ascii 50)))
    (map-get? finalized-prices { round-id: round-id })
)

(define-read-only (is-reporter-authorized (reporter principal))
    (default-to false (get is-authorized (map-get? authorized-reporters { reporter: reporter })))
)

(define-read-only (get-current-round)
    (var-get price-round-nonce)
)
