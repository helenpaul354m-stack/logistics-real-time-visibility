
(define-constant err-not-found (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-already-delivered (err u102))

(define-data-var shipment-count uint u0)
(define-data-var event-count uint u0)
(define-data-var sensor-count uint u0)

(define-map shipments
  { id: uint }
  {
    tracking-id: (string-ascii 64),
    origin: (string-ascii 128),
    destination: (string-ascii 128),
    status: (string-ascii 32),
    carrier: principal,
    current-location: (string-ascii 128)
  }
)

(define-map location-events
  { id: uint }
  {
    shipment-id: uint,
    location: (string-ascii 128),
    timestamp: uint,
    event-type: (string-ascii 32)
  }
)

(define-map sensor-data
  { id: uint }
  {
    shipment-id: uint,
    temperature: int,
    humidity: uint,
    recorded-at: uint
  }
)

(define-map customers
  { id: principal }
  {
    name: (string-ascii 128),
    active-shipments: uint
  }
)

(define-public (create-shipment (tracking-id (string-ascii 64)) (origin (string-ascii 128)) (destination (string-ascii 128)))
  (let ((id (var-get shipment-count)))
    (map-set shipments { id: id } { tracking-id: tracking-id, origin: origin, destination: destination, status: "created", carrier: tx-sender, current-location: origin })
    (var-set shipment-count (+ id u1))
    (ok id)
  )
)

(define-public (record-location-event (shipment-id uint) (location (string-ascii 128)) (event-type (string-ascii 32)))
  (let ((id (var-get event-count)))
    (if (is-some (map-get? shipments { id: shipment-id }))
      (begin
        (map-set location-events { id: id } { shipment-id: shipment-id, location: location, timestamp: u0, event-type: event-type })
        (var-set event-count (+ id u1))
        (ok id)
      )
      err-not-found
    )
  )
)

(define-public (log-sensor-reading (shipment-id uint) (temp int) (humidity uint))
  (let ((id (var-get sensor-count)))
    (if (is-some (map-get? shipments { id: shipment-id }))
      (begin
        (map-set sensor-data { id: id } { shipment-id: shipment-id, temperature: temp, humidity: humidity, recorded-at: u0 })
        (var-set sensor-count (+ id u1))
        (ok id)
      )
      err-not-found
    )
  )
)

(define-public (update-shipment-status (shipment-id uint) (new-status (string-ascii 32)) (location (string-ascii 128)))
  (let ((shipment (map-get? shipments { id: shipment-id })))
    (if (is-some shipment)
      (begin
        (map-set shipments { id: shipment-id } (merge (unwrap-panic shipment) { status: new-status, current-location: location }))
        (ok true)
      )
      err-not-found
    )
  )
)

(define-public (register-customer (name (string-ascii 128)))
  (begin
    (map-set customers { id: tx-sender } { name: name, active-shipments: u0 })
    (ok true)
  )
)

(define-read-only (get-shipment (id uint))
  (map-get? shipments { id: id })
)

(define-read-only (get-event (id uint))
  (map-get? location-events { id: id })
)

(define-read-only (get-sensor (id uint))
  (map-get? sensor-data { id: id })
)

(define-read-only (get-customer)
  (map-get? customers { id: tx-sender })
)

