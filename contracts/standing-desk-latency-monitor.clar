;; Standing Desk Latency Monitor Contract
;; Tracks the temporal gap between standing desk usage intentions and actual execution
;; Provides behavioral analytics to improve health outcomes and workspace habits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-state (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-no-active-intention (err u104))
(define-constant err-unauthorized (err u105))

;; Time constants (in blocks, ~10 min per block)
(define-constant blocks-per-hour u6)
(define-constant blocks-per-day u144)
(define-constant max-reasonable-latency u72) ;; 12 hours

;; Data Variables
(define-data-var total-intentions uint u0)
(define-data-var total-executions uint u0)
(define-data-var total-users uint u0)
(define-data-var monitoring-enabled bool true)

;; Data Maps
(define-map user-profiles
  { user: principal }
  {
    registered-at: uint,
    total-intentions: uint,
    total-executions: uint,
    completed-sessions: uint,
    abandoned-intentions: uint,
    average-latency: uint,
    longest-latency: uint,
    shortest-latency: uint,
    active: bool
  }
)

(define-map active-intentions
  { user: principal }
  {
    intention-timestamp: uint,
    intention-block: uint,
    reminder-sent: bool,
    priority: uint
  }
)

(define-map standing-sessions
  { session-id: uint }
  {
    user: principal,
    intention-time: uint,
    execution-time: uint,
    latency-blocks: uint,
    duration-estimate: uint,
    completed: bool,
    notes: (string-ascii 100)
  }
)

(define-map daily-statistics
  { user: principal, day: uint }
  {
    intentions-count: uint,
    executions-count: uint,
    total-latency: uint,
    average-latency: uint
  }
)

(define-map weekly-goals
  { user: principal, week: uint }
  {
    target-sessions: uint,
    actual-sessions: uint,
    goal-met: bool
  }
)

(define-map latency-brackets
  { user: principal }
  {
    immediate: uint,      ;; < 6 blocks (1 hour)
    short: uint,          ;; 6-12 blocks (1-2 hours)
    medium: uint,         ;; 12-36 blocks (2-6 hours)
    long: uint,           ;; 36-72 blocks (6-12 hours)
    abandoned: uint       ;; > 72 blocks
  }
)

;; Private Functions

(define-private (calculate-latency (intention-block uint) (execution-block uint))
  (if (>= execution-block intention-block)
    (- execution-block intention-block)
    u0
  )
)

(define-private (update-latency-brackets (user principal) (latency uint))
  (let
    (
      (brackets (default-to 
        { immediate: u0, short: u0, medium: u0, long: u0, abandoned: u0 }
        (map-get? latency-brackets { user: user })
      ))
    )
    (map-set latency-brackets
      { user: user }
      (if (< latency u6)
        (merge brackets { immediate: (+ (get immediate brackets) u1) })
        (if (< latency u12)
          (merge brackets { short: (+ (get short brackets) u1) })
          (if (< latency u36)
            (merge brackets { medium: (+ (get medium brackets) u1) })
            (if (< latency u72)
              (merge brackets { long: (+ (get long brackets) u1) })
              (merge brackets { abandoned: (+ (get abandoned brackets) u1) })
            )
          )
        )
      )
    )
  )
)

(define-private (get-current-day)
  (/ stacks-block-height blocks-per-day)
)

(define-private (get-current-week)
  (/ stacks-block-height (* blocks-per-day u7))
)

(define-private (update-daily-stats (user principal) (latency uint))
  (let
    (
      (current-day (get-current-day))
      (existing-stats (map-get? daily-statistics { user: user, day: current-day }))
    )
    (match existing-stats
      stats
        (let
          (
            (new-executions (+ (get executions-count stats) u1))
            (new-total-latency (+ (get total-latency stats) latency))
          )
          (map-set daily-statistics
            { user: user, day: current-day }
            {
              intentions-count: (get intentions-count stats),
              executions-count: new-executions,
              total-latency: new-total-latency,
              average-latency: (/ new-total-latency new-executions)
            }
          )
        )
      (map-set daily-statistics
        { user: user, day: current-day }
        {
          intentions-count: u0,
          executions-count: u1,
          total-latency: latency,
          average-latency: latency
        }
      )
    )
  )
)

;; Public Functions

