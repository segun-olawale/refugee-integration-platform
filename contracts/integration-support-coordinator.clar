;; Integration Support Coordinator
;; Refugee integration platform managing mentorship, services, and progress tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-match-not-found (err u105))

;; Integration status
(define-constant status-new-arrival u1)
(define-constant status-in-progress u2)
(define-constant status-integrated u3)
(define-constant status-independent u4)

;; Language proficiency levels
(define-constant lang-beginner u1)
(define-constant lang-intermediate u2)
(define-constant lang-advanced u3)
(define-constant lang-fluent u4)

;; Employment status
(define-constant emp-seeking u1)
(define-constant emp-training u2)
(define-constant emp-employed u3)
(define-constant emp-self-employed u4)

;; Data Variables
(define-data-var refugee-id-nonce uint u0)
(define-data-var mentor-id-nonce uint u0)
(define-data-var service-id-nonce uint u0)
(define-data-var program-id-nonce uint u0)
(define-data-var job-id-nonce uint u0)
(define-data-var total-refugees uint u0)
(define-data-var total-mentors uint u0)
(define-data-var total-matches uint u0)

;; Data Maps

;; Refugee profiles
(define-map refugees
  { refugee: principal }
  {
    refugee-id: uint,
    registered-at: uint,
    country-of-origin: (string-ascii 50),
    native-language: (string-ascii 50),
    integration-status: uint,
    mentor-assigned: bool,
    language-level: uint,
    employment-status: uint,
    has-housing: bool,
    family-size: uint
  }
)

;; Mentor profiles
(define-map mentors
  { mentor: principal }
  {
    mentor-id: uint,
    registered-at: uint,
    languages-spoken: (string-ascii 200),
    cultural-background: (string-ascii 100),
    max-mentees: uint,
    current-mentees: uint,
    total-matches: uint,
    is-verified: bool,
    specialization: (string-ascii 100)
  }
)

;; Mentor-Refugee matches
(define-map mentorship-matches
  { match-id: uint }
  {
    refugee: principal,
    mentor: principal,
    matched-at: uint,
    is-active: bool,
    cultural-compatibility-score: uint,
    total-sessions: uint,
    last-contact: uint
  }
)

;; Language programs
(define-map language-programs
  { program-id: uint }
  {
    program-name: (string-ascii 100),
    target-language: (string-ascii 50),
    proficiency-level: uint,
    duration-weeks: uint,
    created-by: principal,
    total-enrollments: uint
  }
)

;; Program enrollments
(define-map program-enrollments
  { refugee: principal, program-id: uint }
  {
    enrolled-at: uint,
    completion-percentage: uint,
    is-completed: bool,
    certification-issued: bool,
    final-proficiency: uint
  }
)

;; Job listings
(define-map job-listings
  { job-id: uint }
  {
    employer: principal,
    job-title: (string-ascii 100),
    description: (string-ascii 500),
    required-language-level: uint,
    posted-at: uint,
    is-active: bool,
    filled-by: (optional principal)
  }
)

;; Job applications
(define-map job-applications
  { refugee: principal, job-id: uint }
  {
    applied-at: uint,
    status: (string-ascii 50),
    interview-scheduled: bool,
    notes: (string-ascii 300)
  }
)

;; Service requests
(define-map service-requests
  { service-id: uint }
  {
    refugee: principal,
    service-type: (string-ascii 100),
    description: (string-ascii 500),
    requested-at: uint,
    status: (string-ascii 50),
    assigned-to: (optional principal),
    resolved-at: uint
  }
)

;; Cultural orientation sessions
(define-map orientation-sessions
  { session-id: uint }
  {
    topic: (string-ascii 100),
    facilitator: principal,
    scheduled-at: uint,
    max-participants: uint,
    current-participants: uint,
    is-completed: bool
  }
)

;; Session attendance
(define-map session-attendance
  { session-id: uint, refugee: principal }
  { attended: bool, completion-certificate: bool }
)

;; Progress milestones
(define-map integration-milestones
  { refugee: principal, milestone-type: (string-ascii 50) }
  {
    achieved-at: uint,
    verified-by: (optional principal),
    notes: (string-ascii 200)
  }
)

;; Community resources
(define-map community-resources
  { resource-id: uint }
  {
    resource-name: (string-ascii 100),
    resource-type: (string-ascii 50),
    description: (string-ascii 500),
    contact-info: (string-ascii 200),
    added-by: principal,
    access-count: uint
  }
)

;; Read-only functions

(define-read-only (get-refugee (refugee principal))
  (map-get? refugees { refugee: refugee })
)

(define-read-only (get-mentor (mentor principal))
  (map-get? mentors { mentor: mentor })
)

