;; Childcare Subsidy Management - Subsidy Manager
;; Verify family eligibility, manage provider enrollment, process subsidy payments, track attendance, and handle reimbursements

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-not-eligible (err u106))
(define-constant err-capacity-exceeded (err u107))

;; Data Variables
(define-data-var family-nonce uint u0)
(define-data-var provider-nonce uint u0)
(define-data-var child-nonce uint u0)
(define-data-var payment-nonce uint u0)
(define-data-var attendance-nonce uint u0)
(define-data-var subsidy-rate-per-day uint u50)
(define-data-var total-families-served uint u0)
(define-data-var total-payments-processed uint u0)
(define-data-var total-subsidy-amount uint u0)

;; Data Maps
(define-map families
  { family-id: uint }
  {
    principal: principal,
    family-name: (string-utf8 200),
    address: (string-utf8 300),
    contact: (string-utf8 100),
    annual-income: uint,
    family-size: uint,
    eligible: bool,
    subsidy-percentage: uint,
    total-children: uint,
    registered-at: uint,
    last-verified: uint
  }
)

(define-map providers
  { provider-id: uint }
  {
    principal: principal,
    provider-name: (string-utf8 200),
    facility-type: (string-ascii 50),
    address: (string-utf8 300),
    contact: (string-utf8 100),
    license-number: (string-ascii 100),
    capacity: uint,
    current-enrollment: uint,
    verified: bool,
    quality-rating: uint,
    total-payments-received: uint,
    registered-at: uint
  }
)

(define-map children
  { child-id: uint }
  {
    family-id: uint,
    provider-id: (optional uint),
    child-name: (string-utf8 200),
    age: uint,
    special-needs: bool,
    enrolled-at: uint,
    status: (string-ascii 20)
  }
)

(define-map attendance-records
  { attendance-id: uint }
  {
    child-id: uint,
    provider-id: uint,
    date: uint,
    present: bool,
    hours: uint,
    submitted-by: principal,
    submitted-at: uint,
    verified: bool
  }
)

(define-map payments
  { payment-id: uint }
  {
    payment-type: (string-ascii 20),
    recipient-id: uint,
    recipient-type: (string-ascii 20),
    amount: uint,
    period-start: uint,
    period-end: uint,
    status: (string-ascii 20),
    processed-at: (optional uint),
    processed-by: (optional principal)
  }
)

(define-map family-principals
  { principal: principal }
  { family-id: uint }
)

(define-map provider-principals
  { principal: principal }
  { provider-id: uint }
)

(define-map child-attendance-summary
  { child-id: uint, month: uint }
  {
    days-attended: uint,
    total-hours: uint,
    last-updated: uint
  }
)

(define-map provider-payment-summary
  { provider-id: uint, month: uint }
  {
    total-amount: uint,
    children-served: uint,
    payments-count: uint
  }
)

(define-map family-subsidy-summary
  { family-id: uint, month: uint }
  {
    total-subsidy: uint,
    reimbursements-claimed: uint,
    payments-received: uint
  }
)

;; Read-only functions
(define-read-only (get-family (family-id uint))
  (map-get? families { family-id: family-id })
)

(define-read-only (get-provider (provider-id uint))
  (map-get? providers { provider-id: provider-id })
)

(define-read-only (get-child (child-id uint))
  (map-get? children { child-id: child-id })
)

(define-read-only (get-payment (payment-id uint))
  (map-get? payments { payment-id: payment-id })
)

(define-read-only (get-attendance (attendance-id uint))
  (map-get? attendance-records { attendance-id: attendance-id })
)

(define-read-only (get-family-by-principal (principal-addr principal))
  (map-get? family-principals { principal: principal-addr })
)

(define-read-only (get-provider-by-principal (principal-addr principal))
  (map-get? provider-principals { principal: principal-addr })
)

(define-read-only (get-child-attendance-summary-data (child-id uint) (month uint))
  (map-get? child-attendance-summary { child-id: child-id, month: month })
)

(define-read-only (get-program-metrics)
  (ok {
    total-families: (var-get total-families-served),
    total-payments: (var-get total-payments-processed),
    total-subsidy: (var-get total-subsidy-amount),
    subsidy-rate: (var-get subsidy-rate-per-day),
    registered-families: (var-get family-nonce),
    registered-providers: (var-get provider-nonce),
    enrolled-children: (var-get child-nonce)
  })
)

(define-read-only (get-family-stats (family-id uint))
  (let
    ((family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found)))
    (ok {
      eligible: (get eligible family-data),
      subsidy-percentage: (get subsidy-percentage family-data),
      total-children: (get total-children family-data),
      annual-income: (get annual-income family-data),
      last-verified: (get last-verified family-data)
    })
  )
)

