(define-constant ERR_USER_NOT_FOUND (err u200))
(define-constant ERR_INVALID_RATING (err u201))

(define-map user-reputation
    { user: principal }
    {
        total-contracts: uint,
        completed-contracts: uint,
        cancelled-contracts: uint,
        total-rating-points: uint,
        rating-count: uint,
        first-contract-block: uint,
        last-activity-block: uint
    }
)

(define-map contract-ratings
    { contract-id: uint }
    {
        farmer-rated: bool,
        buyer-rated: bool,
        farmer-rating: uint,
        buyer-rating: uint
    }
)

(define-public (initialize-user)
    (let
        (
            (existing-record (map-get? user-reputation { user: tx-sender }))
        )
        (if (is-none existing-record)
            (begin
                (map-set user-reputation
                    { user: tx-sender }
                    {
                        total-contracts: u0,
                        completed-contracts: u0,
                        cancelled-contracts: u0,
                        total-rating-points: u0,
                        rating-count: u0,
                        first-contract-block: stacks-block-height,
                        last-activity-block: stacks-block-height
                    }
                )
                (ok true)
            )
            (ok true)
        )
    )
)

(define-public (record-contract-created (user principal))
    (let
        (
            (user-data (default-to 
                {
                    total-contracts: u0,
                    completed-contracts: u0,
                    cancelled-contracts: u0,
                    total-rating-points: u0,
                    rating-count: u0,
                    first-contract-block: stacks-block-height,
                    last-activity-block: stacks-block-height
                }
                (map-get? user-reputation { user: user })
            ))
        )
        (map-set user-reputation
            { user: user }
            (merge user-data {
                total-contracts: (+ (get total-contracts user-data) u1),
                last-activity-block: stacks-block-height
            })
        )
        (ok true)
    )
)

(define-public (record-contract-completed (user principal))
    (let
        (
            (user-data (unwrap! (map-get? user-reputation { user: user }) ERR_USER_NOT_FOUND))
        )
        (map-set user-reputation
            { user: user }
            (merge user-data {
                completed-contracts: (+ (get completed-contracts user-data) u1),
                last-activity-block: stacks-block-height
            })
        )
        (ok true)
    )
)

(define-public (record-contract-cancelled (user principal))
    (let
        (
            (user-data (unwrap! (map-get? user-reputation { user: user }) ERR_USER_NOT_FOUND))
        )
        (map-set user-reputation
            { user: user }
            (merge user-data {
                cancelled-contracts: (+ (get cancelled-contracts user-data) u1),
                last-activity-block: stacks-block-height
            })
        )
        (ok true)
    )
)

(define-public (rate-counterparty (contract-id uint) (rating uint) (is-rating-farmer bool))
    (let
        (
            (rating-data (default-to
                {
                    farmer-rated: false,
                    buyer-rated: false,
                    farmer-rating: u0,
                    buyer-rating: u0
                }
                (map-get? contract-ratings { contract-id: contract-id })
            ))
        )
        (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
        (map-set contract-ratings
            { contract-id: contract-id }
            (if is-rating-farmer
                (merge rating-data { farmer-rated: true, farmer-rating: rating })
                (merge rating-data { buyer-rated: true, buyer-rating: rating })
            )
        )
        (ok true)
    )
)

(define-public (update-user-rating (user principal) (rating uint))
    (let
        (
            (user-data (unwrap! (map-get? user-reputation { user: user }) ERR_USER_NOT_FOUND))
        )
        (map-set user-reputation
            { user: user }
            (merge user-data {
                total-rating-points: (+ (get total-rating-points user-data) rating),
                rating-count: (+ (get rating-count user-data) u1)
            })
        )
        (ok true)
    )
)

(define-read-only (get-user-reputation (user principal))
    (map-get? user-reputation { user: user })
)

(define-read-only (get-contract-rating (contract-id uint))
    (map-get? contract-ratings { contract-id: contract-id })
)

(define-read-only (calculate-average-rating (user principal))
    (match (map-get? user-reputation { user: user })
        user-data 
            (if (> (get rating-count user-data) u0)
                (some (/ (get total-rating-points user-data) (get rating-count user-data)))
                none
            )
        none
    )
)

(define-read-only (get-completion-rate (user principal))
    (match (map-get? user-reputation { user: user })
        user-data
            (if (> (get total-contracts user-data) u0)
                (some (/ (* (get completed-contracts user-data) u100) (get total-contracts user-data)))
                none
            )
        none
    )
)