(define-public (register-user)
  (let
    (
      (caller tx-sender)
      (existing (map-get? user-profiles { user: caller }))
    )
    (asserts! (is-none existing) err-already-exists)
    (map-set user-profiles
      { user: caller }
      {
        registered-at: stacks-block-height,
        total-intentions: u0,
        total-executions: u0,
        completed-sessions: u0,
        abandoned-intentions: u0,
        average-latency: u0,
        longest-latency: u0,
        shortest-latency: u0,
        active: true
      }
    )
    (map-set latency-brackets
      { user: caller }
      { immediate: u0, short: u0, medium: u0, long: u0, abandoned: u0 }
    )
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (record-intention)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles { user: caller }) err-not-found))
      (existing-intention (map-get? active-intentions { user: caller }))
      (current-day (get-current-day))
    )
    (asserts! (get active profile) err-unauthorized)
    (asserts! (is-none existing-intention) err-invalid-state)
    (map-set active-intentions
      { user: caller }
      {
        intention-timestamp: stacks-block-height,
        intention-block: stacks-block-height,
        reminder-sent: false,
        priority: u1
      }
    )
    (map-set user-profiles
      { user: caller }
      (merge profile {
        total-intentions: (+ (get total-intentions profile) u1)
      })
    )
    (match (map-get? daily-statistics { user: caller, day: current-day })
      stats (map-set daily-statistics
              { user: caller, day: current-day }
              (merge stats { intentions-count: (+ (get intentions-count stats) u1) }))
      (map-set daily-statistics
        { user: caller, day: current-day }
        { intentions-count: u1, executions-count: u0, total-latency: u0, average-latency: u0 })
    )
    (var-set total-intentions (+ (var-get total-intentions) u1))
    (ok true)
  )
)

(define-public (record-execution)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles { user: caller }) err-not-found))
      (intention (unwrap! (map-get? active-intentions { user: caller }) err-no-active-intention))
      (latency (calculate-latency (get intention-block intention) stacks-block-height))
      (session-id (var-get total-executions))
      (new-total-executions (+ (get total-executions profile) u1))
      (new-avg-latency (/ (+ (* (get average-latency profile) (get total-executions profile)) latency) 
                          new-total-executions))
      (new-longest (if (> latency (get longest-latency profile)) latency (get longest-latency profile)))
      (new-shortest (if (or (is-eq (get shortest-latency profile) u0) 
                           (< latency (get shortest-latency profile))) 
                       latency 
                       (get shortest-latency profile)))
    )
    (asserts! (get active profile) err-unauthorized)
    (map-set standing-sessions
      { session-id: session-id }
      {
        user: caller,
        intention-time: (get intention-block intention),
        execution-time: stacks-block-height,
        latency-blocks: latency,
        duration-estimate: u0,
        completed: true,
        notes: ""
      }
    )
    (map-delete active-intentions { user: caller })
    (map-set user-profiles
      { user: caller }
      (merge profile {
        total-executions: new-total-executions,
        completed-sessions: (+ (get completed-sessions profile) u1),
        average-latency: new-avg-latency,
        longest-latency: new-longest,
        shortest-latency: new-shortest
      })
    )
    (update-latency-brackets caller latency)
    (update-daily-stats caller latency)
    (var-set total-executions (+ (var-get total-executions) u1))
    (ok session-id)
  )
)

(define-public (cancel-intention)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles { user: caller }) err-not-found))
      (intention (unwrap! (map-get? active-intentions { user: caller }) err-no-active-intention))
    )
    (map-delete active-intentions { user: caller })
    (map-set user-profiles
      { user: caller }
      (merge profile {
        abandoned-intentions: (+ (get abandoned-intentions profile) u1)
      })
    )
    (ok true)
  )
)

(define-public (set-weekly-goal (target uint))
  (let
    (
      (caller tx-sender)
      (current-week (get-current-week))
      (profile (unwrap! (map-get? user-profiles { user: caller }) err-not-found))
    )
    (map-set weekly-goals
      { user: caller, week: current-week }
      {
        target-sessions: target,
        actual-sessions: u0,
        goal-met: false
      }
    )
    (ok true)
  )
)

(define-public (toggle-monitoring (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set monitoring-enabled enabled)
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles { user: user }))
)

(define-read-only (get-active-intention (user principal))
  (ok (map-get? active-intentions { user: user }))
)

(define-read-only (get-session-details (session-id uint))
  (ok (map-get? standing-sessions { session-id: session-id }))
)

(define-read-only (get-daily-stats (user principal) (day uint))
  (ok (map-get? daily-statistics { user: user, day: day }))
)

(define-read-only (get-weekly-goal (user principal) (week uint))
  (ok (map-get? weekly-goals { user: user, week: week }))
)

(define-read-only (get-latency-distribution (user principal))
  (ok (map-get? latency-brackets { user: user }))
)

(define-read-only (get-global-stats)
  (ok {
    total-intentions: (var-get total-intentions),
    total-executions: (var-get total-executions),
    total-users: (var-get total-users),
    monitoring-enabled: (var-get monitoring-enabled)
  })
)

(define-read-only (calculate-completion-rate (user principal))
  (match (map-get? user-profiles { user: user })
    profile
      (let
        (
          (intentions (get total-intentions profile))
          (executions (get total-executions profile))
        )
        (ok (if (> intentions u0)
          (/ (* executions u100) intentions)
          u0
        ))
      )
    (ok u0)
  )
)

;; title: standing-desk-latency-monitor
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

