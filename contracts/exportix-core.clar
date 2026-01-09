;; Exportix Core - On-Chain Import/Export Verification System
;; A fraud-proof trade verification platform for international commerce

;; =============================================================================
;; CONSTANTS
;; =============================================================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_TRADE_NOT_FOUND (err u101))
(define-constant ERR_DOCUMENT_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_VERIFIED (err u103))
(define-constant ERR_TRADE_DISPUTED (err u104))
(define-constant ERR_INVALID_STATUS (err u105))
(define-constant ERR_INVALID_PARTICIPANT (err u106))
(define-constant ERR_TRADE_COMPLETED (err u107))
(define-constant ERR_INSUFFICIENT_VERIFICATIONS (err u108))
(define-constant ERR_DISPUTE_EXISTS (err u109))
(define-constant ERR_INVALID_DOCUMENT (err u110))

;; Trade status constants
(define-constant STATUS_PENDING "pending")
(define-constant STATUS_VERIFIED "verified")
(define-constant STATUS_DISPUTED "disputed")
(define-constant STATUS_COMPLETED "completed")
(define-constant STATUS_REJECTED "rejected")

;; Document type constants
(define-constant DOC_INVOICE "invoice")
(define-constant DOC_BILL_OF_LADING "bill-of-lading")
(define-constant DOC_CERTIFICATE_OF_ORIGIN "certificate-of-origin")
(define-constant DOC_CUSTOMS_DECLARATION "customs-declaration")
(define-constant DOC_PACKING_LIST "packing-list")

;; Minimum verifications required for trade completion
(define-constant MIN_VERIFICATIONS u2)

;; =============================================================================
;; DATA STRUCTURES
;; =============================================================================

;; Trade record structure
(define-map trades
  { trade-id: uint }
  {
    exporter: principal,
    importer: principal,
    customs-authority: (optional principal),
    trade-value: uint,
    commodity: (string-ascii 100),
    origin-country: (string-ascii 50),
    destination-country: (string-ascii 50),
    document-hash: (buff 32),
    status: (string-ascii 20),
    created-at: uint,
    verified-by: (list 10 principal),
    is-disputed: bool,
    compliance-score: uint,
    required-documents: uint
  }
)

;; Document record structure
(define-map documents
  { document-id: uint }
  {
    trade-id: uint,
    document-type: (string-ascii 50),
    document-hash: (buff 32),
    uploaded-by: principal,
    verified: bool,
    verification-count: uint,
    created-at: uint,
    verifiers: (list 5 principal)
  }
)

;; Dispute record structure
(define-map disputes
  { dispute-id: uint }
  {
    trade-id: uint,
    disputant: principal,
    reason: (string-ascii 200),
    evidence-hash: (buff 32),
    created-at: uint,
    resolved: bool,
    resolution: (optional (string-ascii 200))
  }
)

;; Authority registry - tracks authorized customs/regulatory authorities
(define-map authorities
  { authority: principal }
  {
    authorized: bool,
    country: (string-ascii 50),
    authorized-at: uint
  }
)

;; Trade participants - maps trade participants to their roles
(define-map trade-participants
  { trade-id: uint, participant: principal }
  {
    role: (string-ascii 20),
    verified: bool,
    verification-timestamp: uint
  }
)

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var next-trade-id uint u1)
(define-data-var next-document-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var contract-enabled bool true)
(define-data-var total-trades uint u0)
(define-data-var total-documents uint u0)
(define-data-var total-disputes uint u0)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

;; Check if caller is authorized for trade operations
(define-private (is-trade-participant (trade-id uint) (participant principal))
  (let ((trade (unwrap! (map-get? trades { trade-id: trade-id }) false)))
    (or 
      (is-eq participant (get exporter trade))
      (is-eq participant (get importer trade))
      (match (get customs-authority trade)
        some-authority (is-eq participant some-authority)
        false
      )
    )
  )
)

;; Check if caller is an authorized customs authority
(define-private (is-authorized-authority (authority principal))
  (match (map-get? authorities { authority: authority })
    some-auth (get authorized some-auth)
    false
  )
)

;; Calculate compliance score based on trade characteristics
(define-private (calculate-compliance-score (trade-value uint) (document-count uint))
  (let (
    (base-score u70)
    (value-bonus (if (> trade-value u10000) u10 u5))
    (doc-bonus (* document-count u3))
  )
    (+ base-score value-bonus doc-bonus)
  )
)