(define-read-only (get-provider-stats (provider-id uint))
  (let
    ((provider-data (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found)))
    (ok {
      verified: (get verified provider-data),
      capacity: (get capacity provider-data),
      current-enrollment: (get current-enrollment provider-data),
      available-slots: (- (get capacity provider-data) (get current-enrollment provider-data)),
      quality-rating: (get quality-rating provider-data),
      total-payments-received: (get total-payments-received provider-data)
    })
  )
)

(define-read-only (calculate-subsidy-amount (family-id uint) (days-attended uint))
  (let
    (
      (family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found))
      (base-amount (* (var-get subsidy-rate-per-day) days-attended))
      (subsidy-percentage (get subsidy-percentage family-data))
    )
    (ok (/ (* base-amount subsidy-percentage) u100))
  )
)

;; Administrative functions
(define-public (verify-family-eligibility (family-id uint) (subsidy-percentage uint))
  (let
    ((family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= subsidy-percentage u100) err-invalid-input)
    (ok (map-set families
      { family-id: family-id }
      (merge family-data {
        eligible: true,
        subsidy-percentage: subsidy-percentage,
        last-verified: block-height
      })
    ))
  )
)

(define-public (verify-provider (provider-id uint) (quality-rating uint))
  (let
    ((provider-data (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= quality-rating u5) err-invalid-input)
    (ok (map-set providers
      { provider-id: provider-id }
      (merge provider-data {
        verified: true,
        quality-rating: quality-rating
      })
    ))
  )
)

(define-public (update-subsidy-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (> new-rate u0) err-invalid-input)
    (ok (var-set subsidy-rate-per-day new-rate))
  )
)

;; Family Management Functions
(define-public (register-family
  (family-name (string-utf8 200))
  (address (string-utf8 300))
  (contact (string-utf8 100))
  (annual-income uint)
  (family-size uint)
)
  (let
    ((family-id (var-get family-nonce)))
    (asserts! (is-none (map-get? family-principals { principal: tx-sender })) err-already-exists)
    (asserts! (> family-size u0) err-invalid-input)
    (map-set families
      { family-id: family-id }
      {
        principal: tx-sender,
        family-name: family-name,
        address: address,
        contact: contact,
        annual-income: annual-income,
        family-size: family-size,
        eligible: false,
        subsidy-percentage: u0,
        total-children: u0,
        registered-at: block-height,
        last-verified: u0
      }
    )
    (map-set family-principals
      { principal: tx-sender }
      { family-id: family-id }
    )
    (var-set family-nonce (+ family-id u1))
    (var-set total-families-served (+ (var-get total-families-served) u1))
    (ok family-id)
  )
)

(define-public (update-family-income (new-income uint))
  (let
    (
      (family-lookup (unwrap! (map-get? family-principals { principal: tx-sender }) err-not-found))
      (family-id (get family-id family-lookup))
      (family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found))
    )
    (ok (map-set families
      { family-id: family-id }
      (merge family-data {
        annual-income: new-income,
        eligible: false,
        last-verified: u0
      })
    ))
  )
)

(define-public (add-child
  (child-name (string-utf8 200))
  (age uint)
  (special-needs bool)
)
  (let
    (
      (family-lookup (unwrap! (map-get? family-principals { principal: tx-sender }) err-not-found))
      (family-id (get family-id family-lookup))
      (family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found))
      (child-id (var-get child-nonce))
    )
    (asserts! (get eligible family-data) err-not-eligible)
    (map-set children
      { child-id: child-id }
      {
        family-id: family-id,
        provider-id: none,
        child-name: child-name,
        age: age,
        special-needs: special-needs,
        enrolled-at: block-height,
        status: "registered"
      }
    )
    (map-set families
      { family-id: family-id }
      (merge family-data { total-children: (+ (get total-children family-data) u1) })
    )
    (var-set child-nonce (+ child-id u1))
    (ok child-id)
  )
)

;; Provider Management Functions
(define-public (register-provider
  (provider-name (string-utf8 200))
  (facility-type (string-ascii 50))
  (address (string-utf8 300))
  (contact (string-utf8 100))
  (license-number (string-ascii 100))
  (capacity uint)
)
  (let
    ((provider-id (var-get provider-nonce)))
    (asserts! (is-none (map-get? provider-principals { principal: tx-sender })) err-already-exists)
    (asserts! (> capacity u0) err-invalid-input)
    (map-set providers
      { provider-id: provider-id }
      {
        principal: tx-sender,
        provider-name: provider-name,
        facility-type: facility-type,
        address: address,
        contact: contact,
        license-number: license-number,
        capacity: capacity,
        current-enrollment: u0,
        verified: false,
        quality-rating: u0,
        total-payments-received: u0,
        registered-at: block-height
      }
    )
    (map-set provider-principals
      { principal: tx-sender }
      { provider-id: provider-id }
    )
    (var-set provider-nonce (+ provider-id u1))
    (ok provider-id)
  )
)

