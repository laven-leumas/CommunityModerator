
;; title: CommunityModerator
;; version: 1.0.0
;; summary: Address reputation system for community moderation effectiveness scoring
;; description: A smart contract that tracks and manages reputation scores for community moderators
;;              based on their moderation actions and community feedback

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-UNAUTHORIZED (err u104))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u105))

(define-constant MIN-REPUTATION-SCORE u0)
(define-constant MAX-REPUTATION-SCORE u1000)
(define-constant INITIAL-REPUTATION-SCORE u100)
(define-constant MIN-MODERATOR-THRESHOLD u50)

;; data vars
(define-data-var contract-enabled bool true)
(define-data-var total-moderators uint u0)

;; data maps
;; Map to store moderator reputation data
(define-map moderator-reputation
  { moderator: principal }
  {
    reputation-score: uint,
    total-actions: uint,
    successful-actions: uint,
    failed-actions: uint,
    last-action-block: uint,
    is-active: bool,
    registration-block: uint
  }
)

;; Map to store moderation actions
(define-map moderation-actions
  { action-id: uint }
  {
    moderator: principal,
    target: principal,
    action-type: (string-ascii 20),
    block-height: uint,
    community-rating: (optional uint),
    is-upheld: (optional bool)
  }
)

;; Map to track action counter
(define-data-var next-action-id uint u1)

;; Map to store community feedback on moderation actions
(define-map community-feedback
  { action-id: uint, reviewer: principal }
  {
    rating: uint,
    block-height: uint
  }
)

;; public functions

;; Register as a moderator
(define-public (register-moderator)
  (let
    (
      (moderator tx-sender)
      (existing-moderator (map-get? moderator-reputation { moderator: moderator }))
    )
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (is-none existing-moderator) ERR-ALREADY-EXISTS)

    (map-set moderator-reputation
      { moderator: moderator }
      {
        reputation-score: INITIAL-REPUTATION-SCORE,
        total-actions: u0,
        successful-actions: u0,
        failed-actions: u0,
        last-action-block: block-height,
        is-active: true,
        registration-block: block-height
      }
    )

    (var-set total-moderators (+ (var-get total-moderators) u1))
    (ok true)
  )
)

;; Record a moderation action
(define-public (record-moderation-action (target principal) (action-type (string-ascii 20)))
  (let
    (
      (moderator tx-sender)
      (action-id (var-get next-action-id))
      (moderator-data (unwrap! (map-get? moderator-reputation { moderator: moderator }) ERR-NOT-FOUND))
    )
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (get is-active moderator-data) ERR-UNAUTHORIZED)
    (asserts! (>= (get reputation-score moderator-data) MIN-MODERATOR-THRESHOLD) ERR-INSUFFICIENT-REPUTATION)

    ;; Record the action
    (map-set moderation-actions
      { action-id: action-id }
      {
        moderator: moderator,
        target: target,
        action-type: action-type,
        block-height: block-height,
        community-rating: none,
        is-upheld: none
      }
    )

    ;; Update moderator stats
    (map-set moderator-reputation
      { moderator: moderator }
      (merge moderator-data {
        total-actions: (+ (get total-actions moderator-data) u1),
        last-action-block: block-height
      })
    )

    (var-set next-action-id (+ action-id u1))
    (ok action-id)
  )
)

;; Submit community feedback on a moderation action
(define-public (submit-feedback (action-id uint) (rating uint))
  (let
    (
      (reviewer tx-sender)
      (action-data (unwrap! (map-get? moderation-actions { action-id: action-id }) ERR-NOT-FOUND))
      (existing-feedback (map-get? community-feedback { action-id: action-id, reviewer: reviewer }))
    )
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-SCORE)
    (asserts! (is-none existing-feedback) ERR-ALREADY-EXISTS)
    (asserts! (not (is-eq reviewer (get moderator action-data))) ERR-UNAUTHORIZED)

    (map-set community-feedback
      { action-id: action-id, reviewer: reviewer }
      {
        rating: rating,
        block-height: block-height
      }
    )

    (ok true)
  )
)

