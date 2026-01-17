;; title: UrgentVote
;; version: 1.0.0
;; summary: Time-sensitive voting platform for urgent community decisions
;; description: Emergency voting protocol featuring compressed voting windows
;;              and oracle-verified crisis legitimacy for rapid decision-making

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-VOTING-CLOSED (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-INVALID-VOTE (err u104))
(define-constant ERR-PROPOSAL-NOT-VERIFIED (err u105))
(define-constant ERR-INVALID-DURATION (err u106))
(define-constant ERR-ORACLE-NOT-SET (err u107))
(define-constant ERR-CRISIS-NOT-VERIFIED (err u108))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u109))
(define-constant ERR-QUORUM-NOT-REACHED (err u110))
(define-constant ERR-INVALID-EMERGENCY-LEVEL (err u111))

;; Vote options
(define-constant VOTE-FOR u1)
(define-constant VOTE-AGAINST u2)
(define-constant VOTE-ABSTAIN u3)

;; Emergency levels (determines voting window duration)
(define-constant EMERGENCY-CRITICAL u1)    ;; 1 hour window (~6 blocks)
(define-constant EMERGENCY-HIGH u2)        ;; 6 hour window (~36 blocks)
(define-constant EMERGENCY-MEDIUM u3)      ;; 24 hour window (~144 blocks)
(define-constant EMERGENCY-LOW u4)         ;; 72 hour window (~432 blocks)

;; Block time estimates (in blocks, ~10 min per block on Stacks)
(define-constant BLOCKS-PER-HOUR u6)
(define-constant BLOCKS-CRITICAL u6)       ;; ~1 hour
(define-constant BLOCKS-HIGH u36)          ;; ~6 hours
(define-constant BLOCKS-MEDIUM u144)       ;; ~24 hours
(define-constant BLOCKS-LOW u432)          ;; ~72 hours

;; Quorum requirements (percentage of registered voters needed)
(define-constant QUORUM-PERCENTAGE u20)    ;; 20% minimum participation

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Oracle address for crisis verification
(define-data-var oracle-address (optional principal) none)

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Total registered voters
(define-data-var total-voters uint u0)

;; Protocol paused state
(define-data-var protocol-paused bool false)

;; ============================================
;; DATA MAPS
;; ============================================

;; Proposal structure
(define-map proposals
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        emergency-level: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        votes-abstain: uint,
        crisis-verified: bool,
        executed: bool,
        total-voters-at-creation: uint
    }
)

;; Track individual votes
(define-map voter-records
    { proposal-id: uint, voter: principal }
    { vote: uint, block-height: uint }
)

;; Registered voters (only registered voters can vote)
(define-map registered-voters
    principal
    { registered-at: uint, voting-power: uint }
)

;; Authorized proposal creators
(define-map authorized-creators
    principal
    bool
)

