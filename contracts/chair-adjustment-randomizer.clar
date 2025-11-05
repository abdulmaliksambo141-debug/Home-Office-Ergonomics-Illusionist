;; Chair Adjustment Randomizer Contract
;; Manages ergonomic chair configurations with randomized adjustment parameters
;; to foster adaptive resilience and prevent repetitive strain patterns

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Maximum values for ergonomic parameters
(define-constant max-seat-height u250)
(define-constant max-lumbar-depth u100)
(define-constant max-armrest-height u150)
(define-constant max-recline-angle u135)

;; Data Variables
(define-data-var adjustment-counter uint u0)
(define-data-var total-users uint u0)
(define-data-var randomization-enabled bool true)

;; Data Maps
(define-map chair-profiles
  { user: principal }
  {
    seat-height: uint,
    lumbar-depth: uint,
    armrest-height: uint,
    recline-angle: uint,
    last-adjustment: uint,
    adjustment-count: uint,
    active: bool
  }
)

(define-map adjustment-history
  { adjustment-id: uint }
  {
    user: principal,
    timestamp: uint,
    seat-height: uint,
    lumbar-depth: uint,
    armrest-height: uint,
    recline-angle: uint,
    randomization-applied: bool
  }
)

(define-map user-preferences
  { user: principal }
  {
    min-seat-height: uint,
    max-seat-height: uint,
    preferred-lumbar: uint,
    auto-randomize: bool,
    notification-enabled: bool
  }
)

(define-map daily-adjustments
  { user: principal, day: uint }
  { count: uint }
)

;; Private Functions

(define-private (apply-randomization (base-value uint) (max-value uint))
  (let
    (
      (random-factor (mod (+ base-value stacks-block-height) u20))
      (adjustment (/ (* base-value random-factor) u100))
      (new-value (+ base-value adjustment))
    )
    (if (<= new-value max-value)
      new-value
      max-value
    )
  )
)

(define-private (validate-parameters (height uint) (lumbar uint) (armrest uint) (recline uint))
  (and
    (<= height max-seat-height)
    (<= lumbar max-lumbar-depth)
    (<= armrest max-armrest-height)
    (<= recline max-recline-angle)
    (> height u0)
    (> lumbar u0)
    (> armrest u0)
    (> recline u0)
  )
)

(define-private (increment-adjustment-counter)
  (let
    (
      (current-count (var-get adjustment-counter))
    )
    (var-set adjustment-counter (+ current-count u1))
    current-count
  )
)

(define-private (get-current-day)
  (/ stacks-block-height u144)
)

;; Public Functions

