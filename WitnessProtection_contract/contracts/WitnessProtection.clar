;; title: WitnessProtection
;; version: 1.0.0
;; summary: Multi-signature wallet for witness compensation requiring court and prosecutor approval
;; description: A smart contract that manages witness compensation payments with mandatory approval from both court and prosecutor authorities

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-INITIALIZED (err u101))
(define-constant ERR-NOT-INITIALIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-PAYMENT-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-APPROVED (err u105))
(define-constant ERR-NOT-APPROVED (err u106))
(define-constant ERR-ALREADY-EXECUTED (err u107))
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-INVALID-WITNESS (err u109))

;; data vars
(define-data-var court-authority (optional principal) none)
(define-data-var prosecutor-authority (optional principal) none)
(define-data-var is-initialized bool false)
(define-data-var payment-nonce uint u0)

;; data maps
;; Track payment requests
(define-map payment-requests
    uint
    {
        witness: principal,
        amount: uint,
        description: (string-ascii 256),
        court-approved: bool,
        prosecutor-approved: bool,
        executed: bool,
        created-at: uint
    }
)

;; Track total compensation per witness
(define-map witness-compensation
    principal
    uint
)

;; public functions

;; Initialize the contract with court and prosecutor authorities
(define-public (initialize (court principal) (prosecutor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get is-initialized)) ERR-ALREADY-INITIALIZED)
        (var-set court-authority (some court))
        (var-set prosecutor-authority (some prosecutor))
        (var-set is-initialized true)
        (ok true)
    )
)

;; Submit a payment request for a witness
(define-public (submit-payment-request (witness principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (current-nonce (var-get payment-nonce))
        )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq witness tx-sender)) ERR-INVALID-WITNESS)

        ;; Only court or prosecutor can submit payment requests
        (asserts! (or
            (is-eq tx-sender (unwrap! (var-get court-authority) ERR-NOT-AUTHORIZED))
            (is-eq tx-sender (unwrap! (var-get prosecutor-authority) ERR-NOT-AUTHORIZED))
        ) ERR-NOT-AUTHORIZED)

        (map-set payment-requests current-nonce {
            witness: witness,
            amount: amount,
            description: description,
            court-approved: false,
            prosecutor-approved: false,
            executed: false,
            created-at: block-height
        })

        (var-set payment-nonce (+ current-nonce u1))
        (ok current-nonce)
    )
)

;; Court approval for payment request
(define-public (approve-by-court (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payment-requests payment-id) ERR-PAYMENT-NOT-FOUND))
        )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-eq tx-sender (unwrap! (var-get court-authority) ERR-NOT-AUTHORIZED)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get court-approved payment)) ERR-ALREADY-APPROVED)
        (asserts! (not (get executed payment)) ERR-ALREADY-EXECUTED)

        (map-set payment-requests payment-id
            (merge payment { court-approved: true })
        )
        (ok true)
    )
)

;; Prosecutor approval for payment request
(define-public (approve-by-prosecutor (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payment-requests payment-id) ERR-PAYMENT-NOT-FOUND))
        )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-eq tx-sender (unwrap! (var-get prosecutor-authority) ERR-NOT-AUTHORIZED)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get prosecutor-approved payment)) ERR-ALREADY-APPROVED)
        (asserts! (not (get executed payment)) ERR-ALREADY-EXECUTED)

        (map-set payment-requests payment-id
            (merge payment { prosecutor-approved: true })
        )
        (ok true)
    )
)

;; Execute payment when both approvals are received
(define-public (execute-payment (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payment-requests payment-id) ERR-PAYMENT-NOT-FOUND))
            (witness (get witness payment))
            (amount (get amount payment))
            (current-compensation (default-to u0 (map-get? witness-compensation witness)))
        )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (get court-approved payment) ERR-NOT-APPROVED)
        (asserts! (get prosecutor-approved payment) ERR-NOT-APPROVED)
        (asserts! (not (get executed payment)) ERR-ALREADY-EXECUTED)
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) ERR-INSUFFICIENT-FUNDS)

        ;; Transfer STX to witness
        (try! (as-contract (stx-transfer? amount tx-sender witness)))

        ;; Update payment status
        (map-set payment-requests payment-id
            (merge payment { executed: true })
        )

        ;; Update total compensation for witness
        (map-set witness-compensation witness (+ current-compensation amount))

        (ok true)
    )
)

;; Deposit funds to the contract
(define-public (deposit (amount uint))
    (begin
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)

;; read only functions

;; Get payment request details
(define-read-only (get-payment-request (payment-id uint))
    (map-get? payment-requests payment-id)
)

;; Get total compensation for a witness
(define-read-only (get-witness-compensation (witness principal))
    (ok (default-to u0 (map-get? witness-compensation witness)))
)

;; Get court authority
(define-read-only (get-court-authority)
    (ok (var-get court-authority))
)

;; Get prosecutor authority
(define-read-only (get-prosecutor-authority)
    (ok (var-get prosecutor-authority))
)

;; Get contract balance
(define-read-only (get-contract-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get current payment nonce
(define-read-only (get-payment-nonce)
    (ok (var-get payment-nonce))
)

;; Check if contract is initialized
(define-read-only (is-contract-initialized)
    (ok (var-get is-initialized))
)

;; Check if payment is fully approved
(define-read-only (is-payment-approved (payment-id uint))
    (match (map-get? payment-requests payment-id)
        payment (ok (and (get court-approved payment) (get prosecutor-approved payment)))
        (ok false)
    )
)
