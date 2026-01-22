-- ==================================================================================
-- MIGRATION: V1__init_schema.sql
-- PURPOSE: Initial setup of the Authentication Service database.
-- SCOPE: User identity, Role definitions, and Refresh Token management.
-- ==================================================================================

-- 1. Create User Roles Enum
-- We use an ENUM instead of a VARCHAR to ensure data consistency.
-- Only these specific values are allowed in the database.
-- ROLE_USER: Default for new signups (Viewer).
-- ROLE_CREATOR: Can upload videos (Manually assigned via Admin/DB).
-- ROLE_ADMIN: System administrator.
CREATE TYPE user_role AS ENUM ('ROLE_USER', 'ROLE_CREATOR', 'ROLE_ADMIN');

-- 2. Create Users Table
-- This is the authoritative source of identity for the entire microservices ecosystem.
CREATE TABLE users (
                       id BIGSERIAL PRIMARY KEY,           -- Auto-incrementing 64-bit integer (Postgres Standard)

                       email VARCHAR(255) NOT NULL UNIQUE, -- Used as the primary login identifier

                       username VARCHAR(50) NOT NULL UNIQUE, -- Public handle (e.g., @coding_fanatic). distinct from login email.

                       password VARCHAR(255) NOT NULL,     -- MUST be a BCrypt/Argon2 hash. NEVER store plain text.

                       role user_role NOT NULL DEFAULT 'ROLE_USER', -- Defaults to Viewer. Requires manual upgrade to CREATOR.

                       created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP -- Audit trail for when the user joined.
);

-- 3. Create Refresh Tokens Table
-- Implements "Long-lived Sessions" (e.g., "Remember Me" for 30 days).
-- The Access Token (JWT) is stateless/short-lived; this table allows us to issue new ones.
CREATE TABLE refresh_tokens (
                                id BIGSERIAL PRIMARY KEY,

                                token VARCHAR(255) NOT NULL UNIQUE, -- High-entropy random string (UUID or SecureRandom).

                                expiry_date TIMESTAMP NOT NULL,     -- Absolute timestamp when this token becomes invalid.

                                revoked BOOLEAN NOT NULL DEFAULT FALSE, -- Security switch: Set to TRUE on Logout to kill the session immediately.

                                user_id BIGINT NOT NULL,            -- Owner of this token.

    -- Foreign Key Constraint
    -- ON DELETE CASCADE: Crucial for cleanup. If a User is deleted,
    -- their active sessions (tokens) are automatically wiped to prevent orphaned data.
                                CONSTRAINT fk_user
                                    FOREIGN KEY(user_id)
                                        REFERENCES users(id)
                                        ON DELETE CASCADE
);

-- 4. Performance Indexing
-- Since 99% of Auth requests involve "Login with Email", we index this column
-- to make the lookup instant (O(1) or O(log n)) rather than scanning the whole table.
CREATE INDEX idx_users_email ON users(email);