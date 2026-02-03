# Spotify Database Clone

A relational database schema modeling Spotify's core functionality, including users, subscriptions, music catalog, playlists, podcasts, and listening statistics.

![MySQL](https://img.shields.io/badge/MySQL-8.0-blue)
![Status](https://img.shields.io/badge/Status-Academic_Project-green)

## Overview

This project implements a comprehensive database design for a music streaming platform similar to Spotify. It demonstrates advanced database concepts including weak entities, ISA hierarchies, ternary relationships, and proper normalization.

## Features

- **User Management**: Registration, subscriptions, social follows
- **Payment System**: ISA hierarchy with Credit Card and PayPal support
- **Music Catalog**: Artists, albums, songs with proper weak entity relationships
- **Playlists**: User-created playlists with collaborator support
- **Podcasts**: Publishers, shows, and episodes
- **Statistics**: Daily listening stats and annual Wrapped summaries
- **Security**: Password hashing (SHA-256), credit card tokenization

## Schema Highlights

### Entity Relationships
- **Weak Entities**: Albums (depends on Artist), Songs (depends on Album), Playlists (depends on User)
- **ISA Hierarchy**: Payment_Methods → Credit_Card / PayPal_Account
- **Self-Referencing**: User follows User
- **Ternary Relationship**: Daily_Song_Stats (User × Song × Date)

### Security Features
- Passwords automatically hashed with SHA-256 via triggers
- Credit card numbers stored as hash + last 4 digits only
- Age validation (minimum 13 years - COPPA compliance)

### Business Rules (Triggers)
- Users must be 13+ years old
- Playlist owners cannot add themselves as collaborators
- Songs in albums must have track numbers
- Play counts automatically update song stream totals

## Files

| File | Description |
|------|-------------|
| `schema.sql` | Table definitions, constraints, indexes |
| `triggers.sql` | Business logic and security triggers |
| `sample-queries.sql` | Example queries with CTEs and window functions |
| `docs/eer-diagram.pdf` | Entity-Relationship diagram |
| `docs/uml-diagram.pdf` | UML class diagram |

## Usage

```sql
-- Create database and tables
source schema.sql;

-- Add triggers
source triggers.sql;

-- Run sample queries
source sample-queries.sql;
```

## Sample Queries

The project includes advanced SQL examples:

**Top genre by country** (CTE + Window Function):
```sql
WITH CountryGenreStats AS (
    SELECT Country, Genre, SUM(MinutesListened) AS TotalMinutes,
           ROW_NUMBER() OVER (PARTITION BY Country ORDER BY SUM(MinutesListened) DESC) AS rn
    FROM Users U
    JOIN Daily_Song_Stats DSS ON U.UserID = DSS.UserID
    JOIN Songs S ON DSS.ArtistID = S.ArtistID
    GROUP BY Country, Genre
)
SELECT Country, Genre, TotalMinutes
FROM CountryGenreStats WHERE rn = 1;
```

## Database Diagram

See `docs/eer-diagram.pdf` for the complete entity-relationship diagram showing all tables and their relationships.

## Tech Stack

- MySQL 8.0+
- UTF-8 (utf8mb4) character set for international support

## Academic Context

Developed as a Database Systems course project, demonstrating:
- ER modeling and normalization
- Constraint design (PK, FK, CHECK, UNIQUE)
- Trigger-based business logic
- Index optimization
- Advanced SQL (CTEs, window functions, subqueries)
