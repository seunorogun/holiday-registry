;; title: holiday-registry
;; version: 1.0.0
;; summary: Decentralized Holiday Registry - Communities vote to create new cultural holidays on-chain
;; description: A simple contract allowing communities to propose new holidays, vote on them, and register approved holidays

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-not-active (err u103))
(define-constant err-insufficient-votes (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-input (err u106))

;; Minimum votes required to approve a holiday (can be adjusted)
(define-constant min-votes-required u10)

;; Voting period in blocks (approximately 1 week at 10 min/block = 1008 blocks)
(define-constant voting-period u1008)

;; data vars
(define-data-var next-proposal-id uint u1)
(define-data-var next-holiday-id uint u1)

;; data maps

;; Store registered holidays
(define-map holidays
    uint ;; holiday-id
    {
        name: (string-ascii 100),
        description: (string-utf8 500),
        date: (string-ascii 10), ;; format: MM-DD
        proposer: principal,
        votes-received: uint,
        block-height: uint
    }
)

;; Store holiday proposals
(define-map proposals
    uint ;; proposal-id
    {
        name: (string-ascii 100),
        description: (string-utf8 500),
        date: (string-ascii 10), ;; format: MM-DD
        proposer: principal,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool } ;; true = for, false = against
)

;; Track holiday names to prevent duplicates
(define-map holiday-names
    (string-ascii 100)
    bool
)

;; public functions

;; Propose a new holiday
(define-public (propose-holiday (name (string-ascii 100)) (description (string-utf8 500)) (date (string-ascii 10)))
    (let
        (
            (proposal-id (var-get next-proposal-id))
            (current-block block-height)
        )
        ;; Validate inputs
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (> (len description) u0) err-invalid-input)
        (asserts! (is-eq (len date) u5) err-invalid-input) ;; MM-DD format

        ;; Check if holiday name already exists
        (asserts! (is-none (map-get? holiday-names name)) err-already-exists)

        ;; Create proposal
        (map-set proposals proposal-id {
            name: name,
            description: description,
            date: date,
            proposer: tx-sender,
            votes-for: u0,
            votes-against: u0,
            start-block: current-block,
            end-block: (+ current-block voting-period),
            executed: false
        })

        ;; Increment proposal ID
        (var-set next-proposal-id (+ proposal-id u1))

        (ok proposal-id)
    )
)

;; Vote on a holiday proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (current-block block-height)
        )
        ;; Check if already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

        ;; Check if voting period is active
        (asserts! (and
            (>= current-block (get start-block proposal))
            (<= current-block (get end-block proposal))
            (is-eq (get executed proposal) false)
        ) err-proposal-not-active)

        ;; Record vote
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } { vote: vote-for })

        ;; Update vote count
        (if vote-for
            (map-set proposals proposal-id (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
            (map-set proposals proposal-id (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
        )

        (ok true)
    )
)

;; Execute a proposal and register the holiday if approved
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (current-block block-height)
            (holiday-id (var-get next-holiday-id))
        )
        ;; Check if voting period has ended
        (asserts! (> current-block (get end-block proposal)) err-proposal-not-active)

        ;; Check if not already executed
        (asserts! (is-eq (get executed proposal) false) err-proposal-not-active)

        ;; Check if proposal has enough votes
        (asserts! (>= (get votes-for proposal) min-votes-required) err-insufficient-votes)

        ;; Check if more votes for than against
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-insufficient-votes)

        ;; Mark proposal as executed
        (map-set proposals proposal-id (merge proposal { executed: true }))

        ;; Register the holiday
        (map-set holidays holiday-id {
            name: (get name proposal),
            description: (get description proposal),
            date: (get date proposal),
            proposer: (get proposer proposal),
            votes-received: (get votes-for proposal),
            block-height: current-block
        })

        ;; Mark holiday name as taken
        (map-set holiday-names (get name proposal) true)

        ;; Increment holiday ID
        (var-set next-holiday-id (+ holiday-id u1))

        (ok holiday-id)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get holiday details
(define-read-only (get-holiday (holiday-id uint))
    (map-get? holidays holiday-id)
)

;; Check if user voted on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get total number of proposals
(define-read-only (get-total-proposals)
    (ok (- (var-get next-proposal-id) u1))
)

;; Get total number of registered holidays
(define-read-only (get-total-holidays)
    (ok (- (var-get next-holiday-id) u1))
)

;; Check if a proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (and
            (<= block-height (get end-block proposal))
            (is-eq (get executed proposal) false)
        ))
        (err err-not-found)
    )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            is-active: (and
                (<= block-height (get end-block proposal))
                (is-eq (get executed proposal) false)
            ),
            can-execute: (and
                (> block-height (get end-block proposal))
                (is-eq (get executed proposal) false)
                (>= (get votes-for proposal) min-votes-required)
                (> (get votes-for proposal) (get votes-against proposal))
            )
        })
        (err err-not-found)
    )
)
