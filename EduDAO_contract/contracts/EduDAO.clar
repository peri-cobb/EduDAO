;; title: EduDAO
;; version: 1.0.0
;; summary: Curriculum development protocol with pedagogical consensus
;; description: A decentralized autonomous organization for curriculum development
;; where qualified educators can propose, vote on, and approve educational curricula
;; through a consensus mechanism.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-VOTING-CLOSED (err u105))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u106))
(define-constant ERR-INVALID-QUORUM (err u107))

;; Voting parameters
(define-constant VOTING-PERIOD u1008) ;; ~1 week in blocks (assuming 10 min blocks)
(define-constant QUORUM-PERCENTAGE u50) ;; 50% quorum required

;; data vars
;;
(define-data-var proposal-id-nonce uint u0)
(define-data-var curriculum-id-nonce uint u0)
(define-data-var total-educators uint u0)

;; data maps
;;

;; Educator registry
(define-map educators
    principal
    {
        registered-at: uint,
        specialization: (string-ascii 50),
        is-active: bool
    }
)

;; Curriculum proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        subject-area: (string-ascii 50),
        target-level: (string-ascii 30),
        content-hash: (string-ascii 64), ;; IPFS hash or similar
        votes-for: uint,
        votes-against: uint,
        created-at: uint,
        voting-ends-at: uint,
        is-approved: bool,
        is-executed: bool
    }
)

;; Track votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voted-at: uint}
)

;; Approved curricula
(define-map curricula
    uint
    {
        proposal-id: uint,
        title: (string-utf8 100),
        description: (string-utf8 500),
        subject-area: (string-ascii 50),
        target-level: (string-ascii 30),
        content-hash: (string-ascii 64),
        approved-at: uint,
        proposer: principal
    }
)

;; public functions
;;

;; Register as an educator
(define-public (register-educator (specialization (string-ascii 50)))
    (let
        (
            (caller tx-sender)
        )
        ;; Check if already registered
        (asserts! (is-none (map-get? educators caller)) ERR-ALREADY-REGISTERED)

        ;; Register the educator
        (map-set educators caller {
            registered-at: stacks-block-height,
            specialization: specialization,
            is-active: true
        })

        ;; Increment total educators
        (var-set total-educators (+ (var-get total-educators) u1))

        (ok true)
    )
)

;; Deactivate educator status (self-service or admin)
(define-public (deactivate-educator (educator principal))
    (let
        (
            (caller tx-sender)
            (educator-data (unwrap! (map-get? educators educator) ERR-NOT-REGISTERED))
        )
        ;; Only the educator themselves or contract owner can deactivate
        (asserts! (or (is-eq caller educator) (is-eq caller CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)

        ;; Update educator status
        (map-set educators educator (merge educator-data {is-active: false}))

        ;; Decrement total educators
        (var-set total-educators (- (var-get total-educators) u1))

        (ok true)
    )
)

;; Create a curriculum proposal
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
    (subject-area (string-ascii 50))
    (target-level (string-ascii 30))
    (content-hash (string-ascii 64)))
    (let
        (
            (caller tx-sender)
            (new-proposal-id (var-get proposal-id-nonce))
            (educator-data (unwrap! (map-get? educators caller) ERR-NOT-REGISTERED))
        )
        ;; Verify educator is active
        (asserts! (get is-active educator-data) ERR-NOT-AUTHORIZED)

        ;; Create the proposal
        (map-set proposals new-proposal-id {
            proposer: caller,
            title: title,
            description: description,
            subject-area: subject-area,
            target-level: target-level,
            content-hash: content-hash,
            votes-for: u0,
            votes-against: u0,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height VOTING-PERIOD),
            is-approved: false,
            is-executed: false
        })

        ;; Increment proposal ID
        (var-set proposal-id-nonce (+ new-proposal-id u1))

        (ok new-proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (educator-data (unwrap! (map-get? educators caller) ERR-NOT-REGISTERED))
            (vote-key {proposal-id: proposal-id, voter: caller})
        )
        ;; Verify educator is active
        (asserts! (get is-active educator-data) ERR-NOT-AUTHORIZED)

        ;; Check if voting is still open
        (asserts! (< stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes vote-key {
            vote: vote-for,
            voted-at: stacks-block-height
        })

        ;; Update vote counts
        (map-set proposals proposal-id
            (if vote-for
                (merge proposal {votes-for: (+ (get votes-for proposal) u1)})
                (merge proposal {votes-against: (+ (get votes-against proposal) u1)})
            )
        )

        (ok true)
    )
)

;; Execute proposal (finalize voting and approve if passed)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-eds (var-get total-educators))
            (curriculum-id (var-get curriculum-id-nonce))
        )
        ;; Check voting has ended
        (asserts! (>= stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)

        ;; Check not already executed
        (asserts! (not (get is-executed proposal)) ERR-NOT-AUTHORIZED)

        ;; Check quorum (50% of educators must vote)
        (asserts! (>= (* total-votes u100) (* total-eds QUORUM-PERCENTAGE)) ERR-INVALID-QUORUM)

        ;; Check if proposal passed (more votes for than against)
        (let
            (
                (is-approved (> (get votes-for proposal) (get votes-against proposal)))
            )
            ;; Mark as executed
            (map-set proposals proposal-id (merge proposal {
                is-executed: true,
                is-approved: is-approved
            }))

            ;; If approved, add to curricula
            (if is-approved
                (begin
                    (map-set curricula curriculum-id {
                        proposal-id: proposal-id,
                        title: (get title proposal),
                        description: (get description proposal),
                        subject-area: (get subject-area proposal),
                        target-level: (get target-level proposal),
                        content-hash: (get content-hash proposal),
                        approved-at: stacks-block-height,
                        proposer: (get proposer proposal)
                    })
                    (var-set curriculum-id-nonce (+ curriculum-id u1))
                    (ok {approved: true, curriculum-id: curriculum-id})
                )
                (ok {approved: false, curriculum-id: u0})
            )
        )
    )
)

;; read only functions
;;

;; Get educator info
(define-read-only (get-educator (educator principal))
    (ok (map-get? educators educator))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote for a specific educator on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get curriculum details
(define-read-only (get-curriculum (curriculum-id uint))
    (ok (map-get? curricula curriculum-id))
)

;; Get total number of educators
(define-read-only (get-total-educators)
    (ok (var-get total-educators))
)

;; Get current proposal ID nonce
(define-read-only (get-proposal-count)
    (ok (var-get proposal-id-nonce))
)

;; Get current curriculum count
(define-read-only (get-curriculum-count)
    (ok (var-get curriculum-id-nonce))
)

;; Check if an address is a registered active educator
(define-read-only (is-active-educator (educator principal))
    (match (map-get? educators educator)
        educator-data (ok (get is-active educator-data))
        (ok false)
    )
)

;; Get proposal voting status
(define-read-only (get-voting-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
            voting-ends-at: (get voting-ends-at proposal),
            is-active: (< stacks-block-height (get voting-ends-at proposal)),
            is-executed: (get is-executed proposal),
            is-approved: (get is-approved proposal)
        })
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; private functions
;;