;; Validate document type
(define-private (is-valid-document-type (doc-type (string-ascii 50)))
  (or
    (is-eq doc-type DOC_INVOICE)
    (is-eq doc-type DOC_BILL_OF_LADING)
    (is-eq doc-type DOC_CERTIFICATE_OF_ORIGIN)
    (is-eq doc-type DOC_CUSTOMS_DECLARATION)
    (is-eq doc-type DOC_PACKING_LIST)
  )
)

;; Check if trade has sufficient verifications
(define-private (has-sufficient-verifications (trade-id uint))
  (let ((trade (unwrap! (map-get? trades { trade-id: trade-id }) false)))
    (>= (len (get verified-by trade)) MIN_VERIFICATIONS)
  )
)

;; Update trade status
(define-private (update-trade-status-internal (trade-id uint) (new-status (string-ascii 20)))
  (let ((trade (unwrap! (map-get? trades { trade-id: trade-id }) ERR_TRADE_NOT_FOUND)))
    (ok (map-set trades
      { trade-id: trade-id }
      (merge trade { status: new-status })
    ))
  )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

;; Get trade details by ID
(define-read-only (get-trade (trade-id uint))
  (ok (map-get? trades { trade-id: trade-id }))
)

;; Get document details by ID
(define-read-only (get-document (document-id uint))
  (ok (map-get? documents { document-id: document-id }))
)

;; Get trade status
(define-read-only (get-trade-status (trade-id uint))
  (match (map-get? trades { trade-id: trade-id })
    some-trade (ok (get status some-trade))
    ERR_TRADE_NOT_FOUND
  )
)

;; Get verification count for a trade
(define-read-only (get-verification-count (trade-id uint))
  (match (map-get? trades { trade-id: trade-id })
    some-trade (ok (len (get verified-by some-trade)))
    ERR_TRADE_NOT_FOUND
  )
)

;; Check if trade is disputed
(define-read-only (is-trade-disputed (trade-id uint))
  (match (map-get? trades { trade-id: trade-id })
    some-trade (ok (get is-disputed some-trade))
    ERR_TRADE_NOT_FOUND
  )
)

;; Get compliance score for a trade
(define-read-only (get-compliance-score (trade-id uint))
  (match (map-get? trades { trade-id: trade-id })
    some-trade (ok (get compliance-score some-trade))
    ERR_TRADE_NOT_FOUND
  )
)

;; Get dispute details
(define-read-only (get-dispute (dispute-id uint))
  (ok (map-get? disputes { dispute-id: dispute-id }))
)

;; Check if authority is authorized
(define-read-only (is-authority-authorized (authority principal))
  (ok (is-authorized-authority authority))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-trades: (var-get total-trades),
    total-documents: (var-get total-documents),
    total-disputes: (var-get total-disputes),
    contract-enabled: (var-get contract-enabled)
  })
)

;; Get trade participant role
(define-read-only (get-participant-role (trade-id uint) (participant principal))
  (ok (map-get? trade-participants { trade-id: trade-id, participant: participant }))
)

;; =============================================================================
;; PUBLIC FUNCTIONS
;; =============================================================================

;; Register a new trade
(define-public (register-trade 
  (importer principal)
  (customs-authority (optional principal))
  (trade-value uint)
  (commodity (string-ascii 100))
  (origin-country (string-ascii 50))
  (destination-country (string-ascii 50))
  (document-hash (buff 32))
  (required-documents uint)
)
  (let (
    (trade-id (var-get next-trade-id))
    (compliance-score (calculate-compliance-score trade-value required-documents))
  )
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    (asserts! (> trade-value u0) ERR_INVALID_STATUS)
    
    ;; Create the trade record
    (map-set trades
      { trade-id: trade-id }
      {
        exporter: tx-sender,
        importer: importer,
        customs-authority: customs-authority,
        trade-value: trade-value,
        commodity: commodity,
        origin-country: origin-country,
        destination-country: destination-country,
        document-hash: document-hash,
        status: STATUS_PENDING,
        created-at: stacks-block-height,
        verified-by: (list),
        is-disputed: false,
        compliance-score: compliance-score,
        required-documents: required-documents
      }
    )
    
    ;; Set up trade participants
    (map-set trade-participants
      { trade-id: trade-id, participant: tx-sender }
      { role: "exporter", verified: false, verification-timestamp: u0 }
    )
    
    (map-set trade-participants
      { trade-id: trade-id, participant: importer }
      { role: "importer", verified: false, verification-timestamp: u0 }
    )
    
    ;; Set customs authority if provided
    (match customs-authority
      some-authority (map-set trade-participants
        { trade-id: trade-id, participant: some-authority }
        { role: "customs", verified: false, verification-timestamp: u0 }
      )
      true
    )
    
    ;; Update counters
    (var-set next-trade-id (+ trade-id u1))
    (var-set total-trades (+ (var-get total-trades) u1))
    
    (ok trade-id)
  )
)

