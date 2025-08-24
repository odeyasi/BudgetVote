
;; title: BudgetVote
;; version: 1.0.0
;; summary: A participatory budgeting voting system for communities
;; description: This contract enables communities to create budget proposals, 
;;              vote on them, and manage the democratic allocation of resources.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_VOTING_CLOSED (err u102))
(define-constant ERR_ALREADY_VOTED (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_PROPOSAL_EXISTS (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var total-budget uint u0)
(define-data-var voting-period uint u144) ;; ~24 hours in blocks

;; data maps
;; Proposal structure: id -> {title, description, amount, votes, creator, status, created-at}
(define-map proposals 
  { proposal-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    votes: uint,
    creator: principal,
    status: (string-ascii 20), ;; "active", "approved", "rejected", "executed"
    created-at: uint
  }
)

;; Track who voted for which proposal
(define-map votes 
  { proposal-id: uint, voter: principal }
  { voted: bool }
)

;; Track user voting power (could be based on community membership, tokens, etc.)
(define-map voting-power 
  { user: principal }
  { power: uint }
)

;; public functions

;; Initialize contract with total budget
(define-public (initialize (budget uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set total-budget budget)
    (ok true)
  )
)

;; Set voting power for a user (only contract owner)
(define-public (set-voting-power (user principal) (power uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set voting-power { user: user } { power: power })
    (ok true)
  )
)

;; Create a new budget proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (amount uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (current-block block-height)
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get total-budget)) ERR_INSUFFICIENT_BALANCE)
    
    ;; Note: In a more complex implementation, you could check for duplicate titles
    ;; For now, we'll allow duplicate titles as they have unique IDs
    
    (map-set proposals 
      { proposal-id: proposal-id }
      {
        title: title,
        description: description,
        amount: amount,
        votes: u0,
        creator: tx-sender,
        status: "active",
        created-at: current-block
      }
    )
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Vote for a proposal
(define-public (vote-for-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (voter-power (default-to u0 (get power (map-get? voting-power { user: tx-sender }))))
      (current-block block-height)
      (proposal-age (- current-block (get created-at proposal)))
    )
    ;; Check if voting is still open
    (asserts! (< proposal-age (var-get voting-period)) ERR_VOTING_CLOSED)
    
    ;; Check if proposal is active
    (asserts! (is-eq (get status proposal) "active") ERR_VOTING_CLOSED)
    
    ;; Check if user already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    
    ;; Set default voting power to 1 if not set
    (let ((final-power (if (> voter-power u0) voter-power u1)))
      ;; Record the vote
      (map-set votes { proposal-id: proposal-id, voter: tx-sender } { voted: true })
      
      ;; Update proposal vote count
      (map-set proposals 
        { proposal-id: proposal-id }
        (merge proposal { votes: (+ (get votes proposal) final-power) })
      )
      (ok final-power)
    )
  )
)

;; Finalize proposal (can be called by anyone, but only works after voting period)
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (current-block block-height)
      (proposal-age (- current-block (get created-at proposal)))
      (required-votes u10) ;; Minimum votes required for approval
    )
    ;; Check if voting period has ended
    (asserts! (>= proposal-age (var-get voting-period)) ERR_VOTING_CLOSED)
    
    ;; Check if proposal is still active
    (asserts! (is-eq (get status proposal) "active") ERR_VOTING_CLOSED)
    
    ;; Determine if proposal is approved
    (let
      (
        (new-status (if (>= (get votes proposal) required-votes) "approved" "rejected"))
      )
      (map-set proposals 
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      )
      (ok new-status)
    )
  )
)

;; Execute approved proposal (transfer funds, mark as executed)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status proposal) "approved") ERR_VOTING_CLOSED)
    
    ;; Update proposal status to executed
    (map-set proposals 
      { proposal-id: proposal-id }
      (merge proposal { status: "executed" })
    )
    
    ;; In a real implementation, you might transfer STX or other tokens here
    ;; (try! (stx-transfer? (get amount proposal) tx-sender (get creator proposal)))
    
    (ok true)
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

;; Get total budget
(define-read-only (get-total-budget)
  (var-get total-budget)
)

;; Get voting period
(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; Check if user has voted for a proposal
(define-read-only (has-voted (proposal-id uint) (user principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: user }))
)

;; Get user's voting power
(define-read-only (get-voting-power (user principal))
  (default-to u1 (get power (map-get? voting-power { user: user })))
)

;; Get proposals by status
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (some (get status proposal))
    none
  )
)

;; Check if proposal is still open for voting
(define-read-only (is-voting-open (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal 
      (let
        (
          (current-block block-height)
          (proposal-age (- current-block (get created-at proposal)))
        )
        (and 
          (is-eq (get status proposal) "active")
          (< proposal-age (var-get voting-period))
        )
      )
    false
  )
)

;; private functions
;;
