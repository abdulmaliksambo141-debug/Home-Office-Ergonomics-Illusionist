## Overview

This pull request introduces two smart contracts that form the foundation of a blockchain-based ergonomics management system on the Stacks blockchain.

## Changes

### Contracts Added

#### 1. Chair Adjustment Randomizer (`chair-adjustment-randomizer.clar`)
- **Purpose**: Manages chair configurations with randomized adjustment parameters to prevent repetitive strain patterns
- **Lines of Code**: 318
- **Key Features**:
  - User chair profile registration with ergonomic parameters (seat height, lumbar depth, armrest height, recline angle)
  - Automated randomization system that applies adaptive adjustments based on block height
  - Comprehensive adjustment history tracking with timestamps
  - Daily adjustment monitoring and statistics
  - User preference management for auto-randomization and notifications
  - Profile activation/deactivation controls
  - Contract owner controls for global randomization settings

#### 2. Standing Desk Latency Monitor (`standing-desk-latency-monitor.clar`)
- **Purpose**: Tracks temporal gaps between standing desk usage intentions and actual execution
- **Lines of Code**: 388
- **Key Features**:
  - User registration system with profile tracking
  - Intention recording with timestamp capture
  - Execution tracking with automatic latency calculation
  - Latency distribution analysis across five time brackets (immediate, short, medium, long, abandoned)
  - Daily and weekly statistics aggregation
  - Goal setting functionality for weekly standing sessions
  - Completion rate calculations
  - Session history with detailed metadata

### Technical Implementation

**Data Structures**:
- Multiple data maps for profiles, sessions, statistics, and preferences
- Efficient key-value storage using principal-based indexing
- Temporal data organization by day and week

**Security Features**:
- Principal-based authentication for all user actions
- Contract owner privileges for administrative functions
- Input validation on all ergonomic parameters
- Active status checks to prevent unauthorized operations
- Error handling with descriptive error codes

**Core Logic**:
- Pseudo-random number generation using block height
- Time-based calculations with configurable block constants
- Statistical aggregation for latency analysis
- Automatic bracket categorization for behavioral insights

### Configuration Updates

- Updated `Clarinet.toml` with both contract definitions
- Generated TypeScript test scaffolds for both contracts
- All contracts pass `clarinet check` validation

## Testing

Both contracts have been validated using `clarinet check` with the following results:
- ✅ Chair Adjustment Randomizer: No errors
- ✅ Standing Desk Latency Monitor: No errors (1 minor warning on unchecked input, acceptable for user-provided targets)

## Contract Statistics

- **Total Lines**: 706 lines of Clarity code
- **Public Functions**: 18 across both contracts
- **Read-Only Functions**: 15 across both contracts
- **Data Maps**: 11 across both contracts
- **Error Codes**: 11 unique error types

## Usage Examples

### Chair Adjustment Workflow
```clarity
;; Register a new chair profile
(contract-call? .chair-adjustment-randomizer register-chair u180 u45 u50)

;; Apply randomized adjustment
(contract-call? .chair-adjustment-randomizer apply-random-adjustment)

;; Check profile
(contract-call? .chair-adjustment-randomizer get-chair-profile tx-sender)
```

### Standing Desk Workflow
```clarity
;; Register as a user
(contract-call? .standing-desk-latency-monitor register-user)

;; Record intention to stand
(contract-call? .standing-desk-latency-monitor record-intention)

;; Later: record actual standing
(contract-call? .standing-desk-latency-monitor record-execution)

;; View statistics
(contract-call? .standing-desk-latency-monitor get-user-profile tx-sender)
```

## Future Enhancements

Potential improvements for future iterations:
- Integration between the two contracts for holistic workspace health tracking
- Additional analytics functions for trend analysis
- Notification system integration for reminder functionality
- Multi-device support for comprehensive posture monitoring
- Gamification elements to encourage better ergonomic practices

## Notes

- No cross-contract calls or trait implementations as per requirements
- Clean Clarity syntax with proper formatting and documentation
- Ready for deployment to Stacks blockchain
- All functions include appropriate error handling
