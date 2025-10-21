;; Livestock Veterinary Services Contract

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_HERD_NOT_FOUND (err u101))
(define-constant ERR_TREATMENT_NOT_FOUND (err u102))
(define-constant ERR_VACCINATION_NOT_FOUND (err u103))
(define-constant ERR_INVALID_DATE (err u104))

(define-data-var next-herd-id uint u1)
(define-data-var next-treatment-id uint u1)
(define-data-var next-vaccination-id uint u1)

(define-map livestock-herds
  uint
  {
    owner: principal,
    herd-name: (string-ascii 100),
    species: (string-ascii 30),
    total-animals: uint,
    location: (string-ascii 150),
    health-status: (string-ascii 20),
    last-inspection: uint,
    registered-at: uint
  }
)

(define-map treatment-protocols
  uint
  {
    herd-id: uint,
    veterinarian: principal,
    treatment-type: (string-ascii 50),
    medication: (string-ascii 100),
    dosage: (string-ascii 50),
    affected-animals: uint,
    treatment-date: uint,
    follow-up-required: bool,
    notes: (string-ascii 300)
  }
)

(define-map vaccination-schedules
  uint
  {
    herd-id: uint,
    vaccine-type: (string-ascii 100),
    vaccination-date: uint,
    next-due-date: uint,
    animals-vaccinated: uint,
    batch-number: (string-ascii 50),
    administered-by: principal,
    compliance-status: bool
  }
)

(define-map health-records
  {herd-id: uint, record-date: uint}
  {
    overall-health-score: uint,
    mortality-rate: uint,
    disease-incidents: uint,
    weight-gain-average: uint,
    feed-efficiency: uint,
    recorded-by: principal
  }
)

(define-map authorized-veterinarians principal bool)

(define-public (add-veterinarian (vet principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (ok (map-set authorized-veterinarians vet true))
  )
)

(define-public (register-herd
  (herd-name (string-ascii 100))
  (species (string-ascii 30))
  (total-animals uint)
  (location (string-ascii 150))
)
  (let ((herd-id (var-get next-herd-id)))
    (map-set livestock-herds herd-id {
      owner: tx-sender,
      herd-name: herd-name,
      species: species,
      total-animals: total-animals,
      location: location,
      health-status: "HEALTHY",
      last-inspection: stacks-block-height,
      registered-at: stacks-block-height
    })
    (var-set next-herd-id (+ herd-id u1))
    (ok herd-id)
  )
)

(define-public (administer-treatment
  (herd-id uint)
  (treatment-type (string-ascii 50))
  (medication (string-ascii 100))
  (dosage (string-ascii 50))
  (affected-animals uint)
  (follow-up-required bool)
  (notes (string-ascii 300))
)
  (begin
    (asserts! (default-to false (map-get? authorized-veterinarians tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? livestock-herds herd-id)) ERR_HERD_NOT_FOUND)
    (let ((treatment-id (var-get next-treatment-id)))
      (map-set treatment-protocols treatment-id {
        herd-id: herd-id,
        veterinarian: tx-sender,
        treatment-type: treatment-type,
        medication: medication,
        dosage: dosage,
        affected-animals: affected-animals,
        treatment-date: stacks-block-height,
        follow-up-required: follow-up-required,
        notes: notes
      })
      (var-set next-treatment-id (+ treatment-id u1))
      (ok treatment-id)
    )
  )
)

(define-public (schedule-vaccination
  (herd-id uint)
  (vaccine-type (string-ascii 100))
  (next-due-date uint)
  (animals-vaccinated uint)
  (batch-number (string-ascii 50))
)
  (begin
    (asserts! (default-to false (map-get? authorized-veterinarians tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? livestock-herds herd-id)) ERR_HERD_NOT_FOUND)
    (let ((vaccination-id (var-get next-vaccination-id)))
      (map-set vaccination-schedules vaccination-id {
        herd-id: herd-id,
        vaccine-type: vaccine-type,
        vaccination-date: stacks-block-height,
        next-due-date: next-due-date,
        animals-vaccinated: animals-vaccinated,
        batch-number: batch-number,
        administered-by: tx-sender,
        compliance-status: true
      })
      (var-set next-vaccination-id (+ vaccination-id u1))
      (ok vaccination-id)
    )
  )
)

(define-public (record-health-metrics
  (herd-id uint)
  (overall-health-score uint)
  (mortality-rate uint)
  (disease-incidents uint)
  (weight-gain-average uint)
  (feed-efficiency uint)
)
  (begin
    (asserts! (default-to false (map-get? authorized-veterinarians tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? livestock-herds herd-id)) ERR_HERD_NOT_FOUND)
    (ok (map-set health-records {herd-id: herd-id, record-date: stacks-block-height} {
      overall-health-score: overall-health-score,
      mortality-rate: mortality-rate,
      disease-incidents: disease-incidents,
      weight-gain-average: weight-gain-average,
      feed-efficiency: feed-efficiency,
      recorded-by: tx-sender
    }))
  )
)

(define-read-only (get-herd-info (herd-id uint))
  (map-get? livestock-herds herd-id)
)

(define-read-only (get-treatment-record (treatment-id uint))
  (map-get? treatment-protocols treatment-id)
)

(define-read-only (get-vaccination-record (vaccination-id uint))
  (map-get? vaccination-schedules vaccination-id)
)

(define-read-only (get-health-metrics (herd-id uint) (record-date uint))
  (map-get? health-records {herd-id: herd-id, record-date: record-date})
)

(define-read-only (is-authorized-veterinarian (vet principal))
  (default-to false (map-get? authorized-veterinarians vet))
)