(define-read-only (get-mentorship-match (match-id uint))
  (map-get? mentorship-matches { match-id: match-id })
)

(define-read-only (get-language-program (program-id uint))
  (map-get? language-programs { program-id: program-id })
)

(define-read-only (get-program-enrollment (refugee principal) (program-id uint))
  (map-get? program-enrollments { refugee: refugee, program-id: program-id })
)

(define-read-only (get-job-listing (job-id uint))
  (map-get? job-listings { job-id: job-id })
)

(define-read-only (get-job-application (refugee principal) (job-id uint))
  (map-get? job-applications { refugee: refugee, job-id: job-id })
)

(define-read-only (get-service-request (service-id uint))
  (map-get? service-requests { service-id: service-id })
)

(define-read-only (get-integration-milestone (refugee principal) (milestone-type (string-ascii 50)))
  (map-get? integration-milestones { refugee: refugee, milestone-type: milestone-type })
)

(define-read-only (get-total-refugees)
  (var-get total-refugees)
)

(define-read-only (get-total-mentors)
  (var-get total-mentors)
)

(define-read-only (get-total-matches)
  (var-get total-matches)
)

;; Public functions

;; Register refugee
(define-public (register-refugee (country-of-origin (string-ascii 50)) (native-language (string-ascii 50)) (family-size uint))
  (let
    (
      (new-id (+ (var-get refugee-id-nonce) u1))
    )
    (asserts! (is-none (map-get? refugees { refugee: tx-sender })) err-already-exists)
    (map-set refugees
      { refugee: tx-sender }
      {
        refugee-id: new-id,
        registered-at: stacks-block-height,
        country-of-origin: country-of-origin,
        native-language: native-language,
        integration-status: status-new-arrival,
        mentor-assigned: false,
        language-level: lang-beginner,
        employment-status: emp-seeking,
        has-housing: false,
        family-size: family-size
      }
    )
    (var-set refugee-id-nonce new-id)
    (var-set total-refugees (+ (var-get total-refugees) u1))
    (ok new-id)
  )
)

;; Register mentor
(define-public (register-mentor (languages-spoken (string-ascii 200)) (cultural-background (string-ascii 100)) 
                                (max-mentees uint) (specialization (string-ascii 100)))
  (let
    (
      (new-id (+ (var-get mentor-id-nonce) u1))
    )
    (asserts! (is-none (map-get? mentors { mentor: tx-sender })) err-already-exists)
    (map-set mentors
      { mentor: tx-sender }
      {
        mentor-id: new-id,
        registered-at: stacks-block-height,
        languages-spoken: languages-spoken,
        cultural-background: cultural-background,
        max-mentees: max-mentees,
        current-mentees: u0,
        total-matches: u0,
        is-verified: false,
        specialization: specialization
      }
    )
    (var-set mentor-id-nonce new-id)
    (var-set total-mentors (+ (var-get total-mentors) u1))
    (ok new-id)
  )
)

;; Create mentorship match
(define-public (create-mentorship-match (refugee principal) (mentor principal) (compatibility-score uint))
  (let
    (
      (new-id (+ (var-get total-matches) u1))
      (refugee-info (unwrap! (map-get? refugees { refugee: refugee }) err-not-found))
      (mentor-info (unwrap! (map-get? mentors { mentor: mentor }) err-not-found))
    )
    (asserts! (< (get current-mentees mentor-info) (get max-mentees mentor-info)) err-unauthorized)
    (map-set mentorship-matches
      { match-id: new-id }
      {
        refugee: refugee,
        mentor: mentor,
        matched-at: stacks-block-height,
        is-active: true,
        cultural-compatibility-score: compatibility-score,
        total-sessions: u0,
        last-contact: stacks-block-height
      }
    )
    (map-set refugees
      { refugee: refugee }
      (merge refugee-info { mentor-assigned: true })
    )
    (map-set mentors
      { mentor: mentor }
      (merge mentor-info {
        current-mentees: (+ (get current-mentees mentor-info) u1),
        total-matches: (+ (get total-matches mentor-info) u1)
      })
    )
    (var-set total-matches new-id)
    (ok new-id)
  )
)

;; Create language program
(define-public (create-language-program (program-name (string-ascii 100)) (target-language (string-ascii 50)) 
                                         (proficiency-level uint) (duration-weeks uint))
  (let
    (
      (new-id (+ (var-get program-id-nonce) u1))
    )
    (map-set language-programs
      { program-id: new-id }
      {
        program-name: program-name,
        target-language: target-language,
        proficiency-level: proficiency-level,
        duration-weeks: duration-weeks,
        created-by: tx-sender,
        total-enrollments: u0
      }
    )
    (var-set program-id-nonce new-id)
    (ok new-id)
  )
)

