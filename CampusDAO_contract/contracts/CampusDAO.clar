;; title: CampusDAO
;; version: 1.0.0
;; summary: Academic governance layer for institutional decision consensus
;; description: A decentralized governance system for academic institutions
;; allowing members to create proposals, vote, and execute decisions based on consensus

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-ended (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-proposal-not-passed (err u107))
(define-constant err-already-executed (err u108))
(define-constant err-insufficient-votes (err u109))

;; Voting period in blocks (approximately 1 week assuming 10 min blocks)
(define-constant voting-period u1008)

;; Quorum percentage (40%)
(define-constant quorum-percentage u40)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var member-count uint u0)

;; data maps
;; Track DAO members and their voting power
(define-map members principal
  {
    voting-power: uint,
    joined-at: uint,
    is-active: bool
  }
)

;; Track proposals
(define-map proposals uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    passed: bool
  }
)

;; Track who voted on which proposal
(define-map votes {proposal-id: uint, voter: principal}
  {
    vote-for: bool,
    voting-power: uint
  }
)

;; private functions

(define-private (is-member (account principal))
  (match (map-get? members account)
    member (get is-active member)
    false
  )
)

(define-private (get-voting-power (account principal))
  (default-to u0
    (get voting-power (map-get? members account))
  )
)

(define-private (calculate-total-voting-power)
  (var-get member-count)
)

(define-private (has-quorum (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (let
        (
          (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
          (total-power (calculate-total-voting-power))
          (required-votes (/ (* total-power quorum-percentage) u100))
        )
        (>= total-votes required-votes)
      )
    false
  )
)

;; public functions

;; Add a new member to the DAO (only owner can add initially)
(define-public (add-member (new-member principal) (voting-power uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-member new-member)) err-already-member)
    (map-set members new-member
      {
        voting-power: voting-power,
        joined-at: stacks-block-height,
        is-active: true
      }
    )
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

;; Remove or deactivate a member
(define-public (deactivate-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-member member) err-not-member)
    (match (map-get? members member)
      current-data
        (begin
          (map-set members member (merge current-data {is-active: false}))
          (var-set member-count (- (var-get member-count) u1))
          (ok true)
        )
      err-not-member
    )
  )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
    )
    (asserts! (is-member tx-sender) err-not-member)
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        created-at: stacks-block-height,
        voting-ends-at: (+ stacks-block-height voting-period),
        votes-for: u0,
        votes-against: u0,
        executed: false,
        passed: false
      }
    )
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (voter-power (get-voting-power tx-sender))
    )
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (> voter-power u0) err-insufficient-votes)

    (match (map-get? proposals proposal-id)
      proposal
        (begin
          (asserts! (<= stacks-block-height (get voting-ends-at proposal)) err-voting-ended)
          (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

          ;; Record the vote
          (map-set votes {proposal-id: proposal-id, voter: tx-sender}
            {
              vote-for: vote-for,
              voting-power: voter-power
            }
          )

          ;; Update proposal vote counts
          (if vote-for
            (map-set proposals proposal-id
              (merge proposal {votes-for: (+ (get votes-for proposal) voter-power)})
            )
            (map-set proposals proposal-id
              (merge proposal {votes-against: (+ (get votes-against proposal) voter-power)})
            )
          )
          (ok true)
        )
      err-proposal-not-found
    )
  )
)

;; Execute a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (begin
        (asserts! (> stacks-block-height (get voting-ends-at proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (has-quorum proposal-id) err-insufficient-votes)

        (let
          (
            (passed (> (get votes-for proposal) (get votes-against proposal)))
          )
          (map-set proposals proposal-id
            (merge proposal {executed: true, passed: passed})
          )
          (ok passed)
        )
      )
    err-proposal-not-found
  )
)

;; read only functions

;; Get member information
(define-read-only (get-member (account principal))
  (ok (map-get? members account))
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

;; Get total number of active members
(define-read-only (get-member-count)
  (ok (var-get member-count))
)

;; Check if voting is still active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok (<= stacks-block-height (get voting-ends-at proposal)))
    err-proposal-not-found
  )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok {
        is-active: (<= stacks-block-height (get voting-ends-at proposal)),
        has-quorum: (has-quorum proposal-id),
        is-passing: (> (get votes-for proposal) (get votes-against proposal)),
        executed: (get executed proposal),
        passed: (get passed proposal)
      })
    err-proposal-not-found
  )
)