;; Update moderator reputation based on action outcome
(define-public (update-reputation (action-id uint) (is-upheld bool))
  (let
    (
      (action-data (unwrap! (map-get? moderation-actions { action-id: action-id }) ERR-NOT-FOUND))
      (moderator (get moderator action-data))
      (moderator-data (unwrap! (map-get? moderator-reputation { moderator: moderator }) ERR-NOT-FOUND))
      (current-reputation (get reputation-score moderator-data))
      (reputation-change (if is-upheld u10 u15))
      (new-reputation (if is-upheld
                        (if (> (+ current-reputation reputation-change) MAX-REPUTATION-SCORE)
                            MAX-REPUTATION-SCORE
                            (+ current-reputation reputation-change))
                        (if (< current-reputation reputation-change)
                            MIN-REPUTATION-SCORE
                            (- current-reputation reputation-change))))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (is-none (get is-upheld action-data)) ERR-ALREADY-EXISTS)

    ;; Update action with outcome
    (map-set moderation-actions
      { action-id: action-id }
      (merge action-data { is-upheld: (some is-upheld) })
    )

    ;; Update moderator reputation
    (map-set moderator-reputation
      { moderator: moderator }
      (merge moderator-data {
        reputation-score: new-reputation,
        successful-actions: (if is-upheld (+ (get successful-actions moderator-data) u1) (get successful-actions moderator-data)),
        failed-actions: (if is-upheld (get failed-actions moderator-data) (+ (get failed-actions moderator-data) u1))
      })
    )

    (ok new-reputation)
  )
)

;; Admin function to toggle contract state
(define-public (toggle-contract (enabled bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (var-set contract-enabled enabled)
    (ok enabled)
  )
)

;; Admin function to update moderator status
(define-public (set-moderator-status (moderator principal) (is-active bool))
  (let
    (
      (moderator-data (unwrap! (map-get? moderator-reputation { moderator: moderator }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)

    (map-set moderator-reputation
      { moderator: moderator }
      (merge moderator-data { is-active: is-active })
    )

    (ok true)
  )
)

;; read only functions

;; Get moderator reputation data
(define-read-only (get-moderator-reputation (moderator principal))
  (map-get? moderator-reputation { moderator: moderator })
)

;; Get moderation action details
(define-read-only (get-moderation-action (action-id uint))
  (map-get? moderation-actions { action-id: action-id })
)

;; Get community feedback for an action
(define-read-only (get-community-feedback (action-id uint) (reviewer principal))
  (map-get? community-feedback { action-id: action-id, reviewer: reviewer })
)

;; Check if address is an active moderator
(define-read-only (is-active-moderator (moderator principal))
  (match (map-get? moderator-reputation { moderator: moderator })
    moderator-data (and
      (get is-active moderator-data)
      (>= (get reputation-score moderator-data) MIN-MODERATOR-THRESHOLD))
    false
  )
)

;; Get moderator success rate
(define-read-only (get-moderator-success-rate (moderator principal))
  (match (map-get? moderator-reputation { moderator: moderator })
    moderator-data
    (let
      (
        (total (get total-actions moderator-data))
        (successful (get successful-actions moderator-data))
      )
      (if (> total u0)
        (some (/ (* successful u100) total))
        (some u0)
      )
    )
    none
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-moderators: (var-get total-moderators),
    contract-enabled: (var-get contract-enabled),
    next-action-id: (var-get next-action-id)
  }
)

;; Check if contract is enabled
(define-read-only (is-contract-enabled)
  (var-get contract-enabled)
)

;; private functions

;; Calculate reputation score based on various factors
(define-private (calculate-reputation-adjustment (current-score uint) (action-success bool) (community-rating uint))
  (let
    (
      (base-adjustment (if action-success u5 u10))
      (community-bonus (if (and action-success (>= community-rating u4)) u5 u0))
      (community-penalty (if (and (not action-success) (<= community-rating u2)) u5 u0))
    )
    (if action-success
      (+ base-adjustment community-bonus)
      (+ base-adjustment community-penalty))
  )
)