;; Enroll in language program
(define-public (enroll-in-program (program-id uint))
  (let
    (
      (refugee-info (unwrap! (map-get? refugees { refugee: tx-sender }) err-not-found))
      (program-info (unwrap! (map-get? language-programs { program-id: program-id }) err-not-found))
    )
    (asserts! (is-none (map-get? program-enrollments { refugee: tx-sender, program-id: program-id })) err-already-exists)
    (map-set program-enrollments
      { refugee: tx-sender, program-id: program-id }
      {
        enrolled-at: stacks-block-height,
        completion-percentage: u0,
        is-completed: false,
        certification-issued: false,
        final-proficiency: u0
      }
    )
    (map-set language-programs
      { program-id: program-id }
      (merge program-info { total-enrollments: (+ (get total-enrollments program-info) u1) })
    )
    (ok true)
  )
)

;; Update program progress
(define-public (update-program-progress (refugee principal) (program-id uint) (completion-percentage uint))
  (let
    (
      (enrollment-info (unwrap! (map-get? program-enrollments { refugee: refugee, program-id: program-id }) err-not-found))
    )
    (map-set program-enrollments
      { refugee: refugee, program-id: program-id }
      (merge enrollment-info {
        completion-percentage: completion-percentage,
        is-completed: (>= completion-percentage u100)
      })
    )
    (ok true)
  )
)

;; Post job listing
(define-public (post-job (job-title (string-ascii 100)) (description (string-ascii 500)) (required-language-level uint))
  (let
    (
      (new-id (+ (var-get job-id-nonce) u1))
    )
    (map-set job-listings
      { job-id: new-id }
      {
        employer: tx-sender,
        job-title: job-title,
        description: description,
        required-language-level: required-language-level,
        posted-at: stacks-block-height,
        is-active: true,
        filled-by: none
      }
    )
    (var-set job-id-nonce new-id)
    (ok new-id)
  )
)

;; Apply for job
(define-public (apply-for-job (job-id uint) (notes (string-ascii 300)))
  (let
    (
      (refugee-info (unwrap! (map-get? refugees { refugee: tx-sender }) err-not-found))
      (job-info (unwrap! (map-get? job-listings { job-id: job-id }) err-not-found))
    )
    (asserts! (get is-active job-info) err-invalid-status)
    (asserts! (is-none (map-get? job-applications { refugee: tx-sender, job-id: job-id })) err-already-exists)
    (map-set job-applications
      { refugee: tx-sender, job-id: job-id }
      {
        applied-at: stacks-block-height,
        status: "pending",
        interview-scheduled: false,
        notes: notes
      }
    )
    (ok true)
  )
)

;; Request service
(define-public (request-service (service-type (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (new-id (+ (var-get service-id-nonce) u1))
      (refugee-info (unwrap! (map-get? refugees { refugee: tx-sender }) err-not-found))
    )
    (map-set service-requests
      { service-id: new-id }
      {
        refugee: tx-sender,
        service-type: service-type,
        description: description,
        requested-at: stacks-block-height,
        status: "pending",
        assigned-to: none,
        resolved-at: u0
      }
    )
    (var-set service-id-nonce new-id)
    (ok new-id)
  )
)

;; Update integration status
(define-public (update-integration-status (refugee principal) (new-status uint))
  (let
    (
      (refugee-info (unwrap! (map-get? refugees { refugee: refugee }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender refugee) (is-eq tx-sender contract-owner)) err-unauthorized)
    (map-set refugees
      { refugee: refugee }
      (merge refugee-info { integration-status: new-status })
    )
    (ok true)
  )
)

;; Record milestone
(define-public (record-milestone (refugee principal) (milestone-type (string-ascii 50)) (notes (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set integration-milestones
      { refugee: refugee, milestone-type: milestone-type }
      {
        achieved-at: stacks-block-height,
        verified-by: (some tx-sender),
        notes: notes
      }
    )
    (ok true)
  )
)

;; Update employment status
(define-public (update-employment-status (new-status uint))
  (let
    (
      (refugee-info (unwrap! (map-get? refugees { refugee: tx-sender }) err-not-found))
    )
    (map-set refugees
      { refugee: tx-sender }
      (merge refugee-info { employment-status: new-status })
    )
    (ok true)
  )
)

;; Verify mentor
(define-public (verify-mentor (mentor principal))
  (let
    (
      (mentor-info (unwrap! (map-get? mentors { mentor: mentor }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set mentors
      { mentor: mentor }
      (merge mentor-info { is-verified: true })
    )
    (ok true)
  )
)

