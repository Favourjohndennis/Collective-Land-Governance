# Community Land Cooperative Smart Contract

## Overview

The Community Land Cooperative is a blockchain-based smart contract system that implements democratic land stewardship through tokenized membership. Members acquire shares that grant them voting rights and access to land parcels managed by the cooperative. The system enables transparent land allocation, collective governance, and time-bound usage agreements.

## Core Concepts

### Membership System

Members participate in the cooperative by purchasing shares. Each share represents both ownership in the cooperative and voting power in governance decisions. Members must hold a minimum number of shares to participate in certain activities.

### Land Management

The cooperative maintains a registry of land parcels, each with specific characteristics including location, size, and designated use. Members can apply for temporary access to available parcels, subject to approval and time-limited occupancy periods.

### Governance

The cooperative operates through a proposal-based governance system where members submit and vote on community decisions. Voting power is weighted by share ownership, and proposals have defined voting periods.

## Key Features

### Share-Based Membership
- Members acquire cooperative shares to gain voting rights
- Shares can be transferred between members
- Maximum supply cap ensures controlled growth
- Voting power directly corresponds to share ownership

### Democratic Land Access
- Members apply for access to specific parcels
- Applications include intended purpose and duration
- Administrator approval required for access grants
- Time-bound occupancy with automatic expiration tracking

### Transparent Governance
- Any member with minimum shares can submit proposals
- Weighted voting based on share ownership
- Fixed voting periods for all proposals
- One vote per member per proposal
- Public visibility of all votes and proposal status

## System Constants

**Minimum Governance Shares**: 100 shares required to submit proposals and vote

**Voting Period**: 144 blocks per proposal

**Maximum Share Supply**: 1,000,000 shares total

## Public Functions

### Membership Management

**acquire-membership-shares(number-of-shares uint)**
- Purchase cooperative shares
- Increases voting power proportionally
- Returns number of shares acquired

**transfer-membership-shares(destination-member principal, transfer-amount uint)**
- Transfer shares to another member
- Updates voting power for both parties
- Validates recipient address and sufficient balance

### Land Parcel Operations

**register-land-parcel(location-description string-ascii, parcel-size uint, usage-category string-ascii)**
- Administrator only
- Adds new parcel to cooperative registry
- Returns assigned parcel identifier

**apply-for-land-access(target-parcel-id uint, usage-duration uint, usage-purpose string-ascii)**
- Submit application for parcel usage
- Requires minimum governance shares
- Parcel must be available
- Specifies intended duration and purpose

**grant-land-access(target-parcel-id uint, applicant-address principal)**
- Administrator only
- Approves pending access application
- Sets occupancy period and expiration
- Updates parcel status to occupied

**vacate-land-parcel(target-parcel-id uint)**
- Release parcel back to available pool
- Callable by current occupant or administrator
- Resets occupancy status

### Governance Functions

**submit-governance-proposal(title-text string-ascii, description-text string-ascii)**
- Create new proposal for community vote
- Requires minimum governance shares
- Returns assigned proposal identifier
- Sets voting deadline automatically

**cast-proposal-vote(target-proposal-id uint, support-proposal bool)**
- Vote on active proposal
- Vote weight based on share ownership
- One vote per member per proposal
- Must vote before deadline

**toggle-governance-system()**
- Administrator only
- Enable or disable governance functionality
- Returns new system status

## Read-Only Functions

**query-member-shares(member-address principal)**
- Returns share holdings for specified member

**query-voting-power(member-address principal)**
- Returns current voting weight for member

**query-parcel-details(target-parcel-id uint)**
- Returns complete information about land parcel

**query-proposal-details(target-proposal-id uint)**
- Returns complete proposal information and voting results

**check-vote-status(target-proposal-id uint, member-address principal)**
- Check if member has voted on specific proposal

**query-access-application(target-parcel-id uint, applicant-address principal)**
- Returns application details for parcel access request

**query-total-shares()**
- Returns total shares currently in circulation

**query-remaining-shares()**
- Returns shares still available for purchase

**check-parcel-availability(target-parcel-id uint)**
- Returns whether parcel is available for application

## Error Codes

**Authorization Errors**
- ERR-UNAUTHORIZED-ACCESS (100): Insufficient permissions for operation
- ERR-INSUFFICIENT-SHARES (109): Below minimum share requirement

**Transaction Validation Errors**
- ERR-INSUFFICIENT-BALANCE (101): Insufficient shares for transfer
- ERR-INVALID-AMOUNT (107): Invalid quantity specified
- ERR-INVALID-DURATION (111): Invalid time period
- ERR-INVALID-PARAMETERS (112): Invalid input parameters
- ERR-OPERATION-FAILED (108): Operation could not complete

**Entity Lookup Errors**
- ERR-PARCEL-NOT-FOUND (102): Parcel does not exist
- ERR-PROPOSAL-NOT-FOUND (104): Proposal does not exist

**State Validation Errors**
- ERR-PARCEL-ALREADY-REGISTERED (103): Parcel already in system
- ERR-PARCEL-OCCUPIED (110): Parcel currently in use
- ERR-VOTING-CLOSED (105): Voting period expired
- ERR-ALREADY-VOTED (106): Member already voted on proposal

## Access Control

### Administrator Functions
- register-land-parcel
- grant-land-access
- toggle-governance-system

### Member Functions (with minimum shares)
- submit-governance-proposal
- cast-proposal-vote
- apply-for-land-access

### All Member Functions
- acquire-membership-shares
- transfer-membership-shares
- vacate-land-parcel (if current occupant)

## Usage Workflow

### Becoming a Member
1. Call acquire-membership-shares with desired quantity
2. Verify shares received using query-member-shares
3. Check voting power with query-voting-power

### Accessing Land
1. Query available parcels using check-parcel-availability
2. Review parcel details with query-parcel-details
3. Submit application via apply-for-land-access
4. Wait for administrator approval through grant-land-access
5. Use parcel until expiration or call vacate-land-parcel to release early

### Participating in Governance
1. Ensure minimum governance shares held
2. Submit proposal using submit-governance-proposal
3. Community members cast votes via cast-proposal-vote
4. Monitor results with query-proposal-details
5. Proposal resolves after voting period expires

## Security Considerations

- Administrator role assigned to contract deployer at initialization
- Share transfers validated to prevent burn address usage
- Parcel occupancy enforced through time-bound expiration tracking
- Double-voting prevented through vote tracking mechanism
- Input validation on all string parameters
- Principal address validation for all member operations

## Design Principles

### Decentralized Governance
All major decisions flow through the proposal and voting system, ensuring democratic control by the cooperative membership.

### Transparent Operations
All land allocations, votes, and share distributions are publicly visible on the blockchain, promoting accountability.

### Time-Bound Access
Land usage rights are temporary and clearly defined, preventing indefinite occupation and ensuring equitable access rotation.

### Economic Participation
Share ownership aligns voting power with economic stake in the cooperative, encouraging responsible governance participation.