;; Upload a document for a trade
(define-public (upload-document
  (trade-id uint)
  (document-type (string-ascii 50))
  (document-hash (buff 32))
)
  (let (
    (document-id (var-get next-document-id))
    (trade (unwrap! (map-get? trades { trade-id: trade-id }) ERR_TRADE_NOT_FOUND))
  )
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    (asserts! (is-trade-participant trade-id tx-sender) ERR_INVALID_PARTICIPANT)
    (asserts! (is-valid-document-type document-type) ERR_INVALID_DOCUMENT)
    (asserts! (not (get is-disputed trade)) ERR_TRADE_DISPUTED)
    
    ;; Create document record
    (map-set documents
      { document-id: document-id }
      {
        trade-id: trade-id,
        document-type: document-type,
        document-hash: document-hash,
        uploaded-by: tx-sender,
        verified: false,
        verification-count: u0,
        created-at: stacks-block-height,
        verifiers: (list)
      }
    )
    
    ;; Update counters
    (var-set next-document-id (+ document-id u1))
    (var-set total-documents (+ (var-get total-documents) u1))
    
    (ok document-id)
  )
)

;; Verify a trade as a participant
(define-public (verify-trade (trade-id uint))
  (let (
    (trade (unwrap! (map-get? trades { trade-id: trade-id }) ERR_TRADE_NOT_FOUND))
    (current-verifiers (get verified-by trade))
  )
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    (asserts! (is-trade-participant trade-id tx-sender) ERR_INVALID_PARTICIPANT)
    (asserts! (not (get is-disputed trade)) ERR_TRADE_DISPUTED)
    (asserts! (not (is-eq (get status trade) STATUS_COMPLETED)) ERR_TRADE_COMPLETED)
    
    ;; Check if already verified by this participant
    (asserts! (is-none (index-of current-verifiers tx-sender)) ERR_ALREADY_VERIFIED)
    
    ;; Add verifier to the list
    (let ((updated-verifiers (unwrap! (as-max-len? (append current-verifiers tx-sender) u10) ERR_UNAUTHORIZED)))
      (map-set trades
        { trade-id: trade-id }
        (merge trade { 
          verified-by: updated-verifiers,
          status: (if (>= (len updated-verifiers) MIN_VERIFICATIONS) STATUS_VERIFIED STATUS_PENDING)
        })
      )
      
      ;; Update participant verification status
      (let ((participant-info (unwrap! (map-get? trade-participants { trade-id: trade-id, participant: tx-sender }) ERR_INVALID_PARTICIPANT)))
        (map-set trade-participants
          { trade-id: trade-id, participant: tx-sender }
          (merge participant-info { verified: true, verification-timestamp: stacks-block-height })
        )
      )
      
      (ok (len updated-verifiers))
    )
  )
)

;; Complete a trade (only when fully verified)
(define-public (complete-trade (trade-id uint))
  (let (
    (trade (unwrap! (map-get? trades { trade-id: trade-id }) ERR_TRADE_NOT_FOUND))
  )
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    (asserts! (is-trade-participant trade-id tx-sender) ERR_INVALID_PARTICIPANT)
    (asserts! (not (get is-disputed trade)) ERR_TRADE_DISPUTED)
    (asserts! (has-sufficient-verifications trade-id) ERR_INSUFFICIENT_VERIFICATIONS)
    (asserts! (is-eq (get status trade) STATUS_VERIFIED) ERR_INVALID_STATUS)
    
    ;; Update trade status to completed
    (try! (update-trade-status-internal trade-id STATUS_COMPLETED))
    
    (ok true)
  )
)

