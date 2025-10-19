;; title: carbon-bridge
;; version: 1.0.0
;; summary: Cross-chain carbon credit transfer bridge
;; description: This contract enables the bridging of carbon credits between different blockchain networks,
;;              allowing users to lock credits on one chain and mint/unlock them on another.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-TRANSFER-ALREADY-PROCESSED (err u103))
(define-constant ERR-TRANSFER-NOT-FOUND (err u104))
(define-constant ERR-INVALID-CHAIN (err u105))
(define-constant ERR-BRIDGE-PAUSED (err u106))
(define-constant ERR-INVALID-RECIPIENT (err u107))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-TRANSFER-AMOUNT u1)
(define-constant MAX-TRANSFER-AMOUNT u1000000)

;; Data variables
(define-data-var bridge-paused bool false)
(define-data-var total-locked uint u0)
(define-data-var total-unlocked uint u0)
(define-data-var transfer-nonce uint u0)

;; Data maps
;; Track user balances locked in the bridge
(define-map user-balances principal uint)

;; Track transfers by unique ID
(define-map transfers
    uint
    {
        sender: principal,
        recipient: (string-ascii 64),
        amount: uint,
        target-chain: (string-ascii 32),
        timestamp: uint,
        processed: bool
    }
)

;; Track processed transfer hashes from other chains (to prevent double-claiming)
(define-map processed-incoming-transfers (buff 32) bool)

;; Track authorized validators who can confirm cross-chain transfers
(define-map authorized-validators principal bool)

;; Track supported chains
(define-map supported-chains (string-ascii 32) bool)

;; Initialize contract with owner as validator and add default supported chains
(map-set authorized-validators CONTRACT-OWNER true)
(map-set supported-chains "ethereum" true)
(map-set supported-chains "polygon" true)
(map-set supported-chains "binance-smart-chain" true)

;; Public functions

;; Lock carbon credits to initiate cross-chain transfer
(define-public (lock-credits (amount uint) (recipient (string-ascii 64)) (target-chain (string-ascii 32)))
    (let
        (
            (sender tx-sender)
            (current-nonce (var-get transfer-nonce))
        )
        ;; Validation checks
        (asserts! (not (var-get bridge-paused)) ERR-BRIDGE-PAUSED)
        (asserts! (>= amount MIN-TRANSFER-AMOUNT) ERR-INVALID-AMOUNT)
        (asserts! (<= amount MAX-TRANSFER-AMOUNT) ERR-INVALID-AMOUNT)
        (asserts! (is-chain-supported target-chain) ERR-INVALID-CHAIN)
        (asserts! (> (len recipient) u0) ERR-INVALID-RECIPIENT)

        ;; Update user balance
        (map-set user-balances sender (+ (get-user-balance sender) amount))

        ;; Record transfer
        (map-set transfers current-nonce {
            sender: sender,
            recipient: recipient,
            amount: amount,
            target-chain: target-chain,
            timestamp: stacks-block-height,
            processed: false
        })

        ;; Update state
        (var-set total-locked (+ (var-get total-locked) amount))
        (var-set transfer-nonce (+ current-nonce u1))

        (ok current-nonce)
    )
)

;; Unlock carbon credits from cross-chain transfer (called by validators)
(define-public (unlock-credits (recipient principal) (amount uint) (source-chain (string-ascii 32)) (transfer-hash (buff 32)))
    (let
        (
            (caller tx-sender)
        )
        ;; Validation checks
        (asserts! (not (var-get bridge-paused)) ERR-BRIDGE-PAUSED)
        (asserts! (is-validator caller) ERR-NOT-AUTHORIZED)
        (asserts! (>= amount MIN-TRANSFER-AMOUNT) ERR-INVALID-AMOUNT)
        (asserts! (is-chain-supported source-chain) ERR-INVALID-CHAIN)
        (asserts! (not (is-transfer-processed transfer-hash)) ERR-TRANSFER-ALREADY-PROCESSED)

        ;; Mark transfer as processed
        (map-set processed-incoming-transfers transfer-hash true)

        ;; Update recipient balance (decrease locked amount)
        (let ((current-balance (get-user-balance recipient)))
            (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)
            (map-set user-balances recipient (- current-balance amount))
        )

        ;; Update state
        (var-set total-unlocked (+ (var-get total-unlocked) amount))

        (ok true)
    )
)

;; Cancel a pending transfer (only by original sender before processing)
(define-public (cancel-transfer (transfer-id uint))
    (let
        (
            (transfer (unwrap! (map-get? transfers transfer-id) ERR-TRANSFER-NOT-FOUND))
            (sender tx-sender)
        )
        ;; Only original sender can cancel
        (asserts! (is-eq sender (get sender transfer)) ERR-NOT-AUTHORIZED)
        ;; Can only cancel if not yet processed
        (asserts! (not (get processed transfer)) ERR-TRANSFER-ALREADY-PROCESSED)

        ;; Mark as processed to prevent re-execution
        (map-set transfers transfer-id (merge transfer { processed: true }))

        ;; Refund the locked amount
        (let ((sender-balance (get-user-balance sender)))
            (map-set user-balances sender (- sender-balance (get amount transfer)))
        )

        ;; Update total locked
        (var-set total-locked (- (var-get total-locked) (get amount transfer)))

        (ok true)
    )
)

;; Admin functions

;; Add or remove authorized validator
(define-public (set-validator (validator principal) (authorized bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-validators validator authorized))
    )
)

;; Add or remove supported chain
(define-public (set-supported-chain (chain (string-ascii 32)) (supported bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set supported-chains chain supported))
    )
)

;; Pause or unpause the bridge
(define-public (set-bridge-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (var-set bridge-paused paused))
    )
)

;; Read-only functions

;; Get user's locked balance
(define-read-only (get-user-balance (user principal))
    (default-to u0 (map-get? user-balances user))
)

;; Get transfer details by ID
(define-read-only (get-transfer (transfer-id uint))
    (map-get? transfers transfer-id)
)

;; Check if a transfer has been processed
(define-read-only (is-transfer-processed (transfer-hash (buff 32)))
    (default-to false (map-get? processed-incoming-transfers transfer-hash))
)

;; Check if an address is an authorized validator
(define-read-only (is-validator (address principal))
    (default-to false (map-get? authorized-validators address))
)

;; Check if a chain is supported
(define-read-only (is-chain-supported (chain (string-ascii 32)))
    (default-to false (map-get? supported-chains chain))
)

;; Get bridge statistics
(define-read-only (get-bridge-stats)
    {
        total-locked: (var-get total-locked),
        total-unlocked: (var-get total-unlocked),
        transfer-count: (var-get transfer-nonce),
        is-paused: (var-get bridge-paused)
    }
)

;; Get current transfer nonce
(define-read-only (get-current-nonce)
    (var-get transfer-nonce)
)

;; Check if bridge is paused
(define-read-only (is-bridge-paused)
    (var-get bridge-paused)
)
