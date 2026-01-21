;; Community Land Cooperative Smart Contract
;; Implements democratic land stewardship through tokenized membership
;; Members purchase shares for voting rights and parcel access
;; Features collective governance, transparent allocation, and time-bound usage agreements

;; Authorization errors
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INSUFFICIENT-SHARES (err u109))

;; Transaction validation errors
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u107))
(define-constant ERR-INVALID-DURATION (err u111))
(define-constant ERR-INVALID-PARAMETERS (err u112))
(define-constant ERR-OPERATION-FAILED (err u108))

;; Entity lookup errors
(define-constant ERR-PARCEL-NOT-FOUND (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u104))

;; State validation errors
(define-constant ERR-PARCEL-ALREADY-REGISTERED (err u103))
(define-constant ERR-PARCEL-OCCUPIED (err u110))
(define-constant ERR-VOTING-CLOSED (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))

;; System configuration constants
(define-constant contract-administrator tx-sender)
(define-constant minimum-governance-shares u100)
(define-constant voting-period-blocks u144)
(define-constant maximum-share-supply u1000000)

;; Global system state
(define-data-var shares-in-circulation uint u0)
(define-data-var next-available-parcel-id uint u1)
(define-data-var next-available-proposal-id uint u1)
(define-data-var governance-system-active bool true)

;; Member ownership records
(define-map member-share-holdings principal uint)
(define-map member-vote-weight principal uint)

;; Land parcel database
(define-map land-parcels
    uint
    {
        geographic-location: (string-ascii 100),
        square-meters: uint,
        designated-use: (string-ascii 50),
        currently-occupied: bool,
        current-occupant: (optional principal),
        occupancy-expires-at: (optional uint)
    }
)

;; Governance system records
(define-map community-proposals
    uint
    {
        proposal-title: (string-ascii 100),
        proposal-description: (string-ascii 500),
        submitted-by: principal,
        supporting-votes: uint,
        opposing-votes: uint,
        submission-block: uint,
        voting-deadline: uint,
        has-been-executed: bool
    }
)

;; Vote tracking system
(define-map member-votes {proposal-id: uint, member-address: principal} bool)

;; Land access applications
(define-map parcel-access-requests
    {parcel-id: uint, applicant: principal}
    {
        application-block: uint,
        requested-duration: uint,
        intended-purpose: (string-ascii 200),
        application-approved: bool
    }
)

;; Input validation: verifies text content is present and within limits
(define-private (validate-text-content (text-input (string-ascii 500)))
    (and (> (len text-input) u0) (<= (len text-input) u500))
)

;; Input validation: checks location string format
(define-private (validate-location-format (location-text (string-ascii 100)))
    (and (> (len location-text) u0) (<= (len location-text) u100))
)

;; Input validation: verifies land use category
(define-private (validate-use-category (category-text (string-ascii 50)))
    (and (> (len category-text) u0) (<= (len category-text) u50))
)

;; Input validation: checks purpose description
(define-private (validate-purpose-text (purpose-text (string-ascii 200)))
    (and (> (len purpose-text) u0) (<= (len purpose-text) u200))
)

;; Input validation: verifies proposal title
(define-private (validate-proposal-title (title-text (string-ascii 100)))
    (and (> (len title-text) u0) (<= (len title-text) u100))
)

;; Input validation: checks proposal description
(define-private (validate-proposal-description (description-text (string-ascii 500)))
    (and (> (len description-text) u0) (<= (len description-text) u500))
)

;; Address validation: ensures principal is valid and not burn address
(define-private (validate-principal-address (wallet-address principal))
    (not (is-eq wallet-address 'SP000000000000000000002Q6VF78))
)

;; Allows members to acquire ownership shares in the cooperative
;; Parameters: number-of-shares - quantity of shares to purchase
;; Returns: number of shares successfully acquired
(define-public (acquire-membership-shares (number-of-shares uint))
    (let (
        (current-holdings (default-to u0 (map-get? member-share-holdings tx-sender)))
        (projected-total (+ (var-get shares-in-circulation) number-of-shares))
    )
        (asserts! (> number-of-shares u0) ERR-INVALID-AMOUNT)
        (asserts! (<= projected-total maximum-share-supply) ERR-INSUFFICIENT-BALANCE)
        
        (map-set member-share-holdings tx-sender (+ current-holdings number-of-shares))
        (var-set shares-in-circulation projected-total)
        (map-set member-vote-weight tx-sender (+ current-holdings number-of-shares))
        
        (ok number-of-shares)
    )
)

;; Transfers ownership shares between cooperative members
;; Parameters: destination-member - receiving member address, transfer-amount - shares to transfer
;; Returns: success confirmation
(define-public (transfer-membership-shares (destination-member principal) (transfer-amount uint))
    (let (
        (sender-holdings (default-to u0 (map-get? member-share-holdings tx-sender)))
        (receiver-holdings (default-to u0 (map-get? member-share-holdings destination-member)))
    )
        (asserts! (validate-principal-address destination-member) ERR-INVALID-PARAMETERS)
        (asserts! (> transfer-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq tx-sender destination-member)) ERR-INVALID-PARAMETERS)
        (asserts! (>= sender-holdings transfer-amount) ERR-INSUFFICIENT-BALANCE)
        
        (map-set member-share-holdings tx-sender (- sender-holdings transfer-amount))
        (map-set member-vote-weight tx-sender (- sender-holdings transfer-amount))
        (map-set member-share-holdings destination-member (+ receiver-holdings transfer-amount))
        (map-set member-vote-weight destination-member (+ receiver-holdings transfer-amount))
        
        (ok true)
    )
)

;; Registers new land parcel into cooperative registry (admin only)
;; Parameters: location-description - geographic identifier, parcel-size - area in square meters, usage-category - designated use type
;; Returns: assigned parcel identifier
(define-public (register-land-parcel (location-description (string-ascii 100)) (parcel-size uint) (usage-category (string-ascii 50)))
    (let (
        (assigned-id (var-get next-available-parcel-id))
    )
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-location-format location-description) ERR-INVALID-PARAMETERS)
        (asserts! (validate-use-category usage-category) ERR-INVALID-PARAMETERS)
        (asserts! (> parcel-size u0) ERR-INVALID-AMOUNT)
        
        (map-set land-parcels assigned-id {
            geographic-location: location-description,
            square-meters: parcel-size,
            designated-use: usage-category,
            currently-occupied: false,
            current-occupant: none,
            occupancy-expires-at: none
        })
        
        (var-set next-available-parcel-id (+ assigned-id u1))
        
        (ok assigned-id)
    )
)