(define-public (update-capacity (new-capacity uint))
  (let
    (
      (provider-lookup (unwrap! (map-get? provider-principals { principal: tx-sender }) err-not-found))
      (provider-id (get provider-id provider-lookup))
      (provider-data (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
    )
    (asserts! (>= new-capacity (get current-enrollment provider-data)) err-invalid-input)
    (ok (map-set providers
      { provider-id: provider-id }
      (merge provider-data { capacity: new-capacity })
    ))
  )
)

(define-public (enroll-child (child-id uint))
  (let
    (
      (provider-lookup (unwrap! (map-get? provider-principals { principal: tx-sender }) err-not-found))
      (provider-id (get provider-id provider-lookup))
      (provider-data (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
      (child-data (unwrap! (map-get? children { child-id: child-id }) err-not-found))
    )
    (asserts! (get verified provider-data) err-unauthorized)
    (asserts! (< (get current-enrollment provider-data) (get capacity provider-data)) err-capacity-exceeded)
    (asserts! (is-eq (get status child-data) "registered") err-invalid-input)
    
    (map-set children
      { child-id: child-id }
      (merge child-data {
        provider-id: (some provider-id),
        status: "enrolled"
      })
    )
    
    (ok (map-set providers
      { provider-id: provider-id }
      (merge provider-data { current-enrollment: (+ (get current-enrollment provider-data) u1) })
    ))
  )
)

;; Attendance Functions
(define-public (submit-attendance
  (child-id uint)
  (date uint)
  (present bool)
  (hours uint)
)
  (let
    (
      (provider-lookup (unwrap! (map-get? provider-principals { principal: tx-sender }) err-not-found))
      (provider-id (get provider-id provider-lookup))
      (child-data (unwrap! (map-get? children { child-id: child-id }) err-not-found))
      (attendance-id (var-get attendance-nonce))
    )
    (asserts! (is-eq (some provider-id) (get provider-id child-data)) err-unauthorized)
    (asserts! (<= hours u24) err-invalid-input)
    
    (map-set attendance-records
      { attendance-id: attendance-id }
      {
        child-id: child-id,
        provider-id: provider-id,
        date: date,
        present: present,
        hours: hours,
        submitted-by: tx-sender,
        submitted-at: block-height,
        verified: false
      }
    )
    
    (var-set attendance-nonce (+ attendance-id u1))
    (ok attendance-id)
  )
)

(define-public (verify-attendance (attendance-id uint))
  (let
    ((attendance-data (unwrap! (map-get? attendance-records { attendance-id: attendance-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (ok (map-set attendance-records
      { attendance-id: attendance-id }
      (merge attendance-data { verified: true })
    ))
  )
)

;; Payment Functions
(define-public (process-payment
  (recipient-id uint)
  (recipient-type (string-ascii 20))
  (amount uint)
  (period-start uint)
  (period-end uint)
)
  (let
    ((payment-id (var-get payment-nonce)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (> amount u0) err-invalid-input)
    
    (map-set payments
      { payment-id: payment-id }
      {
        payment-type: "subsidy",
        recipient-id: recipient-id,
        recipient-type: recipient-type,
        amount: amount,
        period-start: period-start,
        period-end: period-end,
        status: "processed",
        processed-at: (some block-height),
        processed-by: (some tx-sender)
      }
    )
    
    (if (is-eq recipient-type "provider")
      (let
        ((provider-data (unwrap! (map-get? providers { provider-id: recipient-id }) err-not-found)))
        (map-set providers
          { provider-id: recipient-id }
          (merge provider-data { total-payments-received: (+ (get total-payments-received provider-data) amount) })
        )
      )
      true
    )
    
    (var-set payment-nonce (+ payment-id u1))
    (var-set total-payments-processed (+ (var-get total-payments-processed) u1))
    (var-set total-subsidy-amount (+ (var-get total-subsidy-amount) amount))
    (ok payment-id)
  )
)

(define-public (request-payment (period-start uint) (period-end uint))
  (let
    (
      (provider-lookup (unwrap! (map-get? provider-principals { principal: tx-sender }) err-not-found))
      (provider-id (get provider-id provider-lookup))
      (provider-data (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
      (payment-id (var-get payment-nonce))
    )
    (asserts! (get verified provider-data) err-unauthorized)
    
    (map-set payments
      { payment-id: payment-id }
      {
        payment-type: "request",
        recipient-id: provider-id,
        recipient-type: "provider",
        amount: u0,
        period-start: period-start,
        period-end: period-end,
        status: "pending",
        processed-at: none,
        processed-by: none
      }
    )
    
    (var-set payment-nonce (+ payment-id u1))
    (ok payment-id)
  )
)

