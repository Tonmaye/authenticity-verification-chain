# Product Authentication Tracker

Decentralized product authentication and supply chain verification system with complete traceability on the Stacks blockchain.

## Overview

This Clarity smart contract provides a comprehensive solution for tracking product authenticity and supply chain movements. It enables manufacturers to register products with unique identifiers, consumers to verify product authenticity, and all stakeholders to track the complete history of product transactions throughout the supply chain.

## Features

- Product registration with unique identifiers and serial numbers
- Dual lookup capability: by product ID or serial number
- Verification event logging with timestamp tracking
- Supply chain transaction recording with multiple operation types
- Ownership-based access control for product modifications
- Comprehensive counter systems for verifications and transactions
- Protection against duplicate products and serial numbers

## Data Structures

### Product Registry
Stores complete product information including:
- Authenticity status (boolean flag)
- Product description (up to 256 characters)
- Unique serial number (up to 64 characters)
- Manufacturing batch identifier (up to 64 characters)
- Expiration date (10 character string)
- Current owner (principal address)
- Registration block height

### Verification Records
Tracks each product verification event:
- Product identifier reference
- Verifying consumer principal
- Verification timestamp
- Verification authority principal

### Transaction Records
Logs supply chain operations:
- Product identifier reference
- Operation type (produced, shipped, received, inspected, transferred)
- Operation timestamp
- Transaction executor principal

## Error Constants

- `ERR-PRODUCT-ALREADY-EXISTS` (u100): Product ID already registered
- `ERR-PRODUCT-NOT-FOUND` (u101): Product does not exist in registry
- `ERR-INVALID-FIELD-VALUE` (u102): Invalid or empty field value provided
- `ERR-UPDATE-NOT-ALLOWED` (u103): Modification not permitted
- `ERR-INVALID-TRANSACTION-TYPE` (u104): Unsupported operation type
- `ERR-SERIAL-NUMBER-EXISTS` (u105): Serial number already in use
- `ERR-UNAUTHORIZED-ACCESS` (u106): Caller not authorized for this operation
- `ERR-INVALID-EXPIRATION-DATE` (u107): Invalid expiration date format
- `ERR-INVALID-PRODUCT-ID` (u108): Product ID must be greater than zero
- `ERR-INVALID-TIMESTAMP` (u109): Timestamp must be greater than zero
- `ERR-INVALID-PRINCIPAL-ADDRESS` (u110): Invalid principal address provided

## Read-Only Functions

### fetch-product-details
```clarity
(fetch-product-details (product-identifier uint))
```
Retrieves complete product information by product ID.

### fetch-product-by-serial
```clarity
(fetch-product-by-serial (unique-serial-number (string-ascii 64)))
```
Retrieves product information using serial number lookup.

### fetch-verification-summary
```clarity
(fetch-verification-summary (product-identifier uint))
```
Returns total verification count for a product.

### fetch-verification-record
```clarity
(fetch-verification-record (verification-identifier uint))
```
Retrieves specific verification event details.

### fetch-transaction-summary
```clarity
(fetch-transaction-summary (product-identifier uint))
```
Returns total transaction count for a product.

### fetch-transaction-record
```clarity
(fetch-transaction-record (transaction-identifier uint))
```
Retrieves specific transaction event details.

### validate-supply-chain-movement
```clarity
(validate-supply-chain-movement (product-identifier uint))
```
Verifies product authenticity and confirms transaction history exists.

## Public Functions

### register-new-product
```clarity
(register-new-product 
    (product-identifier uint)
    (unique-serial-number (string-ascii 64))
    (manufacturing-batch (string-ascii 64))
    (expiry-date (string-ascii 10))
    (product-description (string-ascii 256))
)
```
Registers a new product in the system. Validates all fields and ensures no duplicates exist for product ID or serial number. Sets the caller as the initial owner.

### authenticate-product-by-id
```clarity
(authenticate-product-by-id (product-identifier uint))
```
Authenticates a product using its product ID. Returns product details if authentic.

### authenticate-product-by-serial
```clarity
(authenticate-product-by-serial (unique-serial-number (string-ascii 64)))
```
Authenticates a product using its serial number. Performs lookup and returns product details if authentic.

### log-verification-event
```clarity
(log-verification-event 
    (product-identifier uint)
    (verifying-consumer principal)
    (verification-timestamp uint)
)
```
Records a verification event for a product. Creates a new verification record and increments the verification counter. The verifying consumer must be different from the transaction sender.

### log-supply-chain-transaction
```clarity
(log-supply-chain-transaction 
    (product-identifier uint)
    (operation-type (string-ascii 32))
    (operation-timestamp uint)
)
```
Records a supply chain transaction. Supported operation types: produced, shipped, received, inspected, transferred.

### modify-serial-number
```clarity
(modify-serial-number (product-identifier uint) (updated-serial (string-ascii 64)))
```
Updates product serial number. Only callable by current product owner.

### modify-batch-number
```clarity
(modify-batch-number (product-identifier uint) (updated-batch (string-ascii 64)))
```
Updates manufacturing batch identifier. Only callable by current product owner.

### modify-expiration-date
```clarity
(modify-expiration-date (product-identifier uint) (updated-date (string-ascii 10)))
```
Updates product expiration date. Only callable by current product owner.

### modify-product-description
```clarity
(modify-product-description (product-identifier uint) (updated-description (string-ascii 256)))
```
Updates product description. Only callable by current product owner.