;; Submits application for land parcel usage rights
;; Parameters: target-parcel-id - requested parcel, usage-duration - blocks of usage time, usage-purpose - intended use description
;; Returns: application confirmation
(define-public (apply-for-land-access (target-parcel-id uint) (usage-duration uint) (usage-purpose (string-ascii 200)))
    (let (
        (applicant-holdings (default-to u0 (map-get? member-share-holdings tx-sender)))
        (parcel-details (unwrap! (map-get? land-parcels target-parcel-id) ERR-PARCEL-NOT-FOUND))
    )
        (asserts! (> target-parcel-id u0) ERR-INVALID-PARAMETERS)
        (asserts! (validate-purpose-text usage-purpose) ERR-INVALID-PARAMETERS)
        (asserts! (> usage-duration u0) ERR-INVALID-DURATION)
        (asserts! (>= applicant-holdings minimum-governance-shares) ERR-INSUFFICIENT-SHARES)
        (asserts! (not (get currently-occupied parcel-details)) ERR-PARCEL-OCCUPIED)
        
        (map-set parcel-access-requests {parcel-id: target-parcel-id, applicant: tx-sender} {
            application-block: block-height,
            requested-duration: usage-duration,
            intended-purpose: usage-purpose,
            application-approved: false
        })
        
        (ok true)
    )
)

;; Approves pending land access application (admin only)
;; Parameters: target-parcel-id - parcel identifier, applicant-address - requesting member
;; Returns: approval confirmation
(define-public (grant-land-access (target-parcel-id uint) (applicant-address principal))
    (let (
        (application-details (unwrap! (map-get? parcel-access-requests {parcel-id: target-parcel-id, applicant: applicant-address}) ERR-PROPOSAL-NOT-FOUND))
        (parcel-details (unwrap! (map-get? land-parcels target-parcel-id) ERR-PARCEL-NOT-FOUND))
        (calculated-expiry (+ block-height (get requested-duration application-details)))
    )
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address applicant-address) ERR-INVALID-PARAMETERS)
        (asserts! (> target-parcel-id u0) ERR-INVALID-PARAMETERS)
        (asserts! (not (get currently-occupied parcel-details)) ERR-PARCEL-OCCUPIED)
        
        (map-set land-parcels target-parcel-id (merge parcel-details {
            currently-occupied: true,
            current-occupant: (some applicant-address),
            occupancy-expires-at: (some calculated-expiry)
        }))
        
        (map-set parcel-access-requests {parcel-id: target-parcel-id, applicant: applicant-address}
            (merge application-details {application-approved: true}))
        
        (ok true)
    )
)

;; Returns parcel to available pool (occupant or admin)
;; Parameters: target-parcel-id - parcel to release
;; Returns: release confirmation
(define-public (vacate-land-parcel (target-parcel-id uint))
    (let (
        (parcel-details (unwrap! (map-get? land-parcels target-parcel-id) ERR-PARCEL-NOT-FOUND))
        (occupant-wallet (unwrap! (get current-occupant parcel-details) ERR-UNAUTHORIZED-ACCESS))
        (expiration-block (unwrap! (get occupancy-expires-at parcel-details) ERR-UNAUTHORIZED-ACCESS))
    )
        (asserts! (> target-parcel-id u0) ERR-INVALID-PARAMETERS)
        (asserts! (or (is-eq tx-sender occupant-wallet) (is-eq tx-sender contract-administrator)) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set land-parcels target-parcel-id (merge parcel-details {
            currently-occupied: false,
            current-occupant: none,
            occupancy-expires-at: none
        }))
        
        (ok true)
    )
)

