-- Refresh tokens are opaque random strings. Only their SHA-256 hash is stored, so a leaked
-- database cannot be used to log in. family_id groups tokens issued by one login and rotation
-- chain, so reuse of an old token can revoke the whole chain (see ADR-0006).
CREATE TABLE refresh_tokens (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT       NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token_hash  VARCHAR(64)  NOT NULL UNIQUE,
    family_id   UUID         NOT NULL,
    expires_at  TIMESTAMPTZ  NOT NULL,
    revoked_at  TIMESTAMPTZ,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- Needed to revoke a whole rotation chain quickly when reuse is detected.
CREATE INDEX idx_refresh_tokens_family ON refresh_tokens (family_id);
