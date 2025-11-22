;; title: PlayDAO
;; version: 1.0.0
;; summary: Player-driven game modification and event governance platform
;; description: Enables community voting on gameplay changes and event prioritization through participation mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-closed (err u103))
(define-constant err-insufficient-participation (err u104))
(define-constant err-invalid-proposal (err u105))
(define-constant err-unauthorized (err u106))

;; Proposal types
(define-constant proposal-type-gameplay u1)
(define-constant proposal-type-event u2)
(define-constant proposal-type-modification u3)

;; Proposal status
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-expired u4)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var min-participation-score uint u10) ;; Minimum score to vote
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming ~10 min blocks)

;; data maps

;; Track player participation scores
(define-map player-participation
  principal
  {
    score: uint,
    last-activity: uint
  }
)

;; Proposal details
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: uint,
    created-at: uint,
    ends-at: uint,
    status: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-for: bool,
    voting-power: uint,
    voted-at: uint
  }
)

;; Track event priority scores
(define-map event-priorities
  uint ;; proposal-id for event proposals
  uint ;; priority score
)

;; public functions

;; Initialize or update player participation
(define-public (record-participation (player principal) (score-increase uint))
  (let
    (
      (current-data (default-to
        { score: u0, last-activity: u0 }
        (map-get? player-participation player)
      ))
    )
    (ok (map-set player-participation
      player
      {
        score: (+ (get score current-data) score-increase),
        last-activity: stacks-block-height
      }
    ))
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type uint)
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (participation (get-participation-score tx-sender))
    )
    ;; Check if proposer has minimum participation
    (asserts! (>= participation (var-get min-participation-score)) err-insufficient-participation)
    ;; Validate proposal type
    (asserts! (or
      (is-eq proposal-type proposal-type-gameplay)
      (is-eq proposal-type proposal-type-event)
      (is-eq proposal-type proposal-type-modification)
    ) err-invalid-proposal)

    ;; Create the proposal
    (map-set proposals
      proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        created-at: stacks-block-height,
        ends-at: (+ stacks-block-height (var-get voting-period)),
        status: status-active,
        votes-for: u0,
        votes-against: u0,
        executed: false
      }
    )

    ;; Initialize event priority if it's an event proposal
    (if (is-eq proposal-type proposal-type-event)
      (map-set event-priorities proposal-id u0)
      true
    )

    ;; Update counter
    (var-set proposal-counter proposal-id)

    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (voter-participation (get-participation-score tx-sender))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    ;; Check voter has minimum participation
    (asserts! (>= voter-participation (var-get min-participation-score)) err-insufficient-participation)
    ;; Check hasn't already voted
    (asserts! (is-none existing-vote) err-already-voted)
    ;; Check proposal is still active
    (asserts! (is-eq (get status proposal) status-active) err-proposal-closed)
    ;; Check voting period hasn't ended
    (asserts! (<= stacks-block-height (get ends-at proposal)) err-proposal-closed)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        vote-for: vote-for,
        voting-power: voter-participation,
        voted-at: stacks-block-height
      }
    )

    ;; Update proposal vote counts
    (map-set proposals
      proposal-id
      (merge proposal {
        votes-for: (if vote-for
          (+ (get votes-for proposal) voter-participation)
          (get votes-for proposal)
        ),
        votes-against: (if vote-for
          (get votes-against proposal)
          (+ (get votes-against proposal) voter-participation)
        )
      })
    )

    ;; Update event priority if it's an event proposal
    (if (is-eq (get proposal-type proposal) proposal-type-event)
      (update-event-priority proposal-id vote-for voter-participation)
      (ok true)
    )
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    ;; Check voting period has ended
    (asserts! (> stacks-block-height (get ends-at proposal)) err-proposal-closed)
    ;; Check proposal is still active
    (asserts! (is-eq (get status proposal) status-active) err-proposal-closed)

    ;; Determine outcome
    (let
      (
        (new-status (if (> (get votes-for proposal) (get votes-against proposal))
          status-passed
          status-rejected
        ))
      )
      (ok (map-set proposals
        proposal-id
        (merge proposal { status: new-status })
      ))
    )
  )
)

;; Admin: Update minimum participation requirement
(define-public (set-min-participation (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set min-participation-score new-min))
  )
)

;; Admin: Update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set voting-period new-period))
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get player participation score
(define-read-only (get-participation-score (player principal))
  (default-to u0
    (get score (map-get? player-participation player))
  )
)

;; Get player participation data
(define-read-only (get-participation-data (player principal))
  (map-get? player-participation player)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get event priority
(define-read-only (get-event-priority (proposal-id uint))
  (map-get? event-priorities proposal-id)
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

;; Get minimum participation requirement
(define-read-only (get-min-participation)
  (var-get min-participation-score)
)

;; Get voting period
(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
      (is-eq (get status proposal) status-active)
      (<= stacks-block-height (get ends-at proposal))
    )
    false
  )
)

;; private functions

;; Update event priority score
(define-private (update-event-priority (proposal-id uint) (vote-for bool) (voting-power uint))
  (let
    (
      (current-priority (default-to u0 (map-get? event-priorities proposal-id)))
    )
    (ok (map-set event-priorities
      proposal-id
      (if vote-for
        (+ current-priority voting-power)
        current-priority
      )
    ))
  )
)
