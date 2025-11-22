;; title: SpecDAO
;; version: 1.0.0
;; summary: Professional voting protocol for technical specification adoption
;; description: Industry best practice standardization via stake-weighted consensus mechanisms

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-voting-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-insufficient-stake (err u106))
(define-constant err-invalid-params (err u107))

;; Minimum stake required to create a proposal (1000 STX)
(define-constant min-proposal-stake u1000000000)

;; Voting duration in blocks (~14 days at 10 min/block)
(define-constant voting-period u2016)

;; data vars
;;
(define-data-var proposal-counter uint u0)
(define-data-var min-quorum-percentage uint u20) ;; 20% minimum quorum

;; data maps
;;

;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        spec-url: (string-ascii 200),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-stake: uint,
        executed: bool,
        passed: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-for: bool,
        stake-amount: uint,
        block-height: uint
    }
)

;; Track user stakes for voting power
(define-map user-stakes
    principal
    uint
)

;; public functions
;;

;; Stake tokens to gain voting power
(define-public (stake-tokens (amount uint))
    (let
        (
            (current-stake (default-to u0 (map-get? user-stakes tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-params)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok (map-set user-stakes tx-sender (+ current-stake amount)))
    )
)

;; Unstake tokens (reduces voting power)
(define-public (unstake-tokens (amount uint))
    (let
        (
            (current-stake (default-to u0 (map-get? user-stakes tx-sender)))
        )
        (asserts! (>= current-stake amount) err-insufficient-stake)
        (asserts! (> amount u0) err-invalid-params)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (ok (map-set user-stakes tx-sender (- current-stake amount)))
    )
)

;; Create a new specification proposal
(define-public (create-proposal (title (string-ascii 100))
                                (description (string-ascii 500))
                                (spec-url (string-ascii 200)))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (proposer-stake (default-to u0 (map-get? user-stakes tx-sender)))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height voting-period))
        )
        ;; Check proposer has minimum stake
        (asserts! (>= proposer-stake min-proposal-stake) err-insufficient-stake)

        ;; Create proposal
        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                spec-url: spec-url,
                start-block: start-block,
                end-block: end-block,
                votes-for: u0,
                votes-against: u0,
                total-stake: u0,
                executed: false,
                passed: false
            }
        )

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast a stake-weighted vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-stake (default-to u0 (map-get? user-stakes tx-sender)))
            (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
        )
        ;; Validation checks
        (asserts! (> voter-stake u0) err-insufficient-stake)
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (>= stacks-block-height (get start-block proposal)) err-voting-closed)
        (asserts! (< stacks-block-height (get end-block proposal)) err-voting-closed)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote-for: vote-for,
                stake-amount: voter-stake,
                block-height: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal
                {
                    votes-for: (if vote-for
                                    (+ (get votes-for proposal) voter-stake)
                                    (get votes-for proposal)),
                    votes-against: (if vote-for
                                        (get votes-against proposal)
                                        (+ (get votes-against proposal) voter-stake)),
                    total-stake: (+ (get total-stake proposal) voter-stake)
                }
            )
        )

        (ok true)
    )
)

;; Execute/finalize a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (total-votes (get total-stake proposal))
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
        )
        ;; Check voting period has ended
        (asserts! (>= stacks-block-height (get end-block proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-already-exists)

        ;; Determine if proposal passed
        (let
            (
                (passed (and
                            (> votes-for votes-against)
                            (>= (* total-votes u100)
                                (* (get-total-staked) (var-get min-quorum-percentage)))))
            )
            (map-set proposals proposal-id
                (merge proposal
                    {
                        executed: true,
                        passed: passed
                    }
                )
            )
            (ok passed)
        )
    )
)

;; Admin function to update minimum quorum percentage
(define-public (set-min-quorum (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-quorum u100) err-invalid-params)
        (ok (var-set min-quorum-percentage new-quorum))
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details for a specific voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get user's current stake
(define-read-only (get-user-stake (user principal))
    (default-to u0 (map-get? user-stakes user))
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get minimum quorum percentage
(define-read-only (get-min-quorum)
    (ok (var-get min-quorum-percentage))
)

;; Check if a proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
                    (>= stacks-block-height (get start-block proposal))
                    (< stacks-block-height (get end-block proposal)))
        false
    )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-stake: (get total-stake proposal),
            executed: (get executed proposal),
            passed: (get passed proposal)
        })
        err-not-found
    )
)

;; private functions
;;

;; Calculate total staked tokens across all users
(define-private (get-total-staked)
    ;; This is a simplified version - in production, you'd track this in a data-var
    ;; and update it on stake/unstake operations for efficiency
    u100000000000 ;; Placeholder: 100,000 STX
)