;; Crisis verification records from oracle
(define-map crisis-verifications
    uint
    { verified-by: principal, verified-at: uint, crisis-type: (string-ascii 50) }
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is the oracle
(define-private (is-oracle)
    (match (var-get oracle-address)
        oracle (is-eq tx-sender oracle)
        false
    )
)

;; Check if caller is authorized creator
(define-private (is-authorized-creator)
    (or (is-owner) (default-to false (map-get? authorized-creators tx-sender)))
)

;; Get voting window duration based on emergency level
(define-private (get-voting-duration (emergency-level uint))
    (if (is-eq emergency-level EMERGENCY-CRITICAL)
        BLOCKS-CRITICAL
        (if (is-eq emergency-level EMERGENCY-HIGH)
            BLOCKS-HIGH
            (if (is-eq emergency-level EMERGENCY-MEDIUM)
                BLOCKS-MEDIUM
                (if (is-eq emergency-level EMERGENCY-LOW)
                    BLOCKS-LOW
                    u0
                )
            )
        )
    )
)

;; Check if voting is open for a proposal
(define-private (is-voting-open (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
            (get crisis-verified proposal)
            (not (get executed proposal))
        )
        false
    )
)

;; Calculate if quorum is reached
(define-private (quorum-reached (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let (
                (total-votes (+ (+ (get votes-for proposal) (get votes-against proposal)) (get votes-abstain proposal)))
                (voters-at-creation (get total-voters-at-creation proposal))
                (required-votes (/ (* voters-at-creation QUORUM-PERCENTAGE) u100))
            )
            (>= total-votes required-votes))
        false
    )
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Set oracle address (owner only)
(define-public (set-oracle (oracle principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set oracle-address (some oracle))
        (ok true)
    )
)

;; Register a voter (owner only for now, could be governance-controlled)
(define-public (register-voter (voter principal) (voting-power uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set registered-voters voter { registered-at: stacks-block-height, voting-power: voting-power })
        (var-set total-voters (+ (var-get total-voters) u1))
        (ok true)
    )
)

;; Authorize a proposal creator
(define-public (authorize-creator (creator principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set authorized-creators creator true)
        (ok true)
    )
)

;; Revoke creator authorization
(define-public (revoke-creator (creator principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-delete authorized-creators creator)
        (ok true)
    )
)

;; Create an urgent proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (emergency-level uint))
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
        (duration (get-voting-duration emergency-level))
    )
        (asserts! (is-authorized-creator) ERR-NOT-AUTHORIZED)
        (asserts! (> duration u0) ERR-INVALID-EMERGENCY-LEVEL)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        (map-set proposals proposal-id {
            creator: tx-sender,
            title: title,
            description: description,
            emergency-level: emergency-level,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height duration),
            votes-for: u0,
            votes-against: u0,
            votes-abstain: u0,
            crisis-verified: false,
            executed: false,
            total-voters-at-creation: (var-get total-voters)
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Oracle verifies crisis legitimacy
(define-public (verify-crisis (proposal-id uint) (crisis-type (string-ascii 50)))
    (begin
        (asserts! (is-oracle) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? proposals proposal-id)) ERR-PROPOSAL-NOT-FOUND)

        (map-set crisis-verifications proposal-id {
            verified-by: tx-sender,
            verified-at: stacks-block-height,
            crisis-type: crisis-type
        })

        (match (map-get? proposals proposal-id)
            proposal (begin
                (map-set proposals proposal-id (merge proposal { crisis-verified: true }))
                (ok true)
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote uint))
    (let (
        (voter-info (map-get? registered-voters tx-sender))
    )
        ;; Check voter is registered
        (asserts! (is-some voter-info) ERR-NOT-AUTHORIZED)

        ;; Check proposal exists and voting is open
        (asserts! (is-voting-open proposal-id) ERR-VOTING-CLOSED)

        ;; Check voter hasn't already voted
        (asserts! (is-none (map-get? voter-records { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Check valid vote option
        (asserts! (or (is-eq vote VOTE-FOR) (or (is-eq vote VOTE-AGAINST) (is-eq vote VOTE-ABSTAIN))) ERR-INVALID-VOTE)

        ;; Record the vote
        (map-set voter-records
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote, block-height: stacks-block-height }
        )

        ;; Update vote counts
        (match (map-get? proposals proposal-id)
            proposal (begin
                (if (is-eq vote VOTE-FOR)
                    (map-set proposals proposal-id (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
                    (if (is-eq vote VOTE-AGAINST)
                        (map-set proposals proposal-id (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
                        (map-set proposals proposal-id (merge proposal { votes-abstain: (+ (get votes-abstain proposal) u1) }))
                    )
                )
                (ok true)
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

;; Execute a proposal after voting ends
(define-public (execute-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (begin
            ;; Check voting has ended
            (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)

            ;; Check not already executed
            (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

            ;; Check crisis was verified
            (asserts! (get crisis-verified proposal) ERR-CRISIS-NOT-VERIFIED)

            ;; Check quorum reached
            (asserts! (quorum-reached proposal-id) ERR-QUORUM-NOT-REACHED)

            ;; Mark as executed
            (map-set proposals proposal-id (merge proposal { executed: true }))

            ;; Return result (true if passed, false if rejected)
            (ok (> (get votes-for proposal) (get votes-against proposal)))
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Emergency pause (owner only)
(define-public (pause-protocol)
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused true)
        (ok true)
    )
)

;; Unpause protocol (owner only)
(define-public (unpause-protocol)
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused false)
        (ok true)
    )
)

;; Transfer ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get voter's vote on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? voter-records { proposal-id: proposal-id, voter: voter })
)

;; Check if address is registered voter
(define-read-only (is-registered-voter (address principal))
    (is-some (map-get? registered-voters address))
)

;; Get voter info
(define-read-only (get-voter-info (address principal))
    (map-get? registered-voters address)
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total registered voters
(define-read-only (get-total-voters)
    (var-get total-voters)
)

;; Check if voting is currently open
(define-read-only (check-voting-open (proposal-id uint))
    (is-voting-open proposal-id)
)

;; Get voting results
(define-read-only (get-voting-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (some {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            votes-abstain: (get votes-abstain proposal),
            total-votes: (+ (+ (get votes-for proposal) (get votes-against proposal)) (get votes-abstain proposal)),
            passed: (> (get votes-for proposal) (get votes-against proposal)),
            quorum-reached: (quorum-reached proposal-id)
        })
        none
    )
)

;; Get time remaining for voting (in blocks)
(define-read-only (get-time-remaining (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (if (<= stacks-block-height (get end-block proposal))
            (some (- (get end-block proposal) stacks-block-height))
            (some u0)
        )
        none
    )
)

;; Get crisis verification info
(define-read-only (get-crisis-verification (proposal-id uint))
    (map-get? crisis-verifications proposal-id)
)

;; Get oracle address
(define-read-only (get-oracle)
    (var-get oracle-address)
)

;; Get contract owner
(define-read-only (get-owner)
    (var-get contract-owner)
)

;; Check if protocol is paused
(define-read-only (is-protocol-paused)
    (var-get protocol-paused)
)

;; Check if address is authorized creator
(define-read-only (is-creator-authorized (address principal))
    (or (is-eq address (var-get contract-owner)) (default-to false (map-get? authorized-creators address)))
)

;; Get emergency level name
(define-read-only (get-emergency-level-name (level uint))
    (if (is-eq level EMERGENCY-CRITICAL)
        (some "CRITICAL")
        (if (is-eq level EMERGENCY-HIGH)
            (some "HIGH")
            (if (is-eq level EMERGENCY-MEDIUM)
                (some "MEDIUM")
                (if (is-eq level EMERGENCY-LOW)
                    (some "LOW")
                    none
                )
            )
        )
    )
)