;; Submits new governance proposal for community vote
;; Parameters: title-text - proposal title, description-text - detailed description
;; Returns: assigned proposal identifier
(define-public (submit-governance-proposal (title-text (string-ascii 100)) (description-text (string-ascii 500)))
    (let (
        (assigned-proposal-id (var-get next-available-proposal-id))
        (submitter-holdings (default-to u0 (map-get? member-share-holdings tx-sender)))
    )
        (asserts! (var-get governance-system-active) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (>= submitter-holdings minimum-governance-shares) ERR-INSUFFICIENT-SHARES)
        (asserts! (validate-proposal-title title-text) ERR-INVALID-PARAMETERS)
        (asserts! (validate-proposal-description description-text) ERR-INVALID-PARAMETERS)
        
        (map-set community-proposals assigned-proposal-id {
            proposal-title: title-text,
            proposal-description: description-text,
            submitted-by: tx-sender,
            supporting-votes: u0,
            opposing-votes: u0,
            submission-block: block-height,
            voting-deadline: (+ block-height voting-period-blocks),
            has-been-executed: false
        })
        
        (var-set next-available-proposal-id (+ assigned-proposal-id u1))
        
        (ok assigned-proposal-id)
    )
)

;; Records member vote on active proposal (weighted by shares)
;; Parameters: target-proposal-id - proposal identifier, support-proposal - true for support, false for opposition
;; Returns: vote recording confirmation
(define-public (cast-proposal-vote (target-proposal-id uint) (support-proposal bool))
    (let (
        (proposal-details (unwrap! (map-get? community-proposals target-proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-weight (default-to u0 (map-get? member-vote-weight tx-sender)))
        (vote-tracking-key {proposal-id: target-proposal-id, member-address: tx-sender})
    )
        (asserts! (> target-proposal-id u0) ERR-INVALID-PARAMETERS)
        (asserts! (is-none (map-get? member-votes vote-tracking-key)) ERR-ALREADY-VOTED)
        (asserts! (>= voter-weight minimum-governance-shares) ERR-INSUFFICIENT-SHARES)
        (asserts! (< block-height (get voting-deadline proposal-details)) ERR-VOTING-CLOSED)
        
        (map-set member-votes vote-tracking-key true)
        
        (if support-proposal
            (map-set community-proposals target-proposal-id (merge proposal-details {
                supporting-votes: (+ (get supporting-votes proposal-details) voter-weight)
            }))
            (map-set community-proposals target-proposal-id (merge proposal-details {
                opposing-votes: (+ (get opposing-votes proposal-details) voter-weight)
            }))
        )
        
        (ok true)
    )
)

;; Queries member's share holdings
;; Parameters: member-address - address to query
;; Returns: number of shares owned
(define-read-only (query-member-shares (member-address principal))
    (default-to u0 (map-get? member-share-holdings member-address))
)

;; Queries member's voting weight
;; Parameters: member-address - address to query
;; Returns: current voting power
(define-read-only (query-voting-power (member-address principal))
    (default-to u0 (map-get? member-vote-weight member-address))
)

;; Retrieves land parcel information
;; Parameters: target-parcel-id - parcel identifier
;; Returns: complete parcel details
(define-read-only (query-parcel-details (target-parcel-id uint))
    (map-get? land-parcels target-parcel-id)
)

;; Retrieves governance proposal information
;; Parameters: target-proposal-id - proposal identifier
;; Returns: complete proposal details
(define-read-only (query-proposal-details (target-proposal-id uint))
    (map-get? community-proposals target-proposal-id)
)

;; Checks if member has voted on proposal
;; Parameters: target-proposal-id - proposal identifier, member-address - member to check
;; Returns: true if voted, false otherwise
(define-read-only (check-vote-status (target-proposal-id uint) (member-address principal))
    (is-some (map-get? member-votes {proposal-id: target-proposal-id, member-address: member-address}))
)

;; Retrieves land access application details
;; Parameters: target-parcel-id - parcel identifier, applicant-address - applicant to query
;; Returns: application information
(define-read-only (query-access-application (target-parcel-id uint) (applicant-address principal))
    (map-get? parcel-access-requests {parcel-id: target-parcel-id, applicant: applicant-address})
)

;; Returns total shares currently issued
;; Returns: total shares in circulation
(define-read-only (query-total-shares)
    (var-get shares-in-circulation)
)

;; Calculates remaining shares available for purchase
;; Returns: shares still available
(define-read-only (query-remaining-shares)
    (- maximum-share-supply (var-get shares-in-circulation))
)

;; Checks parcel availability status
;; Parameters: target-parcel-id - parcel to check
;; Returns: true if available, false if occupied
(define-read-only (check-parcel-availability (target-parcel-id uint))
    (match (map-get? land-parcels target-parcel-id)
        parcel-data (not (get currently-occupied parcel-data))
        false
    )
)

;; Enables or disables governance system (admin only)
;; Returns: new governance status
(define-public (toggle-governance-system)
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (var-set governance-system-active (not (var-get governance-system-active)))
        (ok (var-get governance-system-active))
    )
)