(define-public (register-chair (height uint) (lumbar uint) (armrest uint))
  (let
    (
      (caller tx-sender)
      (existing-profile (map-get? chair-profiles { user: caller }))
      (recline-default u110)
    )
    (asserts! (is-none existing-profile) err-already-exists)
    (asserts! (validate-parameters height lumbar armrest recline-default) err-invalid-input)
    (map-set chair-profiles
      { user: caller }
      {
        seat-height: height,
        lumbar-depth: lumbar,
        armrest-height: armrest,
        recline-angle: recline-default,
        last-adjustment: stacks-block-height,
        adjustment-count: u0,
        active: true
      }
    )
    (map-set user-preferences
      { user: caller }
      {
        min-seat-height: (- height u10),
        max-seat-height: (+ height u10),
        preferred-lumbar: lumbar,
        auto-randomize: true,
        notification-enabled: true
      }
    )
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (apply-random-adjustment)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? chair-profiles { user: caller }) err-not-found))
      (randomize (var-get randomization-enabled))
      (new-height (if randomize 
                    (apply-randomization (get seat-height profile) max-seat-height)
                    (get seat-height profile)))
      (new-lumbar (if randomize
                    (apply-randomization (get lumbar-depth profile) max-lumbar-depth)
                    (get lumbar-depth profile)))
      (new-armrest (if randomize
                     (apply-randomization (get armrest-height profile) max-armrest-height)
                     (get armrest-height profile)))
      (new-recline (if randomize
                     (apply-randomization (get recline-angle profile) max-recline-angle)
                     (get recline-angle profile)))
      (adjustment-id (increment-adjustment-counter))
      (current-day (get-current-day))
    )
    (asserts! (get active profile) err-unauthorized)
    (map-set chair-profiles
      { user: caller }
      (merge profile {
        seat-height: new-height,
        lumbar-depth: new-lumbar,
        armrest-height: new-armrest,
        recline-angle: new-recline,
        last-adjustment: stacks-block-height,
        adjustment-count: (+ (get adjustment-count profile) u1)
      })
    )
    (map-set adjustment-history
      { adjustment-id: adjustment-id }
      {
        user: caller,
        timestamp: stacks-block-height,
        seat-height: new-height,
        lumbar-depth: new-lumbar,
        armrest-height: new-armrest,
        recline-angle: new-recline,
        randomization-applied: randomize
      }
    )
    (match (map-get? daily-adjustments { user: caller, day: current-day })
      existing (map-set daily-adjustments 
                 { user: caller, day: current-day } 
                 { count: (+ (get count existing) u1) })
      (map-set daily-adjustments 
        { user: caller, day: current-day } 
        { count: u1 })
    )
    (ok adjustment-id)
  )
)

(define-public (set-custom-adjustment (height uint) (lumbar uint) (armrest uint) (recline uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? chair-profiles { user: caller }) err-not-found))
    )
    (asserts! (get active profile) err-unauthorized)
    (asserts! (validate-parameters height lumbar armrest recline) err-invalid-input)
    (map-set chair-profiles
      { user: caller }
      (merge profile {
        seat-height: height,
        lumbar-depth: lumbar,
        armrest-height: armrest,
        recline-angle: recline,
        last-adjustment: stacks-block-height,
        adjustment-count: (+ (get adjustment-count profile) u1)
      })
    )
    (ok true)
  )
)

(define-public (update-preferences (auto-random bool) (notify bool))
  (let
    (
      (caller tx-sender)
      (prefs (unwrap! (map-get? user-preferences { user: caller }) err-not-found))
    )
    (map-set user-preferences
      { user: caller }
      (merge prefs {
        auto-randomize: auto-random,
        notification-enabled: notify
      })
    )
    (ok true)
  )
)

(define-public (deactivate-profile)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? chair-profiles { user: caller }) err-not-found))
    )
    (map-set chair-profiles
      { user: caller }
      (merge profile { active: false })
    )
    (ok true)
  )
)

(define-public (reactivate-profile)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? chair-profiles { user: caller }) err-not-found))
    )
    (map-set chair-profiles
      { user: caller }
      (merge profile { active: true })
    )
    (ok true)
  )
)

(define-public (toggle-randomization (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set randomization-enabled enabled)
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-chair-profile (user principal))
  (ok (map-get? chair-profiles { user: user }))
)

(define-read-only (get-adjustment-details (adjustment-id uint))
  (ok (map-get? adjustment-history { adjustment-id: adjustment-id }))
)

(define-read-only (get-user-preferences (user principal))
  (ok (map-get? user-preferences { user: user }))
)

(define-read-only (get-daily-adjustment-count (user principal) (day uint))
  (ok (map-get? daily-adjustments { user: user, day: day }))
)

(define-read-only (get-total-adjustments)
  (ok (var-get adjustment-counter))
)

(define-read-only (get-total-users)
  (ok (var-get total-users))
)

(define-read-only (is-randomization-enabled)
  (ok (var-get randomization-enabled))
)

(define-read-only (get-contract-stats)
  (ok {
    total-adjustments: (var-get adjustment-counter),
    total-users: (var-get total-users),
    randomization-enabled: (var-get randomization-enabled)
  })
)

;; title: chair-adjustment-randomizer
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