;; File a dispute against a trade
(define-public (dispute-trade
  (trade-id uint)
  (reason (string-ascii 200))
  (evidence-hash (buff 32))
)
  (let (
    (dispute-id (var-get next-dispute-id))
    (trade (unwrap! (map-get? trades { trade-id: trade-id }) ERR_TRADE_NOT_FOUND))
  )
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    (asserts! (is-trade-participant trade-id tx-sender) ERR_INVALID_PARTICIPANT)
    (asserts! (not (get is-disputed trade)) ERR_DISPUTE_EXISTS)
    (asserts! (not (is-eq (get status trade) STATUS_COMPLETED)) ERR_TRADE_COMPLETED)
    
    ;; Create dispute record
    (map-set disputes
      { dispute-id: dispute-id }
      {
        trade-id: trade-id,
        disputant: tx-sender,
        reason: reason,
        evidence-hash: evidence-hash,
        created-at: stacks-block-height,
        resolved: false,
        resolution: none
      }
    )
    
    ;; Mark trade as disputed
    (map-set trades
      { trade-id: trade-id }
      (merge trade { 
        is-disputed: true,
        status: STATUS_DISPUTED 
      })
    )
    
    ;; Update counters
    (var-set next-dispute-id (+ dispute-id u1))
    (var-set total-disputes (+ (var-get total-disputes) u1))
    
    (ok dispute-id)
  )
)

;; Resolve a dispute (only by contract owner or authorized authority)
(define-public (resolve-dispute
  (dispute-id uint)
  (resolution (string-ascii 200))
  (trade-approved bool)
)
  (let (
    (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) ERR_DOCUMENT_NOT_FOUND))
    (trade-id (get trade-id dispute))
    (trade (unwrap! (map-get? trades { trade-id: trade-id }) ERR_TRADE_NOT_FOUND))
  )
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    (asserts! (or 
      (is-eq tx-sender CONTRACT_OWNER)
      (is-authorized-authority tx-sender)
    ) ERR_UNAUTHORIZED)
    (asserts! (not (get resolved dispute)) ERR_INVALID_STATUS)
    
    ;; Update dispute record
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute {
        resolved: true,
        resolution: (some resolution)
      })
    )
    
    ;; Update trade status based on resolution
    (let ((new-status (if trade-approved STATUS_VERIFIED STATUS_REJECTED)))
      (map-set trades
        { trade-id: trade-id }
        (merge trade {
          is-disputed: false,
          status: new-status
        })
      )
    )
    
    (ok trade-approved)
  )
)

;; Verify a document
(define-public (verify-document (document-id uint))
  (let (
    (document (unwrap! (map-get? documents { document-id: document-id }) ERR_DOCUMENT_NOT_FOUND))
    (trade-id (get trade-id document))
    (current-verifiers (get verifiers document))
  )
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    (asserts! (is-trade-participant trade-id tx-sender) ERR_INVALID_PARTICIPANT)
    (asserts! (is-none (index-of current-verifiers tx-sender)) ERR_ALREADY_VERIFIED)
    
    ;; Add verifier to document
    (let ((updated-verifiers (unwrap! (as-max-len? (append current-verifiers tx-sender) u5) ERR_UNAUTHORIZED)))
      (map-set documents
        { document-id: document-id }
        (merge document {
          verifiers: updated-verifiers,
          verification-count: (+ (get verification-count document) u1),
          verified: (>= (len updated-verifiers) u2)
        })
      )
      
      (ok (len updated-verifiers))
    )
  )
)

;; Authorize a customs authority (only contract owner)
(define-public (authorize-authority
  (authority principal)
  (country (string-ascii 50))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    
    (map-set authorities
      { authority: authority }
      {
        authorized: true,
        country: country,
        authorized-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Revoke authority authorization (only contract owner)
(define-public (revoke-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
    
    (match (map-get? authorities { authority: authority })
      some-auth (begin
        (map-set authorities
          { authority: authority }
          (merge some-auth { authorized: false })
        )
        (ok true)
      )
      ERR_DOCUMENT_NOT_FOUND
    )
  )
)

;; Emergency pause contract (only contract owner)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-enabled false)
    (ok true)
  )
)

;; Resume contract operations (only contract owner)
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-enabled true)
    (ok true)
  )
)

