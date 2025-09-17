(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_CONTRACT_NOT_FOUND (err u101))
(define-constant ERR_CONTRACT_EXPIRED (err u102))
(define-constant ERR_CONTRACT_ACTIVE (err u103))
(define-constant ERR_INSUFFICIENT_COLLATERAL (err u104))
(define-constant ERR_ALREADY_ACCEPTED (err u105))
(define-constant ERR_NOT_MATURE (err u106))
(define-constant ERR_ALREADY_SETTLED (err u107))

(define-data-var contract-id-nonce uint u0)

(define-map contracts
    { contract-id: uint }
    {
        farmer: principal,
        crop-type: (string-ascii 50),
        quantity: uint,
        price-per-unit: uint,
        maturity-block: uint,
        collateral-required: uint,
        buyer: (optional principal),
        collateral-deposited: uint,
        is-settled: bool,
        settlement-price: uint
    }
)

(define-map user-balances
    { user: principal }
    { balance: uint }
)

(define-public (create-contract 
    (crop-type (string-ascii 50))
    (quantity uint)
    (price-per-unit uint)
    (blocks-to-maturity uint)
    (collateral-percentage uint))
    (let 
        (
            (new-contract-id (+ (var-get contract-id-nonce) u1))
            (maturity-block (+ stacks-block-height blocks-to-maturity))
            (total-value (* quantity price-per-unit))
            (collateral-required (/ (* total-value collateral-percentage) u100))
        )
        (map-set contracts
            { contract-id: new-contract-id }
            {
                farmer: tx-sender,
                crop-type: crop-type,
                quantity: quantity,
                price-per-unit: price-per-unit,
                maturity-block: maturity-block,
                collateral-required: collateral-required,
                buyer: none,
                collateral-deposited: u0,
                is-settled: false,
                settlement-price: u0
            }
        )
        (var-set contract-id-nonce new-contract-id)
        (ok new-contract-id)
    )
)

(define-public (accept-contract (contract-id uint))
    (let 
        (
            (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
            (collateral-needed (get collateral-required contract-data))
        )
        (asserts! (is-none (get buyer contract-data)) ERR_ALREADY_ACCEPTED)
        (asserts! (> (get maturity-block contract-data) stacks-block-height) ERR_CONTRACT_EXPIRED)
        (try! (stx-transfer? collateral-needed tx-sender (as-contract tx-sender)))
        (map-set contracts
            { contract-id: contract-id }
            (merge contract-data {
                buyer: (some tx-sender),
                collateral-deposited: collateral-needed
            })
        )
        (ok true)
    )
)

(define-public (settle-contract (contract-id uint) (final-price uint))
    (let 
        (
            (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
            (farmer (get farmer contract-data))
            (buyer-opt (get buyer contract-data))
            (agreed-price (get price-per-unit contract-data))
            (quantity (get quantity contract-data))
            (collateral (get collateral-deposited contract-data))
        )
        (asserts! (or (is-eq tx-sender farmer) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
        (asserts! (>= stacks-block-height (get maturity-block contract-data)) ERR_NOT_MATURE)
        (asserts! (not (get is-settled contract-data)) ERR_ALREADY_SETTLED)
        (asserts! (is-some buyer-opt) ERR_CONTRACT_NOT_FOUND)
        
        (let 
            (
                (buyer (unwrap-panic buyer-opt))
                (price-difference (if (> final-price agreed-price) 
                    (- final-price agreed-price) 
                    (- agreed-price final-price)))
                (settlement-amount (* price-difference quantity))
            )
            (if (> final-price agreed-price)
                (begin
                    (if (>= collateral settlement-amount)
                        (begin
                            (try! (as-contract (stx-transfer? settlement-amount (as-contract tx-sender) farmer)))
                            (try! (as-contract (stx-transfer? (- collateral settlement-amount) (as-contract tx-sender) buyer)))
                        )
                        (begin
                            (try! (as-contract (stx-transfer? collateral (as-contract tx-sender) farmer)))
                        )
                    )
                )
                (begin
                    (try! (as-contract (stx-transfer? collateral (as-contract tx-sender) buyer)))
                )
            )
            (map-set contracts
                { contract-id: contract-id }
                (merge contract-data {
                    is-settled: true,
                    settlement-price: final-price
                })
            )
            (ok true)
        )
    )
)

(define-public (cancel-contract (contract-id uint))
    (let 
        (
            (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get farmer contract-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-none (get buyer contract-data)) ERR_CONTRACT_ACTIVE)
        (map-delete contracts { contract-id: contract-id })
        (ok true)
    )
)

(define-read-only (get-contract (contract-id uint))
    (map-get? contracts { contract-id: contract-id })
)

(define-read-only (get-current-block)
    stacks-block-height
)

(define-read-only (is-contract-mature (contract-id uint))
    (match (map-get? contracts { contract-id: contract-id })
        contract-data (>= stacks-block-height (get maturity-block contract-data))
        false
    )
)

(define-read-only (get-contract-value (contract-id uint))
    (match (map-get? contracts { contract-id: contract-id })
        contract-data (* (get quantity contract-data) (get price-per-unit contract-data))
        u0
    )
)

(define-read-only (get-next-contract-id)
    (+ (var-get contract-id-nonce) u1)
)

(define-read-only (calculate-collateral (total-value uint) (percentage uint))
    (/ (* total-value percentage) u100)
)
